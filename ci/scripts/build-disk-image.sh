# shellcheck shell=sh
# Run by ci/tasks/build-disk-image.yml under busybox sh: the imager image
# has no shell of its own.
bb=$PWD/busybox/rootfs/bin/busybox
echo "--- profile"
$bb cat "$PROFILE"
echo "--- imager"
/bin/imager - --output "$PWD/disk-image" < "$PROFILE"
echo "--- output"
$bb ls -l disk-image
