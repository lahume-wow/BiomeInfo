#!/usr/bin/env bash
set -euo pipefail
WOW_ADDONS="${WOW_ADDONS:-/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns}"
SRC="$(cd "$(dirname "$0")" && pwd)"
toc=$(cd "$SRC" && ls ./*.toc | head -n1)
ADDON=$(basename "$toc" .toc)

if [ ! -d "$WOW_ADDONS" ]; then
  echo "Dossier introuvable : $WOW_ADDONS" >&2
  echo "Indiquez le bon chemin avec WOW_ADDONS=... ./deploy.sh" >&2
  exit 1
fi

rsync -a --delete \
  --exclude '.git' --exclude '.github' --exclude '.gitignore' --exclude '.gitattributes' \
  --exclude '.pkgmeta' --exclude '.release' --exclude 'tests' --exclude 'branding' \
  --exclude '*.sh' --exclude '*.md' --exclude '*.new' \
  "$SRC/" "$WOW_ADDONS/$ADDON/"
echo "$ADDON copié dans $WOW_ADDONS/$ADDON. Faites /reload en jeu."
