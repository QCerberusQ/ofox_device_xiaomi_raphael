#
#	This file is part of the OrangeFox Recovery Project
# 	Copyright (C) 2021-2025 The OrangeFox Recovery Project
#
#	OrangeFox is free software: you can redistribute it and/or modify
#	it under the terms of the GNU General Public License as published by
#	the Free Software Foundation, either version 3 of the License, or
#	any later version.
#
#	OrangeFox is distributed in the hope that it will be useful,
#	but WITHOUT ANY WARRANTY; without even the implied warranty of
#	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#	GNU General Public License for more details.
#
# 	This software is released under GPL version 3 or any later version.
#	See <http://www.gnu.org/licenses/>.
#
# 	Please maintain this if you use this script or any part of it
#
FDEVICE="raphael"

fox_get_target_device() {
  if echo "$BASH_SOURCE" | grep -q "/$FDEVICE/"; then
      FOX_BUILD_DEVICE="$FDEVICE";
  elif set | grep BASH_ARGV | grep -w \"$FDEVICE\"; then
      FOX_BUILD_DEVICE="$FDEVICE";
  elif echo "${BASH_SOURCE[0]}" | grep -q "/$FDEVICE/"; then
      FOX_BUILD_DEVICE="$FDEVICE";
  elif echo "$0" | grep -q "$FDEVICE"; then
      FOX_BUILD_DEVICE="$FDEVICE";
  fi
}

if [ -z "$1" -a -z "$FOX_BUILD_DEVICE" ]; then
   fox_get_target_device
fi

if [ "$1" = "$FDEVICE" -o "$FOX_BUILD_DEVICE" = "$FDEVICE" ]; then
    export LC_ALL="C"
    export FOX_USE_BASH_SHELL=1
    export FOX_ASH_IS_BASH=1
    export FOX_USE_TAR_BINARY=1
    export FOX_USE_SED_BINARY=1
    export FOX_USE_XZ_UTILS=1
    export FOX_USE_LZ4_BINARY=1
    export FOX_USE_ZSTD_BINARY=1
    export FOX_DELETE_AROMAFM=1
    export FOX_USE_DATE_BINARY=1
    
    # EROFS support
    export FOX_USE_FSCK_EROFS_BINARY=1
    
    # Target Devices
    export TARGET_DEVICE_ALT="raphaelin"
    export FOX_TARGET_DEVICES="raphael,raphaelin"

    # Theme/Settings Storage
    export FOX_ALLOW_EARLY_SETTINGS_LOAD=1
    export FOX_SETTINGS_ROOT_DIRECTORY=/persist/recovery
    export FOX_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard

    # Maintainer Stuff
    export OF_MAINTAINER="QCerberusQ"

    # TWRP 12.1 vold cannot read Android 11 (keystore v1) synthetic password keys,
    # so the PIN is rejected on legacy FBEv1 ROMs. Apply the vold fix once.
    FOX_TREE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    FOX_VOLD_DIR="$(cd "$FOX_TREE_DIR/../../.." && pwd)/system/vold"
    FOX_VOLD_PATCH="$FOX_TREE_DIR/patches/system/vold/0001-Decrypt-fallback-to-legacy-keystore-v1-SP-key.patch"
    if git -C "$FOX_VOLD_DIR" apply --reverse --check "$FOX_VOLD_PATCH" >/dev/null 2>&1; then
        echo "I: vold legacy keystore patch already applied"
    elif git -C "$FOX_VOLD_DIR" apply "$FOX_VOLD_PATCH"; then
        echo "I: vold legacy keystore patch applied"
    else
        echo "E: FAILED to apply $FOX_VOLD_PATCH - A11 legacy ROM PIN decryption will not work"
        # Fail the GitHub Actions build rather than ship a recovery without the fix.
        if [ "${GITHUB_ACTIONS:-}" = true ]; then
            exit 1
        fi
    fi

    # Recovery replaces /data with the ROM fstab's lines, which drops inlinecrypt on
    # Android 10 MIUI. Let merge-fstab.sh keep our fstab on legacy ROMs.
    FOX_RECOVERY_DIR="$(cd "$FOX_TREE_DIR/../../.." && pwd)/bootable/recovery"
    FOX_RECOVERY_PATCH="$FOX_TREE_DIR/patches/bootable/recovery/0001-partitionmanager-Skip-additional-fstab-on-request.patch"
    if git -C "$FOX_RECOVERY_DIR" apply --reverse --check "$FOX_RECOVERY_PATCH" >/dev/null 2>&1; then
        echo "I: recovery legacy fstab patch already applied"
    elif git -C "$FOX_RECOVERY_DIR" apply "$FOX_RECOVERY_PATCH"; then
        echo "I: recovery legacy fstab patch applied"
    else
        echo "E: FAILED to apply $FOX_RECOVERY_PATCH - legacy fstab override unavailable"
        if [ "${GITHUB_ACTIONS:-}" = true ]; then
            exit 1
        fi
    fi
    unset FOX_TREE_DIR FOX_VOLD_DIR FOX_VOLD_PATCH FOX_RECOVERY_DIR FOX_RECOVERY_PATCH
else
    if [ -z "$FOX_BUILD_DEVICE" -a -z "$BASH_SOURCE" ]; then
        echo "I: This script requires bash. Not processing the $FDEVICE $(basename $0)"
    fi
fi
