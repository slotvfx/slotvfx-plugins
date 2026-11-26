#!/bin/sh
# Fails unless every place that states the plugin version agrees with VERSION:
# each plugin.json (Claude and Codex), both marketplace files, the dist zip
# names, the README line, the CHANGELOG and every skill's version line.
# build-url-marketplace.sh runs it last; run it on its own before pushing.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
want=$(tr -d '[:space:]' < "$root/VERSION")
bad=0
fail() { echo "Version mismatch: $1 (want $want)" >&2; bad=1; }
for f in "$root"/plugins/*/.claude-plugin/plugin.json "$root"/plugins/*/.codex-plugin/plugin.json; do
  v=$(sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "$f" | head -n 1)
  [ "$v" = "$want" ] || fail "${f#$root/} says ${v:-nothing}"
done
for f in "$root/.claude-plugin/marketplace.json" "$root/dist/marketplace.json"; do
  for v in $(sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "$f"); do
    [ "$v" = "$want" ] || fail "${f#$root/} says $v"
  done
  [ "$(grep -c '"version"' "$f")" -ge 2 ] || fail "${f#$root/} has no version for each plugin"
done
for name in slotvfx slotvfx-windows; do
  [ -f "$root/dist/$name-plugin-$want.zip" ] || fail "dist/$name-plugin-$want.zip is missing"
done
grep -q "^\*\*Version $want\*\*" "$root/README.md" || fail "README.md version line"
grep -q "^## $want " "$root/CHANGELOG.md" || fail "CHANGELOG.md has no '## $want' entry"
# Every skill that states a version must state this one, and create-vfx must state it.
for f in $(grep -l "^SlotVFX skills version:" "$root"/plugins/*/skills/*/SKILL.md); do
  grep -q "^SlotVFX skills version: $want\." "$f" || fail "skills version line in ${f#$root/}"
done
for f in "$root"/plugins/*/skills/create-vfx/SKILL.md; do
  grep -q "^SlotVFX skills version: $want\." "$f" || fail "no skills version line in ${f#$root/}"
done
[ "$bad" = 0 ] && echo "Version $want everywhere"
exit "$bad"
