#!/bin/sh
# qbittorrentee 构建脚本：./build.sh [VERSION]
# 详见 总结.md §4.5
set -e
cd "$(dirname "$0")"

VERSION="${1:-latest}"
if [ "$VERSION" = latest ]; then
  TAG=$(curl -sf "https://api.github.com/repos/c0re100/qBittorrent-Enhanced-Edition/releases/latest" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p')
  VERSION=${TAG#release-}
fi

podman build --quiet --build-arg QBT_VERSION="$VERSION" -t "localhost/qbittorrentee:${VERSION}" -f Containerfile .
