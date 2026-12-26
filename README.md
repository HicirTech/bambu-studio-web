# bambu-studio-web

Bambu Studio in the browser: slice, send prints, and watch the printer's status and camera from any device, without a
desktop PC that has to stay on.

It runs the official Linux build of [Bambu Studio](https://github.com/bambulab/BambuStudio) in the
[linuxserver/bambustudio](https://github.com/linuxserver/docker-bambustudio) container. This repo adds a Compose setup
with safer defaults for the page, working graphics acceleration, and two helper scripts.

## Requirements

- A Linux host (x86-64) with Docker Compose, and network access from it to the printer
- About 1 GB of free memory, more for large models
- Optional: an Intel or AMD graphics card

## Start

```sh
git clone https://github.com/HicirTech/bambu-studio-web.git
cd bambu-studio-web
mkdir -p config projects
cp .env.example .env
docker compose up -d
```

Open `https://<host>:3001` and accept the self-signed certificate. In the program install the network plugin when it asks
for it, then log in to your Bambu account.

Create the two folders before the first start, as the user whose IDs are in `PUID` and `PGID`. Docker would create them
owned by root, and the program could not save projects.

## Settings

All of them are optional and go into `.env`.

| Variable | Default | Meaning |
|---|---|---|
| `PUID`, `PGID` | `1000` | User and group that own the two folders |
| `TZ` | `Etc/UTC` | Time zone |
| `PORT` | `3001` | Port on the host, optionally with an address: `127.0.0.1:3001` |
| `CONTAINER_PORT` | `3001` | `3001` for HTTPS with a self-signed certificate, `3000` for plain HTTP behind a reverse proxy |
| `WEB_USER` | `bambu` | User name of the page, used only with a password |
| `WEB_PASSWORD` | empty | Password of the page; empty means no login |
| `CONFIG_DIR` | `./config` | Settings and login session |
| `PROJECTS_DIR` | `./projects` | Project files, `/projects` in the program; uploads from the page land here |
| `MEM_LIMIT` | `3g` | Memory limit of the container |

### Graphics card

Set `COMPOSE_FILE=compose.yaml:compose.gpu.yaml` in `.env`. The 3D view, the picture and the video encoding then run on
the card, which can be shared with other containers. Slicing always uses the CPU. Everything works without a card, at
the cost of more CPU load while the page is open.

To check it, look for `encodes H264` in `docker compose logs`.

### Reverse proxy

Set `CONTAINER_PORT=3000` and let the proxy serve HTTPS: browsers play the stream only on HTTPS pages. The proxy has to
pass WebSockets and the original `Host` header. If the page stays at "Waiting for stream...", check these two first.

## Security

Anyone who can open the page can use the logged-in Bambu account and control the printer. By default there is no login,
which suits a trusted home network. Set `WEB_PASSWORD` if others share your network, and do not expose the page to the
internet.

The image also offers a root terminal and a program launcher in the page, and accepts the stream from any website. This
setup turns all three off.

`config/` holds the login session. Do not share it or commit it.

## Helper scripts

They work on the running container, on this machine or over SSH with `BAMBU_HOST=user@host`.

- `tools/shot.sh <out.png>`: picture of the program without opening the page. Needs Python with NumPy and Pillow.
- `tools/tab.sh <x> <y>`: clicks a tab in the top bar. It refuses any other place, because the device page has pause and
  stop buttons.

## Update

Change the tag and the digest of the image in `compose.yaml` together, then run `docker compose up -d`.
