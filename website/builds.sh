#!/bin/bash
# Writes _builds.md, about the latest build of the desktop application: the release
# that .github/workflows/desktop.yaml makes. Run it before `quarto render`, which
# needs the file.
# BUILDS_RELEASE can be a file with the release, to try the page without GitHub.
set -euo pipefail
cd "$(dirname "$0")"
repo=systemic-maps/systemic
url=https://github.com/$repo

if [ -n "${BUILDS_RELEASE:-}" ]; then
  release=$(cat "$BUILDS_RELEASE")
elif ! release=$(gh api "repos/$repo/releases/tags/desktop" 2> builds.log); then
  # Only when there is none: the page must not lose its downloads for another reason.
  grep -q "HTTP 404" builds.log || { cat builds.log >&2; exit 1; }
  echo "There is no build yet. In the meantime, use systemic from R." > _builds.md
  exit
fi

jq -r --arg url "$url" '
  def build($title; $about; $extension):
    .assets[] | select(.name | endswith($extension)) |
    "::: {.g-col-12 .g-col-md-6 .build}",
    "### \($title)", "", $about, "",
    "[Download (\(.size / 1048576 | round) MB)](\(.browser_download_url)){.btn .btn-primary}", "",
    "SHA-256: `\(.digest // "unknown" | ltrimstr("sha256:"))`",
    ":::", "";
  .target_commitish as $sha |
  "Latest build: **\(.published_at | fromdate | strftime("%-d %B %Y, %H:%M")) UTC**, " +
  "from commit [`\($sha[:7])`](\($url)/commit/\($sha)). " +
  "See the [log of the build](\(.body | capture("(?<run>https://github.com/[^ )]+/actions/runs/[0-9]+)").run)) " +
  "and [what changed](\($url)/blob/\($sha)/NEWS.md).", "",
  "::: {.grid}", "",
  build("Mac"; "For Macs with Apple silicon (M1 or later)."; ".dmg"),
  build("Windows"; "For 64-bit Windows."; ".exe"),
  ":::"
' <<< "$release" > _builds.md
