#!/bin/sh
# Refresh ~/.cache/env/.env.cache from the template in ~/.config/.env.template.
#
# TODO: wire this up to rbw (e.g. `rbw get <name>`) instead of a manual edit.
# Until then, populate the cache by hand with `export KEY="value"` lines
# (chmod 600) and the zsh early-init will source it directly.

CACHE_FILE="$HOME/.cache/env/.env.cache"
TEMPLATE_FILE="$HOME/.config/.env.template"

if [ ! -f "$TEMPLATE_FILE" ]; then
  echo "❌ Template file not found: $TEMPLATE_FILE"
  exit 1
fi

mkdir -p "$HOME/.cache/env"

if [ -f "$CACHE_FILE" ]; then
  echo "✅ $CACHE_FILE already exists; leaving it untouched"
  exit 0
fi

echo "⚠️  $CACHE_FILE is missing and no secret backend is wired up yet."
echo "    Populate it manually from $TEMPLATE_FILE (export KEY=\"value\" lines),"
echo "    e.g. via: rbw get <item>"
echo "    then re-run this script."
exit 1
