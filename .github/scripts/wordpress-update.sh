#!/usr/bin/env bash
# Updates the WordPress version when wordpress.org releases a new one.
#
# Reads the latest release from api.wordpress.org and compares it with the
# chart appVersion. When newer, it writes the new version to every file that
# carries it; the caller commits, pushes and starts auto-tag.yml (image
# builds, chart image tags + packaging -> index.yaml, repo description).
#
# WordPress publishes x.y.0 releases as "x.y" (wordpress-7.2.0.tar.gz does not
# exist), so files that feed `wp core download --version` get the version as
# published, while Chart.yaml appVersion is padded to x.y.z for auto-tag.
#
# Env:
#   DRY_RUN=true   only report, change nothing
#   GITHUB_OUTPUT  step outputs: updated=true, version=<wp>, app_version=<x.y.z>
set -euo pipefail

CHART="wordpress-alpine/chart/source/Chart.yaml"
VALUES="wordpress-alpine/chart/source/values.yaml"
CHART_README="wordpress-alpine/chart/source/README.md"
CHART_HTML="wordpress-alpine/chart/index.html"
ROOT_README="README.md"
ENV_FILE="wordpress-alpine/.env"
DOCKERFILE="wordpress-alpine/Dockerfile"
DRY_RUN="${DRY_RUN:-false}"
OUT="${GITHUB_OUTPUT:-/dev/null}"

pad() { # 7.2 -> 7.2.0, 7.2.1 -> 7.2.1
  case "$1" in
    *.*.*) echo "$1" ;;
    *)     echo "$1.0" ;;
  esac
}
newer() { # true when $1 > $2
  [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n1)" = "$1" ]
}

CUR_APP=$(sed -nE 's/^appVersion: *"?([0-9.]+)"?.*/\1/p' "$CHART")
CUR_WP=$(sed -nE 's/^    version: *"([0-9.]+)".*/\1/p' "$VALUES" | head -n1)
if [ -z "$CUR_APP" ] || [ -z "$CUR_WP" ]; then
  echo "::error::Could not read appVersion ($CHART) or env.wp.version ($VALUES)"
  exit 1
fi

# offers[0] is the newest release ("response":"upgrade"/"latest").
LATEST=$(curl -fsSL --retry 3 https://api.wordpress.org/core/version-check/1.7/ \
  | grep -oE '"version":"[0-9]+\.[0-9]+(\.[0-9]+)?"' | head -n1 | sed -E 's/.*:"([^"]+)"/\1/')
if ! echo "$LATEST" | grep -Eq '^[0-9]+\.[0-9]+(\.[0-9]+)?$'; then
  echo "::error::Unexpected WordPress version '$LATEST' from api.wordpress.org"
  exit 1
fi
NEW_APP=$(pad "$LATEST")
echo "Current: appVersion $CUR_APP, wp.version $CUR_WP | Latest WordPress: $LATEST (appVersion $NEW_APP)"

if ! newer "$NEW_APP" "$(pad "$CUR_APP")"; then
  echo "Up to date."
  exit 0
fi

# Must be downloadable before we point installs at it.
if ! curl -fsSI --retry 3 "https://wordpress.org/wordpress-${LATEST}.tar.gz" >/dev/null; then
  echo "::warning::wordpress-${LATEST}.tar.gz is not downloadable yet, trying again next run."
  exit 0
fi

echo "New WordPress: $CUR_WP -> $LATEST"
if [ "$DRY_RUN" = "true" ]; then
  echo "Dry run: not changing files."
  exit 0
fi

MINOR=$(echo "$LATEST" | cut -d. -f1-2)
sed -i -E "s/^appVersion: .*/appVersion: \"$NEW_APP\"/" "$CHART"
sed -i -E "s/^(    version: )\"$CUR_WP\"/\1\"$LATEST\"/" "$VALUES"
sed -i -E "s/^(    version: )$CUR_WP\$/\1$LATEST/" "$CHART_README" "$CHART_HTML"
sed -i -E "s/^(\* Wordpress version: +)[0-9.]+/\1$MINOR/" "$ROOT_README"
sed -i -E "s/^WORDPRESS_VERSION=.*/WORDPRESS_VERSION=$LATEST/" "$ENV_FILE"
sed -i -E "s/^ARG WORDPRESS_VERSION=\"[0-9.]+\"/ARG WORDPRESS_VERSION=\"$LATEST\"/" "$DOCKERFILE"
sed -i -E "s/(Custom wordpress )[0-9.]+( image)/\1$LATEST\2/" "$DOCKERFILE"

# Fail loudly if a file's format drifted and a replacement silently missed.
check() { grep -qE "$2" "$1" || { echo "::error::$1 was not updated (expected /$2/)"; exit 1; }; }
check "$CHART"        "^appVersion: \"$NEW_APP\"$"
check "$VALUES"       "^    version: \"$LATEST\""
check "$CHART_README" "^    version: $LATEST\$"
check "$CHART_HTML"   "^    version: $LATEST\$"
check "$ROOT_README"  "^\* Wordpress version: +$MINOR\$"
check "$ENV_FILE"     "^WORDPRESS_VERSION=$LATEST\$"
check "$DOCKERFILE"   "^ARG WORDPRESS_VERSION=\"$LATEST\""
check "$DOCKERFILE"   "Custom wordpress $LATEST image"
git --no-pager diff --stat

{
  echo "updated=true"
  echo "version=$LATEST"
  echo "app_version=$NEW_APP"
} >> "$OUT"
