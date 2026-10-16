#!/bin/bash
# Check the Copy.strings files: valid syntax, the same set of keys, no duplicate keys.
# Usage: check_strings.sh [repo root]   (default: current directory)
set -u

ROOT="${1:-.}"
DIR="$ROOT/ScreenDrawer/Resources/Copy"
LANGS="en vi ja zh-Hans"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
status=0

for lang in $LANGS; do
    file="$DIR/$lang.lproj/Copy.strings"
    if [ ! -f "$file" ]; then
        echo "MISSING FILE: $file"
        status=1
        continue
    fi
    if ! plutil -lint -s "$file"; then
        echo "SYNTAX ERROR: $file"
        status=1
    fi
    grep -o '^"[^"]*"' "$file" | tr -d '"' | sort > "$TMP/$lang.all"
    dups="$(uniq -d "$TMP/$lang.all")"
    if [ -n "$dups" ]; then
        echo "DUPLICATE KEYS in $lang (the later entry overrides the earlier one):"
        echo "$dups" | sed 's/^/  /'
        status=1
    fi
    sort -u "$TMP/$lang.all" > "$TMP/$lang"
done

for lang in $LANGS; do
    [ "$lang" = en ] && continue
    [ -f "$TMP/$lang" ] || continue
    missing="$(comm -23 "$TMP/en" "$TMP/$lang")"
    extra="$(comm -13 "$TMP/en" "$TMP/$lang")"
    if [ -n "$missing" ]; then
        echo "$lang is MISSING keys present in en:"
        echo "$missing" | sed 's/^/  /'
        status=1
    fi
    if [ -n "$extra" ]; then
        echo "$lang has EXTRA keys not in en:"
        echo "$extra" | sed 's/^/  /'
        status=1
    fi
done

[ $status -eq 0 ] && echo "OK: $(wc -l < "$TMP/en" | tr -d ' ') keys, all 4 languages present ($LANGS)"
exit $status
