#
# build/envsetup.sh sources this file. It applies the raphael fixes that live
# outside the device tree, in system/vold and bootable/recovery. Each patch is
# applied once and skipped when it is already in place.
#
RAPHAEL_TREE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAPHAEL_TOP="$(cd "$RAPHAEL_TREE_DIR/../../.." && pwd)"

# TWRP 12.1 vold cannot read Android 11 and older (keystore v1) synthetic password
# keys, so the PIN is rejected on legacy FBEv1 ROMs.
RAPHAEL_VOLD_DIR="$RAPHAEL_TOP/system/vold"
RAPHAEL_VOLD_PATCH="$RAPHAEL_TREE_DIR/patches/system/vold/0001-Decrypt-fallback-to-legacy-keystore-v1-SP-key.patch"
if git -C "$RAPHAEL_VOLD_DIR" apply --reverse --check "$RAPHAEL_VOLD_PATCH" >/dev/null 2>&1; then
    echo "I: vold legacy keystore patch already applied"
elif git -C "$RAPHAEL_VOLD_DIR" apply "$RAPHAEL_VOLD_PATCH"; then
    echo "I: vold legacy keystore patch applied"
else
    echo "E: FAILED to apply $RAPHAEL_VOLD_PATCH - legacy ROM PIN decryption will not work"
    # Fail the GitHub Actions build rather than ship a recovery without the fix.
    if [ "${GITHUB_ACTIONS:-}" = true ]; then
        exit 1
    fi
fi

# Recovery replaces /data with the ROM fstab's lines, which drops inlinecrypt on
# Android 10 MIUI. Let merge-fstab.sh keep our fstab on legacy ROMs.
RAPHAEL_RECOVERY_DIR="$RAPHAEL_TOP/bootable/recovery"
RAPHAEL_RECOVERY_PATCH="$RAPHAEL_TREE_DIR/patches/bootable/recovery/0001-partitionmanager-Skip-additional-fstab-on-request.patch"
if git -C "$RAPHAEL_RECOVERY_DIR" apply --reverse --check "$RAPHAEL_RECOVERY_PATCH" >/dev/null 2>&1; then
    echo "I: recovery legacy fstab patch already applied"
elif git -C "$RAPHAEL_RECOVERY_DIR" apply "$RAPHAEL_RECOVERY_PATCH"; then
    echo "I: recovery legacy fstab patch applied"
else
    echo "E: FAILED to apply $RAPHAEL_RECOVERY_PATCH - legacy fstab override unavailable"
    if [ "${GITHUB_ACTIONS:-}" = true ]; then
        exit 1
    fi
fi

# A zip can switch between legacy and dynamic partitions. Run runatboot.sh after each
# zip, so GApps flashed next in the same session see the real layout.
RAPHAEL_INSTALL_PATCH="$RAPHAEL_TREE_DIR/patches/bootable/recovery/0002-twinstall-Run-runatboot.sh-after-each-zip.patch"
if git -C "$RAPHAEL_RECOVERY_DIR" apply --reverse --check "$RAPHAEL_INSTALL_PATCH" >/dev/null 2>&1; then
    echo "I: recovery runatboot patch already applied"
elif git -C "$RAPHAEL_RECOVERY_DIR" apply "$RAPHAEL_INSTALL_PATCH"; then
    echo "I: recovery runatboot patch applied"
else
    echo "E: FAILED to apply $RAPHAEL_INSTALL_PATCH - GApps may fail after a layout change"
    if [ "${GITHUB_ACTIONS:-}" = true ]; then
        exit 1
    fi
fi
unset RAPHAEL_TREE_DIR RAPHAEL_TOP RAPHAEL_VOLD_DIR RAPHAEL_VOLD_PATCH RAPHAEL_RECOVERY_DIR RAPHAEL_RECOVERY_PATCH RAPHAEL_INSTALL_PATCH
