#!/usr/bin/with-contenv bash
# The image has its own step for this (init-video), but in v02.09.02.62-ls183 it leaves the user out of the group of
# /dev/dri. The picture is then composed and encoded by the CPU, and the log says "Permission denied" for renderD128.
for d in /dev/dri/renderD* /dev/dri/card*; do
    [ -c "$d" ] || continue
    gid=$(stat -c %g "$d"); id -G abc | tr " " "\n" | grep -qx "$gid" && continue
    getent group "$gid" > /dev/null || groupadd -g "$gid" gpu
    usermod -aG "$(getent group "$gid" | cut -d: -f1)" abc && echo "[gpu] abc joined group $gid for $d"
done
