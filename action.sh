#!/system/bin/sh
# Module Action button: read-only diagnostics for the selected NV backup image
# and the oplusstanvbk symlink redirection.

MODDIR=${0%/*}
[ "$MODDIR" = "$0" ] && MODDIR=$(pwd)
PROBLEMS=0
FIRMWARE_LOADED=0
LOG="$MODDIR/post-fs-data.log"

if [ -r "$MODDIR/firmware.sh" ]; then
  # shellcheck source=firmware.sh
  . "$MODDIR/firmware.sh"
  FIRMWARE_LOADED=1
fi

SDK=$(getprop ro.build.version.sdk)
SLOT=$(getprop ro.boot.slot_suffix)
NVBK_PART="/dev/block/bootdevice/by-name/oplusstanvbk${SLOT}"
MOD_VERSION=$(sed -n 's/^version=//p' "$MODDIR/module.prop" 2>/dev/null)
MOD_CODE=$(sed -n 's/^versionCode=//p' "$MODDIR/module.prop" 2>/dev/null)

echo "Signal Fix for OnePlus 13 - diagnostics"
echo
echo "Module: ${MOD_VERSION:-unknown} (versionCode ${MOD_CODE:-unknown})"
echo "Android: $(getprop ro.build.version.release) (SDK ${SDK:-unknown})"
echo "Build: $(getprop ro.build.display.id)"
echo "Fingerprint: $(getprop ro.build.fingerprint)"
echo "OTA: $(getprop ro.build.version.ota)"
echo "OPlus ROM: $(getprop ro.build.version.oplusrom)"
echo "Slot: ${SLOT:-unknown}"
echo

if [ "$FIRMWARE_LOADED" -eq 1 ] && select_firmware "$SDK" "$MODDIR"; then
  echo "Selected Android: $IMAGE_ANDROID"
  echo "Bundled firmware: $IMAGE_FIRMWARE"
  echo "Image: $IMAGE_PATH"
  if [ -r "$IMAGE_PATH" ]; then
    SIZE=$(wc -c < "$IMAGE_PATH" | tr -d '[:space:]')
    echo "Image size: $SIZE bytes (expected $IMAGE_SIZE)"
    if [ "$SIZE" != "$IMAGE_SIZE" ]; then
      echo "ERROR: image size mismatch"
      PROBLEMS=$((PROBLEMS + 1))
    fi
    if command -v sha256sum >/dev/null 2>&1; then
      echo "Image SHA256: $(sha256sum "$IMAGE_PATH" | cut -d' ' -f1)"
    fi
  else
    echo "ERROR: image is missing or unreadable"
    PROBLEMS=$((PROBLEMS + 1))
  fi
else
  echo "ERROR: unsupported Android SDK ${SDK:-unknown} or invalid firmware metadata"
  PROBLEMS=$((PROBLEMS + 1))
fi
echo

echo "Partition: $NVBK_PART"
if [ -L "$NVBK_PART" ]; then
  ls -laZ "$NVBK_PART"
  TARGET=$(readlink -fn "$NVBK_PART")
  echo "Target: ${TARGET:-unknown}"
  case "$TARGET" in
    *_mod)
      if [ -b "$TARGET" ]; then
        echo "Loop redirect: OK"
      else
        echo "ERROR: redirected block device is missing"
        PROBLEMS=$((PROBLEMS + 1))
      fi
      ;;
    *)
      echo "ERROR: partition is not redirected to a _mod loop device"
      PROBLEMS=$((PROBLEMS + 1))
      ;;
  esac
elif [ -e "$NVBK_PART" ]; then
  echo "ERROR: partition is not a symlink"
  ls -laZ "$NVBK_PART"
  PROBLEMS=$((PROBLEMS + 1))
else
  echo "ERROR: partition not found"
  PROBLEMS=$((PROBLEMS + 1))
fi
echo

echo "Boot log: $LOG"
if [ -r "$LOG" ]; then
  ERRORS=$(grep -c '^ERROR:' "$LOG" 2>/dev/null)
  ERRORS=${ERRORS:-0}
  echo "ERROR lines: $ERRORS"
  if [ "$ERRORS" -gt 0 ]; then
    PROBLEMS=$((PROBLEMS + 1))
  fi
  echo "--- last 15 lines ---"
  tail -n 15 "$LOG"
else
  echo "No boot log found (has the module run since installation?)"
fi
echo

if [ "$PROBLEMS" -eq 0 ]; then
  echo "Status: OK"
else
  echo "Status: ATTENTION (${PROBLEMS} problem(s))"
fi

if [ -z "${MMRL:-}" ] && [ -z "${KSU_NEXT:-}" ] && { [ "${KSU:-}" = "true" ] || [ "${APATCH:-}" = "true" ]; }; then
  sleep 6
fi
