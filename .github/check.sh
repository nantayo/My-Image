#!/bin/sh
set -e

IMAGES="jellyfin mumble-server opencode peerbanhelper qbittorrentee rsshub mihoyobbs"

gh_tag() {
  curl -sf -H "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/$1/releases/latest" | jq -r '.tag_name // empty'
}

hub_tags() {
  curl -sf "https://hub.docker.com/v2/repositories/$1/tags?page_size=100" | jq -r '.results[].name'
}

list_tags() {
  OWNER=${GITHUB_REPOSITORY%%/*}
  TOKEN=$(curl -s -u "$OWNER:$GH_TOKEN" "https://ghcr.io/token?service=ghcr.io&scope=repository:$OWNER/$1:pull" | jq -r '.token // empty')
  [ -n "$TOKEN" ] || { echo "::warning::$1 拿不到 registry token，按无 tag 处理" >&2; echo '{"tags":[]}'; return 0; }
  curl -s -H "Authorization: Bearer $TOKEN" "https://ghcr.io/v2/$OWNER/$1/tags/list" || true
}

MATRIX="["
FAILED=0

for IMAGE in $IMAGES; do
  case "$IMAGE" in
    jellyfin)
      UPSTREAM=$(hub_tags nyanmisaka/jellyfin | grep -E '^[0-9]{6}-amd64' | sort -r | head -1)
      VERSION=${UPSTREAM%%-*}
      ;;
    mumble-server)
      UPSTREAM=$(gh_tag mumble-voip/mumble | sed 's/^v//')
      VERSION=$UPSTREAM
      ;;
    opencode)
      UPSTREAM=$(skopeo list-tags docker://ghcr.io/anomalyco/opencode | jq -r '.Tags[] | ltrimstr("v")' | grep -E '^2\.[0-9]+\.[0-9]+$' | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
      VERSION=$UPSTREAM
      ;;
    peerbanhelper)
      UPSTREAM=$(gh_tag PBH-BTN/PeerBanHelper | sed 's/^v//')
      VERSION=$UPSTREAM
      ;;
    qbittorrentee)
      UPSTREAM=$(gh_tag c0re100/qBittorrent-Enhanced-Edition | sed 's/^release-//')
      VERSION=$UPSTREAM
      ;;
    rsshub)
      UPSTREAM=$(hub_tags diygod/rsshub | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' | sort -r | head -1)
      VERSION=$(echo "$UPSTREAM" | tr -d -)
      ;;
    mihoyobbs)
      UPSTREAM=$(hub_tags womsxd/mihoyo-bbs | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' | sort -r | head -1)
      VERSION=$(echo "$UPSTREAM" | tr -d -)
      ;;
  esac

  if [ -z "$VERSION" ]; then
    echo "::error::$IMAGE 取版本失败: 无法获取上游版本号" >&2
    FAILED=1
    continue
  fi
  TAGS=$(list_tags "$IMAGE")
  if echo "$TAGS" | grep -Fq "\"$VERSION\""; then BUILD=false; else BUILD=true; fi

  echo "$IMAGE $VERSION build=$BUILD" >&2

  [ "$BUILD" = true ] || continue
  [ "$MATRIX" = "[" ] || MATRIX="$MATRIX,"
  MATRIX="$MATRIX{\"image\":\"$IMAGE\",\"upstream\":\"$UPSTREAM\",\"version\":\"$VERSION\"}"
done

printf 'matrix=%s]\n' "$MATRIX"
[ "$FAILED" = 0 ] || exit 1
