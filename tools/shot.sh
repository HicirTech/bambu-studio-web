#!/bin/bash
# shot.sh <out.png>: picture of the program without opening the page.
# BAMBU_HOST: SSH target of the Docker host, for example root@server; empty means this machine.
# BAMBU_CONTAINER: container name. Needs python with numpy and Pillow. On Windows pass a C:/... path.
set -e
[ -n "$1" ] || { echo "usage: shot.sh <out.png>"; exit 2; }
CONTAINER=${BAMBU_CONTAINER:-bambu-studio-web}
on_host() { if [ -n "$BAMBU_HOST" ]; then ssh -o BatchMode=yes "$BAMBU_HOST" "$1"; else sh -c "$1"; fi; }
S=$(mktemp -d); trap 'rm -rf "$S"' EXIT

# Inside the container: dump every visible top-level window with its position.
DUMP='rm -rf /tmp/shot; mkdir -p /tmp/shot; cd /tmp/shot
for id in $(xwininfo -root -children | grep -oE "^ +0x[0-9a-f]+"); do
    xwininfo -id $id > info; grep -q IsViewable info || continue
    xwd -silent -id $id -out w_$id.xwd 2>/dev/null || continue
    awk -v i=$id "/Absolute upper-left X/{x=\$4} /Absolute upper-left Y/{y=\$4} END{print i,x,y}" info >> pos
done
tar cf - w_*.xwd pos'
on_host "docker exec -u abc -e DISPLAY=:0 $CONTAINER sh -c '$DUMP'" > "$S/windows.tar"
tar xf "$S/windows.tar" -C "$S"

python - "$S" "$1" <<'P'
import glob, os, struct, sys
import numpy as np
from PIL import Image

folder, out = sys.argv[1:3]
position = {}
for line in open(folder + '/pos'):
    window, x, y = line.split()
    position[window] = int(x), int(y)

windows = []
for name in glob.glob(folder + '/w_*.xwd'):
    data = open(name, 'rb').read()
    header = struct.unpack('>25I', data[:100])
    header_size, width, height, byte_order = header[0], header[4], header[5], header[7]
    bits, row_size, colours = header[11], header[12], header[19]
    start, size = header_size + colours * 12, bits // 8
    if size not in (3, 4) or len(data) < start + row_size * height:
        continue
    rows = np.frombuffer(data, np.uint8, row_size * height, start).reshape(height, row_size)
    pixels = rows[:, :width * size].reshape(height, width, size)
    pixels = pixels[..., [2, 1, 0]] if byte_order == 0 else pixels[..., -3:]
    windows.append((width * height, position[os.path.basename(name)[2:-4]], pixels))
if not windows:
    sys.exit('no visible window')

windows.sort(key=lambda w: -w[0])
picture = Image.new('RGB', (max(p[0] + a.shape[1] for _, p, a in windows), max(p[1] + a.shape[0] for _, p, a in windows)))
for _, place, pixels in windows:
    picture.paste(Image.fromarray(pixels.copy()), place)
picture.save(out)
print(out, picture.size)
P
