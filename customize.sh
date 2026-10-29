#!/system/bin/sh

# shellcheck source=firmware.sh
. "$MODPATH/firmware.sh"

SDK=$(getprop ro.build.version.sdk)
if ! select_firmware "$SDK" "$MODPATH"; then
  ui_print "! This module supports Android 16 and 17 only."
  ui_print "! Detected SDK: ${SDK:-unknown}; firmware selection failed."
  abort "> Aborting..."
fi
SELECTED_ANDROID=$IMAGE_ANDROID
SELECTED_FIRMWARE=$IMAGE_FIRMWARE

# Keep both images, including the one needed after a future system OTA.
for image_sdk in 36 37; do
  select_firmware "$image_sdk" "$MODPATH" || abort "! Invalid bundled firmware metadata."
  [ -r "$IMAGE_PATH" ] || abort "! Android $IMAGE_ANDROID firmware image is missing or unreadable."
  ACTUAL_SIZE=$(wc -c < "$IMAGE_PATH" | tr -d '[:space:]')
  if [ "$ACTUAL_SIZE" != "$IMAGE_SIZE" ]; then
    abort "! Android $IMAGE_ANDROID image size: $ACTUAL_SIZE bytes (expected $IMAGE_SIZE)."
  fi
done

ui_print "- Android $SELECTED_ANDROID: using firmware $SELECTED_FIRMWARE."
ui_print "- Both firmware images retained for system OTA updates."
