#!/bin/bash
# tab.sh <x> <y>: click a tab in the program's top bar. Take a picture with shot.sh first to read the position.
# It clicks only inside the tab bar, and only when the pointer really is there: the device page has pause and stop.
# BAMBU_HOST and BAMBU_CONTAINER as in shot.sh.
CONTAINER=${BAMBU_CONTAINER:-bambu-studio-web}
on_host() { if [ -n "$BAMBU_HOST" ]; then ssh -o BatchMode=yes "$BAMBU_HOST" "$1"; else sh -c "$1"; fi; }
[[ "$1" =~ ^[0-9]+$ && "$2" =~ ^[0-9]+$ ]] || { echo "usage: tab.sh <x> <y>"; exit 2; }
[ "$2" -ge 60 ] && [ "$2" -le 96 ] || { echo "not the tab bar"; exit 1; }
on_host "docker exec -u abc -e DISPLAY=:0 $CONTAINER sh -c 'xdotool mousemove $1 $2; sleep 0.3
xdotool getmouselocation | grep -q \"^x:$1 y:$2 \" && xdotool click 1 && echo clicked'"
