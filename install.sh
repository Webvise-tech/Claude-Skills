#!/usr/bin/env bash
# install.sh — link every VCP-Pro skill in this repo into ~/.claude/skills/
#
# Claude Code discovers skills only as DIRECT children of ~/.claude/skills/
# (it does not recurse), so each skill folder is symlinked individually.
# Symlinks keep your edits live and let `git pull` update the skills in place.
#
#   ./install.sh              link all skills into ~/.claude/skills/
#   ./install.sh --uninstall  remove the symlinks this repo created

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${HOME}/.claude/skills"
MODE="${1:-install}"

mkdir -p "$DEST"

linked=0 skipped=0 removed=0

for dir in "$REPO"/*/; do
  name="$(basename "$dir")"
  [ -f "${dir}SKILL.md" ] || continue          # only real skills (folders with a SKILL.md)
  target="${DEST}/${name}"

  if [ "$MODE" = "--uninstall" ]; then
    if [ -L "$target" ] && [ "$(readlink "$target")" = "${dir%/}" ]; then
      rm "$target"; echo "removed  $name"; removed=$((removed+1))
    fi
    continue
  fi

  if [ -e "$target" ] && [ ! -L "$target" ]; then
    echo "SKIP     $name — a real file/dir already exists at $target (not overwriting)"
    skipped=$((skipped+1)); continue
  fi
  ln -sfn "${dir%/}" "$target"
  echo "linked   $name"
  linked=$((linked+1))
done

echo
if [ "$MODE" = "--uninstall" ]; then
  echo "Done. Removed $removed symlink(s). Restart Claude Code."
else
  echo "Done. Linked $linked skill(s), skipped $skipped. Restart Claude Code, then run /help to verify."
fi
