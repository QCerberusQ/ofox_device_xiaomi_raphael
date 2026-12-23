#!/system/bin/sh

# A ROM zip can change the layout (legacy <-> dynamic) before the next zip is flashed.
exec /system/bin/sh /system/bin/runatboot.sh;
