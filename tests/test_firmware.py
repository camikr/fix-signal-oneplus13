"""Exercise the real installer and boot selection without accessing a phone."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SHELL = shutil.which("sh")
if os.name == "nt":
    git = Path(shutil.which("git"))
    SHELL = str(git.parent.parent / "bin" / "bash.exe")

PROPERTIES = """
getprop() {
  printf '%s\\n' "$1" >> property-queries.log
  case "$1" in
    ro.build.version.sdk) printf '%s\\n' "$TEST_SDK" ;;
    ro.boot.slot_suffix) printf '_a\\n' ;;
    *) return 1 ;;
  esac
}
ui_print() { printf '%s\\n' "$*"; }
abort() { printf '%s\\n' "$*"; exit 42; }
"""


class FirmwareTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.work = Path(self.temp.name)
        self.module = self.work / "module"
        self.module.mkdir()
        for name in ("customize.sh", "firmware.sh", "post-fs-data.sh", "module.prop"):
            shutil.copyfile(ROOT / name, self.module / name)
        shutil.copytree(ROOT / "nvbk", self.module / "nvbk")

    def run_shell(self, sdk, body, script=None):
        command = [SHELL, "-c", PROPERTIES + body]
        if script:
            command.append(script)
        env = dict(os.environ, TEST_SDK=sdk, MODPATH="./module")
        return subprocess.run(
            command, cwd=self.work, env=env, text=True, capture_output=True
        )

    def install(self, sdk):
        return self.run_shell(sdk, '. "$MODPATH/customize.sh"')

    def boot(self, sdk):
        # Stop immediately before any /dev access. Everything before this point
        # is the actual boot script, including property reads, image validation,
        # logging and log rotation. Never create or alter a real block device.
        return self.run_shell(
            sdk,
            'ls() { echo "PARTITION_ACCESS"; exit 99; }\n. "$0"',
            "./module/post-fs-data.sh",
        )

    def boot_log(self):
        return (self.module / "post-fs-data.log").read_text()

    def test_install_selects_running_android(self):
        for sdk, android in (("36", "16"), ("37", "17")):
            with self.subTest(android=android):
                result = self.install(sdk)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                version = (self.module / "nvbk" / android / "firmware.prop").read_text()
                self.assertIn(f"Android {android}: using firmware {version.strip().split('=', 1)[1]}", result.stdout)
                self.assertTrue((self.module / "nvbk/16/oplusstanvbk.img").is_file())
                self.assertTrue((self.module / "nvbk/17/oplusstanvbk.img").is_file())
        queries = (self.work / "property-queries.log").read_text().splitlines()
        self.assertNotIn("ro.boot.prjname", queries)

    def test_install_rejects_unknown_or_missing_android(self):
        for sdk in ("", "35", "38", "37junk"):
            with self.subTest(sdk=sdk):
                result = self.install(sdk)
                self.assertEqual(result.returncode, 42)
                self.assertIn("supports Android 16 and 17 only", result.stdout)

    def test_install_requires_image_for_future_system_ota(self):
        (self.module / "nvbk/17/oplusstanvbk.img").unlink()
        result = self.install("36")
        self.assertEqual(result.returncode, 42)
        self.assertIn("Android 17 firmware image is missing", result.stdout)

    def test_install_rejects_wrong_sized_image(self):
        (self.module / "nvbk/16/oplusstanvbk.img").write_bytes(b"bad image")
        result = self.install("37")
        self.assertEqual(result.returncode, 42)
        self.assertIn("Android 16 image size", result.stdout)

    def test_install_rejects_mismatched_metadata(self):
        (self.module / "nvbk/17/firmware.prop").write_text("version=16.0.10.501\n")
        result = self.install("37")
        self.assertEqual(result.returncode, 42)
        self.assertIn("firmware selection failed", result.stdout)

    def test_boot_reselects_after_system_ota_and_rollback(self):
        self.assertEqual(self.install("36").returncode, 0)
        for sdk, android in (("36", "16"), ("37", "17"), ("36", "16")):
            with self.subTest(android=android):
                result = self.boot(sdk)
                self.assertEqual(result.returncode, 99, result.stderr)
                log = self.boot_log()
                self.assertIn(f"Android: {android} (SDK {sdk})", log)
                self.assertIn(f"Image: ./module/nvbk/{android}/oplusstanvbk.img", log)
                self.assertIn("PARTITION_ACCESS", log)
        previous = (self.module / "post-fs-data.log.1").read_text()
        self.assertIn("Android: 17 (SDK 37)", previous)

    def test_unknown_android_stops_boot_before_partition_access(self):
        result = self.boot("38")
        self.assertEqual(result.returncode, 1)
        log = self.boot_log()
        self.assertIn("ERROR: Unsupported Android SDK 38", log)
        self.assertNotIn("PARTITION_ACCESS", log)

    def test_bad_image_stops_boot_before_partition_access(self):
        (self.module / "nvbk/17/oplusstanvbk.img").write_bytes(b"bad image")
        result = self.boot("37")
        self.assertEqual(result.returncode, 1)
        self.assertIn("ERROR: Firmware image size", self.boot_log())
        self.assertNotIn("PARTITION_ACCESS", self.boot_log())

    def test_missing_image_stops_boot_before_partition_access(self):
        (self.module / "nvbk/16/oplusstanvbk.img").unlink()
        result = self.boot("36")
        self.assertEqual(result.returncode, 1)
        self.assertIn("missing or unreadable", self.boot_log())
        self.assertNotIn("PARTITION_ACCESS", self.boot_log())

    def test_legacy_feed_stays_on_android16_until_validation(self):
        stable = json.loads((ROOT / "update.json").read_text())
        candidate = json.loads((ROOT / "update-candidate.json").read_text())
        self.assertEqual(stable["version"], "16.0.10.501")
        self.assertGreater(candidate["versionCode"], stable["versionCode"])
        self.assertRegex(candidate["version"], r"^\d+\.\d+\.\d+\.\d+$")
        props = dict(
            line.split("=", 1)
            for line in (ROOT / "module.prop").read_text().splitlines()
            if "=" in line
        )
        self.assertEqual(candidate["version"], props["version"])
        self.assertEqual(candidate["versionCode"], int(props["versionCode"]))
        self.assertTrue(props["updateJson"].endswith("/update-candidate.json"))


if __name__ == "__main__":
    unittest.main()
