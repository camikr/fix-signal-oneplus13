#!/system/bin/sh

# shellcheck source=firmware.sh
. "$MODPATH/firmware.sh"

SDK=$(getprop ro.build.version.sdk)
if ! select_firmware "$SDK" "$MODPATH"; then
  ui_print "! This module supports Android 17 only."
  ui_print "! Detected SDK: ${SDK:-unknown}; firmware selection failed."
  abort "> Aborting..."
fi

[ -r "$IMAGE_PATH" ] || abort "! Android $IMAGE_ANDROID firmware image is missing or unreadable."
ACTUAL_SIZE=$(wc -c < "$IMAGE_PATH" | tr -d '[:space:]')
if [ "$ACTUAL_SIZE" != "$IMAGE_SIZE" ]; then
  abort "! Android $IMAGE_ANDROID image size: $ACTUAL_SIZE bytes (expected $IMAGE_SIZE)."
fi

ui_print "- Android $IMAGE_ANDROID: using firmware $IMAGE_FIRMWARE."
