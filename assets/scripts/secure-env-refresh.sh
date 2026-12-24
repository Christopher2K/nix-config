#!/bin/sh
# Refresh ~/.cache/env/.env.cache by resolving {{ rbw://... }} references
# in ~/.config/.env.template against the unlocked rbw vault.
#
# Stock rbw has no template/export command (upstream doy/rbw#246), so this
# renders the template line by line, replacing each placeholder with the
# result of `rbw get -f <field> [--folder <folder>] <name>`.
#
# Reference forms:
#   {{ rbw://<name>/<field> }}          bare name (must be unique)
#   {{ rbw://<folder>/<name>/<field> }} folder-qualified name
#   {{ rbw://<uuid> }}                  UUID, password field
#   {{ rbw://<uuid>/<field> }}          UUID, named field
#
# Usage: secure-env-refresh.sh [--force]
#   --force  re-render even if the cache already exists
# Env overrides: CACHE_FILE, TEMPLATE_FILE
#
# The cache is written atomically (temp file + rename, mode 600); a failed
# lookup leaves any previous cache untouched and exits non-zero.

set -u

CACHE_FILE="${CACHE_FILE:-$HOME/.cache/env/.env.cache}"
TEMPLATE_FILE="${TEMPLATE_FILE:-$HOME/.config/.env.template}"
CACHE_DIR="$(dirname "$CACHE_FILE")"

usage() {
  echo "Usage: $0 [--force]" >&2
}

force=0
while [ $# -gt 0 ]; do
  case "$1" in
    --force | -f) force=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "❌ Unknown option: $1" >&2
      usage
      exit 2
      ;;
  esac
  shift
done

if [ ! -f "$TEMPLATE_FILE" ]; then
  echo "❌ Template file not found: $TEMPLATE_FILE" >&2
  exit 1
fi

mkdir -p "$CACHE_DIR" || exit 1

if [ -f "$CACHE_FILE" ] && [ "$force" -eq 0 ]; then
  echo "✅ $CACHE_FILE already exists; leaving it untouched (use --force to re-render)"
  exit 0
fi

if ! rbw unlocked >/dev/null 2>&1; then
  echo "🔓 rbw is locked; unlocking..."
  rbw unlock || {
    echo "❌ rbw unlock failed; unlock the vault first (rbw unlock)" >&2
    exit 1
  }
fi

TMP="$(mktemp "$CACHE_DIR/.env.cache.XXXXXX")" || exit 1
trap 'rm -f "$TMP"' EXIT HUP INT TERM

fail() {
  echo "❌ $1" >&2
  exit 1
}

# Escape a secret for embedding in a double-quoted shell string.
shell_escape() {
  _esc=
  _v=$1
  while [ -n "$_v" ]; do
    _c=${_v%"${_v#?}"}
    _v=${_v#?}
    case "$_c" in
      '\' | '"' | '`' | '$') _esc="$_esc\\$_c" ;;
      *) _esc="$_esc$_c" ;;
    esac
  done
  printf '%s' "$_esc"
}

# Resolve one rbw:// reference and print the escaped value.
# Errors abort the whole render so a partial cache is never written.
resolve_ref() {
  _ref=$1
  _folder=
  _name=
  _field=

  # Split the reference on '/': 1 segment = name, 2 = name/field,
  # 3 = folder/name/field.
  _rest=$_ref
  _n=0
  _first=
  _second=
  _third=
  while [ -n "$_rest" ]; do
    case "$_rest" in
      */*) _seg=${_rest%%/*}; _rest=${_rest#*/} ;;
      *) _seg=$_rest; _rest= ;;
    esac
    case "$_n" in
      0) _first=$_seg ;;
      1) _second=$_seg ;;
      2) _third=$_seg ;;
    esac
    _n=$((_n + 1))
  done

  case "$_n" in
    1) _name=$_first; _field=password ;;
    2) _name=$_first; _field=$_second ;;
    3) _folder=$_first; _name=$_second; _field=$_third ;;
    *) fail "malformed rbw:// reference: '$_ref'" ;;
  esac

  [ -n "$_name" ] && [ -n "$_field" ] || fail "malformed rbw:// reference: '$_ref'"

  if [ -n "$_folder" ]; then
    _value="$(rbw get -f "$_field" --folder "$_folder" "$_name")" ||
      fail "rbw get failed for rbw://$_ref (vault locked, no such entry, or ambiguous name)"
  else
    _value="$(rbw get -f "$_field" "$_name")" ||
      fail "rbw get failed for rbw://$_ref (vault locked, no such entry, or ambiguous name)"
  fi

  # rbw exits 0 with empty output for a missing field (e.g. -f password on
  # a Secure Note), so reject empty values explicitly.
  [ -n "$_value" ] || fail "empty value for rbw://$_ref (missing field?)"

  # Literal newline in the case pattern (command substitution would strip it).
  case "$_value" in
    *'
'*) fail "multi-line value for rbw://$_ref; env cache is single-line" ;;
  esac

  shell_escape "$_value"
}

while IFS= read -r _line || [ -n "$_line" ]; do
  case "$_line" in
    *'{{ rbw://'*'}}'* )
      _ref=${_line#*'{{ rbw://'}
      _ref=${_ref%%'}}'*}
      # Trim trailing space before '}}' (template style: `{{ rbw://... }}`).
      while :; do
        case "$_ref" in
          *' ') _ref=${_ref% } ;;
          *) break ;;
        esac
      done
      _before=${_line%%'{{'*}
      _after=${_line#*'}}'}
      _escaped="$(resolve_ref "$_ref")" || exit 1
      printf '%s%s%s\n' "$_before" "$_escaped" "$_after" >>"$TMP" ||
        fail "failed writing $TMP"
      ;;
    *'{{'* )
      fail "unsupported placeholder in $TEMPLATE_FILE: $_line"
      ;;
    *)
      printf '%s\n' "$_line" >>"$TMP" || fail "failed writing $TMP"
      ;;
  esac
done <"$TEMPLATE_FILE" || fail "failed reading $TEMPLATE_FILE"

chmod 600 "$TMP" || fail "failed chmod $TMP"
mv -f "$TMP" "$CACHE_FILE" || fail "failed moving $TMP to $CACHE_FILE"
trap - EXIT HUP INT TERM

echo "✅ Rendered $CACHE_FILE from $TEMPLATE_FILE"
