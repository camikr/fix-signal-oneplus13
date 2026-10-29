#!/system/bin/sh
# These variables are outputs consumed by the scripts sourcing this file.
# shellcheck disable=SC2034
# Shared by the installer, boot script and builder. Select again at each boot:
# installing on Android 16 must not pin that image after a system OTA to 17.
# Usage: select_firmware <Android SDK> <module directory>
# Sets IMAGE_ANDROID, IMAGE_SIZE, IMAGE_PATH and IMAGE_FIRMWARE on success.
select_firmware() {
  case "$1" in
    36) IMAGE_ANDROID=16; IMAGE_SIZE=1110016 ;;
    37) IMAGE_ANDROID=17; IMAGE_SIZE=1114112 ;;
    *) return 1 ;;
  esac

  IMAGE_PATH="$2/nvbk/$IMAGE_ANDROID/oplusstanvbk.img"
  IMAGE_FIRMWARE=$(sed -n 's/^version=//p' "$2/nvbk/$IMAGE_ANDROID/firmware.prop")
  case "$IMAGE_FIRMWARE" in
    "$IMAGE_ANDROID".*) return 0 ;;
    *) return 1 ;;
  esac
}
