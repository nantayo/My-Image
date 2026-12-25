#!/bin/sh
# mihoyobbs 构建脚本：./build.sh [UPSTREAM_TAG]
# UPSTREAM_TAG 为 womsxd/mihoyo-bbs 的日期 tag（如 2026-11-25）
set -e
cd "$(dirname "$0")"

UPSTREAM="${1:-latest}"
if [ "$UPSTREAM" = latest ]; then
  UPSTREAM=$(curl -sf "https://hub.docker.com/v2/repositories/womsxd/mihoyo-bbs/tags?page_size=100" | grep -o '"name":"[^"]*"' | cut -d'"' -f4 | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' | sort -r | head -1)
fi
VERSION=$(echo "$UPSTREAM" | tr -d -)

podman build --quiet --build-arg UPSTREAM_TAG="$UPSTREAM" --build-arg UPSTREAM_VERSION="$VERSION" -t "localhost/mihoyobbs:${VERSION}" -f Containerfile .
