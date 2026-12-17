#!/usr/bin/env python3
"""Sync the chart web page and chart README with what the chart deploys.

Source of truth:
  - values.yaml          image.fpm / image.nginx / image.init, env.wp.version
  - Dockerfile           ARG PHP_MIN_VERSION (PHP in the published fpm image)
  - Chart.yaml + charts/ dependency charts (mariadb, memcached): their
                         image.repository:image.tag, digest stripped

Rewrites:
  - wordpress-alpine/chart/index.html         image table, PHP line, wp version example
  - wordpress-alpine/chart/source/README.md   image table, PHP version, wp version example

Run from the repo root. Exits 1 when an expected section is missing, so a
format change is noticed instead of silently skipped. Prints what changed.
Usage: python3 .github/scripts/sync-chart-docs.py [--check]
  --check  only report; exit 2 when the files are out of date
"""
import re
import sys
import tarfile
from pathlib import Path

CHART_DIR = Path("wordpress-alpine/chart/source")
VALUES = CHART_DIR / "values.yaml"
CHART = CHART_DIR / "Chart.yaml"
README = CHART_DIR / "README.md"
HTML = Path("wordpress-alpine/chart/index.html")
DOCKERFILE = Path("wordpress-alpine/Dockerfile")


def fail(msg):
    print(f"::error::{msg}")
    sys.exit(1)


def find(pattern, text, what):
    m = re.search(pattern, text, re.M)
    if not m:
        fail(f"Could not find {what}")
    return m.group(1)


def dependency_image(name, chart_text):
    """repository:tag of a dependency chart's default image, without digest."""
    version = find(rf"^- (?:condition: \S+\n  )?name: {name}\n(?:  .*\n)*?  version: (\S+)",
                   chart_text, f"{name} dependency version in {CHART}")
    tgz = CHART_DIR / "charts" / f"{name}-{version}.tgz"
    if not tgz.exists():
        fail(f"{tgz} not found (run helm dependency build first)")
    with tarfile.open(tgz) as tar:
        values = tar.extractfile(f"{name}/values.yaml").read().decode()
    block = find(r"^image:\n((?:[ #].*\n|\n)+?)(?=^\S)", values, f"image block in {tgz}")
    repo = find(r"^  repository: *\"?([^\"\s]+)", block, f"image.repository in {tgz}")
    tag = find(r"^  tag: *\"?([^\"\s]+)", block, f"image.tag in {tgz}").split("@")[0]
    return f"{repo}:{tag}"


def main():
    check_only = "--check" in sys.argv[1:]
    values = VALUES.read_text(encoding="utf-8")
    chart = CHART.read_text(encoding="utf-8")
    dockerfile = DOCKERFILE.read_text(encoding="utf-8")

    images = [
        ("WordPress FPM", find(r"^  fpm: *\"?([^\"\s]+)", values, "image.fpm")),
        ("Nginx", find(r"^  nginx: *\"?([^\"\s]+)", values, "image.nginx")),
        ("Init (WP-CLI)", find(r"^  init: *\"?([^\"\s]+)", values, "image.init")),
        ("Database", dependency_image("mariadb", chart)),
        ("Memcached", dependency_image("memcached", chart)),
    ]
    wp_version = find(r"^    version: *\"?([0-9.]+)\"?", values, "env.wp.version")
    php = find(r'^ARG PHP_MIN_VERSION="([0-9.]+)"', dockerfile, "PHP_MIN_VERSION in Dockerfile")

    # ---- README ------------------------------------------------------------
    readme = README.read_text(encoding="utf-8")
    w1 = max(len("Component"), *(len(c) for c, _ in images))
    w2 = max(len("Image"), *(len(i) + 2 for _, i in images))
    rows = [f"| {'Component'.ljust(w1)} | {'Image'.ljust(w2)} |",
            f"| {'-' * w1} | {'-' * w2} |"]
    rows += [f"| {c.ljust(w1)} | {('`' + i + '`').ljust(w2)} |" for c, i in images]
    new_readme, n1 = re.subn(r"^\| Component .*\n(?:\|.*\n)+", "\n".join(rows) + "\n", readme, flags=re.M)
    new_readme, n2 = re.subn(r"^(# PHP version\n)[^\n]*", rf"\g<1>{php}", new_readme, flags=re.M)
    new_readme, n3 = re.subn(r"^(    version: )\S+$", rf"\g<1>{wp_version}", new_readme, count=1, flags=re.M)
    if not (n1 and n2 and n3):
        fail(f"{README}: image table / '# PHP version' / example 'version:' not found ({n1},{n2},{n3})")

    # ---- index.html ----------------------------------------------------------
    html = HTML.read_text(encoding="utf-8")
    body = "".join(
        "        <tr>\n"
        f"          <td>{c}</td>\n"
        f"          <td><code>{i}</code></td>\n"
        "        </tr>\n"
        for c, i in images
    )
    new_html, n1 = re.subn(r"(<h2>🐳 Container Images</h2>\s*<table>.*?<tbody>\n).*?(\s*</tbody>)",
                           lambda m: m.group(1) + body.rstrip("\n") + m.group(2), html, flags=re.S)
    new_html, n2 = re.subn(r"(<li>WordPress PHP-FPM \(Alpine\)), PHP [^<]*(</li>)",
                           rf"\g<1>, PHP {php}\g<2>", new_html)
    new_html, n3 = re.subn(r"^(    version: )\S+$", rf"\g<1>{wp_version}", new_html, count=1, flags=re.M)
    if not (n1 and n2 and n3):
        fail(f"{HTML}: image table / PHP line / example 'version:' not found ({n1},{n2},{n3})")

    changed = []
    for path, old, new in ((README, readme, new_readme), (HTML, html, new_html)):
        if old != new:
            changed.append(str(path))
            if not check_only:
                path.write_text(new, encoding="utf-8", newline="\n")

    print("Images:", ", ".join(f"{c}={i}" for c, i in images))
    print(f"WordPress {wp_version}, PHP {php}")
    if not changed:
        print("Docs already in sync.")
    elif check_only:
        print("Out of date:", ", ".join(changed))
        sys.exit(2)
    else:
        print("Updated:", ", ".join(changed))


if __name__ == "__main__":
    main()
