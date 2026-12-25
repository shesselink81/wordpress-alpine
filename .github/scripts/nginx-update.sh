#!/usr/bin/env bash
# Watches the nginx base image for new nginx releases.
#
# 1. When the base image (FROM in the nginx Dockerfile) ships a newer nginx, or
#    a newer Alpine package release of the same nginx, than NGINX_MIN_VERSION:
#    raise NGINX_MIN_VERSION. The caller pushes the commit and starts
#    auto-tag.yml, which builds the images and updates the chart.
# 2. When nginx.org has a newer stable branch than the FROM tag (e.g. 1.32 while
#    we follow 1.30): only warn. The old branch gets no more fixes, but the new
#    tag (nginx + alpine version) has to be picked by hand.
#
# Env:
#   DRY_RUN=true   only report, change nothing
#   GITHUB_OUTPUT  step outputs: updated=true|false, version=<x.y.z-rN>
set -euo pipefail

DOCKERFILE="wordpress-alpine/nginx/Dockerfile"
DRY_RUN="${DRY_RUN:-false}"
OUT="${GITHUB_OUTPUT:-/dev/null}"

newest() { printf '%s\n' "$@" | sort -V | tail -n1; }

# --- current state from the Dockerfile ---------------------------------------
BASE_IMAGE=$(sed -nE 's/^FROM ([^[:space:]]*nginx:[^[:space:]]+).*/\1/p' "$DOCKERFILE" | head -n1)
CUR_MIN=$(sed -nE 's/^ARG NGINX_MIN_VERSION="([0-9.]+-r[0-9]+)".*/\1/p' "$DOCKERFILE")
BRANCH=$(echo "$BASE_IMAGE" | sed -nE 's/.*:([0-9]+\.[0-9]+).*/\1/p')
if [ -z "$BASE_IMAGE" ] || [ -z "$CUR_MIN" ] || [ -z "$BRANCH" ]; then
  echo "::error::Could not read FROM / NGINX_MIN_VERSION from $DOCKERFILE"
  exit 1
fi
echo "Base image: $BASE_IMAGE (nginx $BRANCH), NGINX_MIN_VERSION: $CUR_MIN"

# --- 1. newer stable branch on nginx.org (warning only) ------------------------
# Stable branches have an even minor version. Never block the update on this.
STABLE=$(curl -fsSL --retry 3 --max-time 30 https://nginx.org/en/download.html \
  | grep -oE 'nginx-[0-9]+\.[0-9]*[02468]\.[0-9]+\.tar\.gz' \
  | sed -E 's/^nginx-([0-9]+\.[0-9]+)\..*/\1/' | sort -uV | tail -n1 || true)
echo "Newest stable branch on nginx.org: ${STABLE:-unknown}"
if [ -z "$STABLE" ]; then
  echo "::warning title=nginx.org check failed::Could not read the stable branch from nginx.org."
elif [ "$STABLE" != "$BRANCH" ] && [ "$(newest "$STABLE" "$BRANCH")" = "$STABLE" ]; then
  echo "::warning title=New nginx stable branch::nginx $STABLE is the stable branch, $DOCKERFILE still follows $BRANCH. Update the FROM tag by hand."
fi

# --- 2. nginx version in the base image ------------------------------------------
# dhi.io refuses anonymous pulls. Read the version with a buildx build, the same
# way docker-publish-nginx-alpine.yml pulls the image, so no extra login is needed.
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
DEST="$TMP"
if command -v cygpath >/dev/null; then DEST=$(cygpath -m "$TMP"); fi   # Git Bash
docker buildx build --pull --progress plain --output "type=local,dest=$DEST" - <<DOCKER
FROM $BASE_IMAGE AS base
RUN printf '%s-r%s' "\$NGINX_VERSION" "\$PKG_RELEASE" > /tmp/nginx-version
FROM scratch
COPY --from=base /tmp/nginx-version /nginx-version
DOCKER
BASE_VER=$(cat "$TMP/nginx-version")
if ! echo "$BASE_VER" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+-r[0-9]+$'; then
  echo "::error::Unexpected nginx version '$BASE_VER' in $BASE_IMAGE"
  exit 1
fi
echo "nginx in $BASE_IMAGE: $BASE_VER"

if [ "$(newest "$CUR_MIN" "$BASE_VER")" = "$CUR_MIN" ]; then
  echo "Up to date: base image nginx $BASE_VER <= NGINX_MIN_VERSION $CUR_MIN."
  exit 0
fi

echo "New nginx in base image: $CUR_MIN -> $BASE_VER"
if [ "$DRY_RUN" = "true" ]; then
  echo "Dry run: not changing files."
  exit 0
fi

sed -i -E "s/^ARG NGINX_MIN_VERSION=\"[^\"]+\"/ARG NGINX_MIN_VERSION=\"$BASE_VER\"/" "$DOCKERFILE"
git --no-pager diff --stat

echo "updated=true" >> "$OUT"
echo "version=$BASE_VER" >> "$OUT"
