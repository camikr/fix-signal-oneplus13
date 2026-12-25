# fix-signal-oneplus13

Fix signal for OnePlus 13 CN (PJZ110) on OxygenOS 16 / 17.

This checkout is a **test candidate** for automatic image selection. The Android 17 image matches firmware `17.0.2.300`; the universal package still needs physical-device validation. The stable update feed remains on `16.0.10.501`.

[Download](https://github.com/camikr/fix-signal-oneplus13/releases)

> [!WARNING]
> **PSA: Anti-Rollback Protection**
>
> OnePlus has implemented anti-rollback protection starting with firmware version **16.0.3.50x**.
>
> If you are on **16.0.3.50x or higher**, **DO NOT downgrade** to any earlier version:
> * This will cause a **HARD BRICK**.
> * **Leaked EDL tools will not work.** Anti-rollback is specifically designed to block them.
> * Only official/authorized EDL access can fix this state.
>
> Please be careful when flashing any ROMs.
>
> ~~Never Settle.~~ **Sometimes Settle.**

## Install

Install the zip in Magisk (or another root manager) and reboot.

The installer accepts Android 16 or 17 and checks both bundled image sizes. Unknown Android generations are rejected. The module is intended for OnePlus 13 CN (PJZ110); the installer does not check the phone model.

That is all there is to it — there is no button to press and nothing to do around OTA updates.

## What it fixes

On a OnePlus 13 CN running OxygenOS, the `oplusstanvbk` partition — the modem's NV backup — does not match the firmware. That shows up as weak or missing signal, SMS failing on SIM2, and 5G SA not connecting.

The module ships two stock `oplusstanvbk.img` files taken from ColorOS builds for PJZ110. On every boot it selects the image for the running Android generation, attaches it to a loop device and repoints the partition's symlink at it, so the modem reads that NV data. It also clears `ro.vendor.oplus.radio.sar_regionmark`, which otherwise limits transmit power.

**The module never writes to any partition.** It only redirects a symlink in `/dev`, which the system recreates on each boot. Uninstalling it and rebooting restores the original state.

| Running system | Bundled firmware | Image size | Device validation |
| --- | --- | --- | --- |
| Android 16 / OxygenOS 16 | `16.0.10.501` | 1110016 bytes | Original image preserved byte-for-byte; universal package untested |
| Android 17 / OxygenOS 17 | `17.0.2.300` | 1114112 bytes | Image from firmware 17.0.2.300; universal package untested |

The Android 16 image comes from [stmtc233/oneplus_archive](https://github.com/stmtc233/oneplus_archive/releases); the Android 17 image was extracted from PJZ110 `17.0.2.300` firmware. Their source versions are recorded separately in `nvbk/16/firmware.prop` and `nvbk/17/firmware.prop`. ColorOS and OxygenOS build numbers do not establish compatibility on their own.

## Module updates and system OTA

The universal package keeps both images. An update through a root manager on Android 16 continues using the Android 16 image. After a system OTA to Android 17, the next boot selects the Android 17 image automatically. Selection is never pinned at installation. As with any system OTA, preserve or restore root using your root manager's instructions so the module can run after the update.

Existing stable installations use `update.json`, which still points to `16.0.10.501`. The test candidate uses `update-candidate.json`; only users who explicitly install the candidate join that channel. The firmware-sync workflow updates only the candidate feed and the image for the selected Android generation. It does not change the other image or the stable feed.

The package version identifies the most recently synced firmware. Candidate status is recorded by the update channel and GitHub prerelease flag, without a suffix in the version or ZIP name. `versionCode` increases for every package update, including updates to the Android 16 image after an Android 17 image has shipped. Do not promote the universal package to `update.json` until its installation and boot behavior have been checked on physical devices running both supported generations. Automated selection tests cannot establish modem behavior on a phone.

## Troubleshooting

If signal does not improve, check the log the module writes on each boot:

```
/data/adb/modules/fix-signal-oneplus13/post-fs-data.log
```

The previous boot is kept alongside it as `post-fs-data.log.1`. A healthy log ends with a symlink pointing at a `_mod` loop device and contains no `ERROR:` lines.

### Action diagnostics

The module ships an `action.sh`. Tap the **Action** button on the module card (Magisk, KernelSU, APatch) to print a read-only summary: Android build and SDK, selected image and firmware, image size and SHA256, partition symlink target, loop device state, and the last lines of the boot log. A healthy result ends with `Status: OK`.

## Relocking the bootloader

**Please don't.**

Your device will **brick** if you relock the bootloader with any modification present in **any** slot (root, a custom kernel, a modified partition, and so on).

> [!CAUTION]
> **This module is for rooted users. You **MUST** keep your bootloader unlocked. Do NOT lock the bootloader.** <br>
>
> To relock the bootloader, you **MUST** remove root and restore the device to stock state.<br>
> **Relocking the bootloader is a dangerous operation.** Do not relock your bootloader unless you fully understand what you are doing.<br>
> On OnePlus 13, you cannot access fastboot again via key combination if the bootloader is locked.<br>
> If you lock your bootloader while rooted or modified, your phone will hard brick and cannot be recovered by yourself.
>
> If **any** of the following are not met, relocking the bootloader **will brick your device**:
>
> * **Every system partition in BOTH slots must be 100% stock and unmodified.**
>   * To ensure this, after restoring the latest version of stock OS on your device, download the full OTA ROM (.zip) for that OS version and local install it TWICE: local install, then reboot, then local install it AGAIN.
>   * Be very careful when rolling back to an older OS version. If your device has upgraded to an OS version with anti-rollback, downgrading to any earlier version will brick it. **Please read [the warning](#fix-signal-oneplus13) above.**
> * **Google account must be removed.**
>   * On older ColorOS / OxygenOS versions, due to a critical bug, FRP (Factory Reset Protection, a.k.a. activation lock) prevents completing the initial setup, effectively bricking it.

## Building

```sh
./build.sh
```

Produces `dist/fix-signal-oneplus13-<version>.zip`. CI runs the same script, so a locally built zip has the same payload as a published one; byte-level hashes can differ depending on the archiver. Use the SHA256 published with the release when verifying a download.

----

## Thanks to

- [YoungReckless4](https://github.com/YoungReckless4) — dual-image automatic firmware selection, tests, build and release workflows this fork is based on

- [Fly / @K58](https://github.com/K58) — original module, which this repository is a fork of

- [@koaaN](https://xdaforums.com/m/koaan.3433581/)

- [@docnok63](https://xdaforums.com/m/docnok63.4967345/)

- [rapperskull](https://github.com/rapperskull) — the `oplusstanvbk` loop-device technique

## License

GPL-3.0, inherited from upstream. `nvbk/` contains proprietary firmware files and is **not** covered by that grant — see [nvbk/README.txt](nvbk/README.txt).
