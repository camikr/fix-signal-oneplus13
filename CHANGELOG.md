# Changelog

<!-- new entries are inserted directly below this line -->

## 17.0.2.300

- Android 17 image updated from a PJZ110 `17.0.2.300` firmware package.
  - Android 17: `nvbk/17/oplusstanvbk.img`, firmware `17.0.2.300`, 1114112 bytes; SHA256 `44b49c9c78eeb6142448f1e7769f9c866bd258f1cec8b3d87d446bfa0273d70b`
- Android 16 image unchanged (`16.0.10.501`) and the stable `update.json` feed unchanged.
- Package revision 170002301: public repository description and wording; no firmware or boot logic changes.
- Universal package device validation still pending.

## 17.0.0.103

- Test candidate: both stock images are included, selected by Android SDK on every boot rather than pinned during installation.
  - Android 16: `nvbk/16/oplusstanvbk.img`, firmware `16.0.10.501`, 1110016 bytes; SHA256 `2cb7cca37abdd3c199f4c01d36e0c8119ce5cbc15a6652b6296b64ff82d11cfa` (identical to the previous stable module).
  - Android 17: `nvbk/17/oplusstanvbk.img`, firmware `17.0.0.103`, 1114112 bytes; SHA256 `3ea8e782b56be72bcd092b57b6324d914382d376d59c797eaf96a25d20d89431` (identical to the image tested by the maintainer).
- Removed the phone-model check. Installation accepts Android 16 / 17, validates both image sizes and rejects unknown Android generations. Boot rejects an unknown generation or an invalid selected image before changing the partition symlink.
- The legacy stable `update.json` remains on `16.0.10.501`; the candidate has a separate `update-candidate.json`. Existing stable users are not offered the unvalidated universal package.
- Firmware sync preserves the other generation's image and updates only the candidate feed; package version codes increase even when updating the Android 16 image.
- The previous single-image Android 17 build was tested on the maintainer's phone. This universal package still requires physical-device validation on Android 16 and 17 before promotion to the stable feed.

### Firmware source

- `nvbk/oplusstanvbk.img` synced from `PJZ110_17.0.0.103-CN01_CN-image-firmware.7z`
  - source: [stmtc233/oneplus_archive release PJZ110_17.0.0.103(CN01)_CN](https://github.com/stmtc233/oneplus_archive/releases/tag/PJZ110_17.0.0.103%28CN01%29_CN) (published 2026-10-15T09:44:13Z)
  - image SHA256: `3ea8e782b56be72bcd092b57b6324d914382d376d59c797eaf96a25d20d89431`
  - archive SHA256: `5f80b025b28287560bc71d616bf014f0fcdbde6ed1a5021d4e9ae8645b06071f` (verified against the GitHub asset digest)
- The stock image is now 1114112 bytes (previously 1110016); updated build and firmware-sync size checks for the new firmware generation.
- Image bytes also match `stmtc233/fix-signal-oneplus13` commit `1892b69`.

## 16.0.10.501

Fork of [K58/fix-signal-oneplus13](https://github.com/K58/fix-signal-oneplus13), focused solely on fixing signal on OxygenOS 16.

- `nvbk/oplusstanvbk.img` synced from `PJZ110_16.0.10.501-CN01_CN-image-firmware.7z`
  - source: `stmtc233/oneplus_archive` release `PJZ110_16.0.10.501(CN01)_CN` (published 2026-08-17)
  - image SHA256: `2cb7cca37abdd3c199f4c01d36e0c8119ce5cbc15a6652b6296b64ff82d11cfa`
  - archive SHA256: `07a493d1df183e3aceb1e2e82e4f201180bdc5e24819a54fe3d97566605804eb`
- Install and forget: there is no button to press and nothing to do around OTA updates. **The module no longer writes to any partition** — it only redirects a symlink in `/dev` that the system recreates each boot.
- Version numbers now follow the firmware the bundled image comes from, so it is obvious which OxygenOS build a release matches.
- Fixed `post-fs-data.sh` naming its partition variable `PATH`, which clobbered the shell's command search path for the rest of the script.
- `post-fs-data.sh` falls back to `getprop` when `resetprop` is unavailable, so the module also works under root managers that omit it.
- The previous boot's log is kept as `post-fs-data.log.1`, which is usually the one worth reading when signal breaks.
- Fixed `updateJson` pointing at a URL that returns 404, which left in-app update checks broken.
- Added `.gitattributes` forcing LF. A Windows checkout previously converted every module script to CRLF, which Android's `sh` cannot execute.
- Release zips now include `LICENSE`, as GPL-3.0 requires for a distributed binary artifact.
- Added `build.sh` plus ShellCheck, firmware-sync and release workflows, so a locally built zip is identical to a published one.

### Unchanged from upstream

- `system.prop` still clears `ro.vendor.oplus.radio.sar_regionmark`.
- `/system/bin/losetup` is still called by absolute path: `-sf` is toybox syntax that a busybox `losetup` in `PATH` would reject.
- `nvbk/` remains outside the GPL-3.0 grant, as upstream's `nvbk/README.txt` states.
