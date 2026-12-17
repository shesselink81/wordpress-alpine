#!/usr/bin/env bash
# Watches php.net and the wordpress base image for new PHP patch releases.
#
# 1. php.net announces critical security releases a day or more ahead
#    ("Upcoming Critical PHP Security Release"). A recent announcement
#    opens a heads-up GitHub issue (once per announcement).
# 2. Once Docker Hub has rebuilt the base image (FROM in the Dockerfile) with
#    a newer PHP than PHP_MIN_VERSION, raise PHP_MIN_VERSION and the PHP
#    version in the chart docs, and commit. The caller pushes the commit and
#    starts auto-tag.yml, which builds the images and updates the chart.
#
# Env:
#   DRY_RUN=true          only report, change nothing
#   ANNOUNCE_MAX_AGE_DAYS announcements older than this are ignored (default 14)
#   GITHUB_OUTPUT         step outputs: updated=true|false, version=<x.y.z>
set -euo pipefail

DOCKERFILE="wordpress-alpine/Dockerfile"
CHART_README="wordpress-alpine/chart/source/README.md"
CHART_HTML="wordpress-alpine/chart/index.html"
DRY_RUN="${DRY_RUN:-false}"
MAX_AGE="${ANNOUNCE_MAX_AGE_DAYS:-14}"
OUT="${GITHUB_OUTPUT:-/dev/null}"
ISSUE_PREFIX="PHP security release announced"

# --- current state from the Dockerfile ---------------------------------------
BASE_TAG=$(sed -nE 's/^FROM (wordpress:[^[:space:]]+).*/\1/p' "$DOCKERFILE" | head -n1)
CUR_MIN=$(sed -nE 's/^ARG PHP_MIN_VERSION="([0-9.]+)".*/\1/p' "$DOCKERFILE")
if [ -z "$BASE_TAG" ] || [ -z "$CUR_MIN" ]; then
  echo "::error::Could not read FROM / PHP_MIN_VERSION from $DOCKERFILE"
  exit 1
fi
MINOR=$(echo "$BASE_TAG" | sed -nE 's/.*php([0-9]+\.[0-9]+).*/\1/p')
echo "Base image: $BASE_TAG (PHP $MINOR), PHP_MIN_VERSION: $CUR_MIN"

# --- 1. php.net announcements --------------------------------------------------
HOME_HTML=$(curl -fsSL --retry 3 https://www.php.net/)

# Newest "... PHP x.y.z ... Released!" entry for our branch (front page is newest first).
REL=$(printf '%s\n' "$HOME_HTML" \
  | grep -oE "id=\"[0-9-]+\">[^<]*PHP ${MINOR//./\\.}\.[0-9]+[^<]*Released!" \
  | head -n1 | sed -E "s/^id=\"([0-9]{4}-[0-9]{2}-[0-9]{2})-[0-9]+\">.*PHP (${MINOR//./\\.}\.[0-9]+).*/\1|\2/" || true)
REL_DAY=${REL%%|*}
REL_VER=${REL##*|}
echo "Newest PHP $MINOR release on php.net: ${REL_VER:-unknown} (${REL_DAY:-unknown})"
# News entries look like: <a href="https://www.php.net/archive/2026.php#2026-12-16-1" id="2026-12-16-1">Upcoming Critical PHP Security Release</a>
ANNOUNCEMENTS=$(printf '%s\n' "$HOME_HTML" \
  | grep -oE '<a href="https://www\.php\.net/archive/[0-9]{4}\.php#[0-9-]+" id="[0-9-]+">[^<]*Upcoming[^<]*Security Release[^<]*</a>' \
  | sed -E 's#<a href="([^"]+)" id="([0-9-]+)">([^<]*)</a>#\2|\1|\3#' || true)
CUTOFF=$(date -u -d "-${MAX_AGE} days" +%Y-%m-%d)

while IFS='|' read -r ID URL TITLE; do
  [ -n "${ID:-}" ] || continue
  DAY=${ID%-*}
  if [[ "$DAY" < "$CUTOFF" ]]; then
    echo "Announcement $ID is older than $MAX_AGE days, ignoring."
    continue
  fi
  # Already handled: a release on/after the announcement is in PHP_MIN_VERSION.
  if [ -n "$REL_VER" ] && [[ ! "$REL_DAY" < "$DAY" ]] \
     && [ "$(printf '%s\n%s\n' "$REL_VER" "$CUR_MIN" | sort -V | tail -n1)" = "$CUR_MIN" ]; then
    echo "Announcement $ID already handled (PHP $REL_VER released $REL_DAY, PHP_MIN_VERSION $CUR_MIN)."
    continue
  fi
  ISSUE_TITLE="$ISSUE_PREFIX: $TITLE ($DAY)"
  echo "Announcement found: $ISSUE_TITLE -> $URL"
  if [ "$DRY_RUN" = "true" ]; then
    continue
  fi
  # Always visible in the run summary, also when the repo has issues disabled.
  echo "::warning title=PHP security release announced::$TITLE ($DAY): $URL"
  if ! EXISTING=$(gh issue list --state all --search "\"$ISSUE_TITLE\" in:title" --json title --jq ".[] | select(.title == \"$ISSUE_TITLE\") | .title" 2>"${RUNNER_TEMP:-/tmp}/gh-issue.err"); then
    echo "Cannot use issues ($(cat "${RUNNER_TEMP:-/tmp}/gh-issue.err")), skipping heads-up issue."
    continue
  fi
  if [ -n "$EXISTING" ]; then
    echo "Issue already exists."
    continue
  fi
  gh issue create --title "$ISSUE_TITLE" --body "$(printf '%s\n\n%s\n\n%s\n' \
    "php.net announced an upcoming PHP security release: $URL" \
    "The **PHP security update** workflow checks \`$BASE_TAG\` every 2 hours. As soon as Docker Hub ships it with a newer PHP than $CUR_MIN, the workflow raises \`PHP_MIN_VERSION\`, rebuilds the images and updates the Helm chart, then closes this issue." \
    "Nothing to do unless the rebuild has not happened within a day or two of the PHP release.")" \
    || echo "::warning::Could not create heads-up issue."
done <<< "$ANNOUNCEMENTS"

# --- 2. base image PHP version ---------------------------------------------------
# All platforms of the tag carry the same PHP_VERSION env.
BASE_PHP=$(docker buildx imagetools inspect "$BASE_TAG" --format '{{json .Image}}' \
  | grep -oE '"PHP_VERSION=[0-9.]+"' | head -n1 | tr -d '"' | sed 's/^PHP_VERSION=//')
if ! echo "$BASE_PHP" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
  echo "::error::Unexpected PHP version '$BASE_PHP' in $BASE_TAG"
  exit 1
fi
echo "PHP in $BASE_TAG: $BASE_PHP"

if [ "$(printf '%s\n%s\n' "$CUR_MIN" "$BASE_PHP" | sort -V | tail -n1)" = "$CUR_MIN" ]; then
  echo "Up to date: base image PHP $BASE_PHP <= PHP_MIN_VERSION $CUR_MIN."
  exit 0
fi

echo "New PHP in base image: $CUR_MIN -> $BASE_PHP"
if [ "$DRY_RUN" = "true" ]; then
  echo "Dry run: not changing files."
  exit 0
fi

sed -i -E "s/^ARG PHP_MIN_VERSION=\"[0-9.]+\"/ARG PHP_MIN_VERSION=\"$BASE_PHP\"/" "$DOCKERFILE"
sed -i -E "s/^# Minimum PHP patch level:.*/# Minimum PHP patch level: the base image must ship at least this PHP (auto-updated by php-security-update.yml)./" "$DOCKERFILE"
sed -i -E "/^# PHP version$/{n;s/^[0-9]+\.[0-9]+\.[0-9]+ .*/$BASE_PHP  Latest PHP patch release in the base image (auto-updated)/}" "$CHART_README"
sed -i -E "s#(<li>WordPress PHP-FPM \(Alpine\)), PHP [0-9.]+[^<]*</li>#\1, PHP $BASE_PHP</li>#" "$CHART_HTML"
git --no-pager diff --stat

echo "updated=true" >> "$OUT"
echo "version=$BASE_PHP" >> "$OUT"
