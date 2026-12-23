#!/system/bin/sh

# The build hardcodes ro.boot.dynamic_partitions=true, also on legacy ROMs, and
# MindTheGapps then looks for /dev/block/mapper/system. Report the real layout.
# TWRP runs this at startup; patches/bootable/recovery/0002 runs it again after each zip.
# Do not move it to merge-fstab.sh: resetprop at "on fs" hangs EFE FBEv1 at the boot logo.
real=false;
if [ "$(dd if=/dev/block/bootdevice/by-name/system bs=1 skip=4096 count=4 2>/dev/null)" = "gDla" ]; then
    real=true;
fi

if [ "$(getprop ro.boot.dynamic_partitions)" != "$real" ]; then
    resetprop -n ro.boot.dynamic_partitions "$real";
    echo "runatboot: ro.boot.dynamic_partitions set to $real" > /dev/kmsg;
fi
exit 0;
