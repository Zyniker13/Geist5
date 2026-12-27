#!/bin/bash
# fetch-spec.sh — downloads the UTS #35 (LDML) specification text into a
# git-ignored .spec/ folder for local reference. Unicode's terms of use don't
# allow a public copy of the text, so it is never committed.
#
# Usage: scripts/fetch-spec.sh
# The spec is UTS #35 at the version matching the pinned CLDR release (49.1).

set -euo pipefail

cd "$(dirname "$0")/.."

SPEC_DIR=".spec"
mkdir -p "$SPEC_DIR"

# UTS #35 (LDML) Part 4 (Dates) and the parts of Part 1 and Part 3 the library
# uses. The canonical source is the Unicode website; download the HTML.
BASE="https://www.unicode.org/reports/tr35/tr35-49"
for part in "tr35-dates" "tr35-ldml" "tr35-numbers"; do
  if [ ! -f "$SPEC_DIR/$part.html" ]; then
    echo "fetching $part …"
    curl -fsSL -o "$SPEC_DIR/$part.html" "$BASE/$part.html" || \
      echo "  (could not fetch $part; check the URL by hand)"
  fi
done

echo "spec in $SPEC_DIR/ (git-ignored)"
