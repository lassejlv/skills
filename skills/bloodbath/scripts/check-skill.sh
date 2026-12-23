#!/usr/bin/env bash
# Compiles everything this skill teaches with the `blood` on PATH (or $BLOOD).
#
#   scripts/check-skill.sh            every ```blood block, then every example app
#   scripts/check-skill.sh docs       only the blocks in SKILL.md and references/
#   scripts/check-skill.sh examples   only the apps in examples/
#
# On a version other than the one SKILL.md names, the first refusal shows what has moved.
# Work happens in a temporary copy, so the skill folder stays clean. Packages are fetched
# from GitHub on the first run.
set -uo pipefail

skill="$(cd "$(dirname "$0")/.." && pwd -P)"
blood="${BLOOD:-blood}"
mode="${1:-all}"
case "$mode" in all|docs|examples) ;; *) echo "usage: check-skill.sh [docs|examples]" >&2; exit 2 ;; esac
command -v "$blood" >/dev/null || { echo "blood is not on PATH; see references/setup.md" >&2; exit 2; }

tmp="$(mktemp -d)"
cleanup() { chmod -R u+w "$tmp" 2>/dev/null; rm -rf "$tmp"; }
trap cleanup EXIT
failures=0

step() {
  local label="$1"; shift
  if "$@" >"$tmp/out" 2>&1; then echo "ok    $label"
  else echo "FAIL  $label"; sed 's/^/      /' "$tmp/out" | head -40; failures=$((failures + 1)); fi
}

# Prints 1 when the clang Blood will use can compile the LLVM 19 IR that wasm builds emit.
wasm_clang() {
  local cc
  for cc in "${BLOOD_CC:-clang}" clang-21 clang-20 clang-19; do
    command -v "$cc" >/dev/null || continue
    [ "$("$cc" -dumpversion | cut -d. -f1)" -ge 19 ] && { echo "$cc"; return; }
  done
}

check_docs() {
  local dir="$tmp/docs" md name
  mkdir -p "$dir"
  sed -e 's/name: "links"/name: "docs"/' -e '/entry:/d' "$skill/examples/links/package.blood" >"$dir/package.blood"
  for md in "$skill"/*.md "$skill"/references/*.md; do
    name="$(basename "$md" .md | tr 'A-Z-' 'a-z_')"
    # Blocks keep their line numbers, so a refusal at docs/http.blood:42 is line 42 of http.md.
    awk -v ns="docs.$name" '
      /^```/ { if (inside) { inside = 0; print ""; next }
               if ($0 == "```blood") { inside = 1; found = 1; print ""; next } }
      inside { print; next }
      NR == 1 { print "namespace " ns; next }
      { print "" }
      END { exit !found }' "$md" >"$dir/$name.blood" || rm -f "$dir/$name.blood"
  done
  cd "$dir" || exit 1
  step "docs: lock packages" "$blood" pkg lock
  step "docs: fetch packages" "$blood" pkg fetch
  step "docs: blood check" "$blood" check
  step "docs: blood test" "$blood" test
}

copy_example() { cp -R "$skill/examples/$1" "$tmp/$1" && cd "$tmp/$1" || exit 1; }

check_app() {
  copy_example "$1"
  if [ -f package.lock ]; then step "$1: blood pkg fetch" "$blood" pkg fetch; fi
  step "$1: blood check" "$blood" check
  step "$1: blood test" "$blood" test
  step "$1: blood lint" "$blood" lint "$2"
  step "$1: blood build" "$blood" build -o "$tmp/$1.bin"
}

check_links_serves() {
  LINKS_TOKEN=s3cret LINKS_DB="$tmp/links.db" PORT=18917 "$tmp/links.bin" &
  local pid=$! made=""
  for _ in $(seq 50); do
    made="$(curl -s -H 'Authorization: Bearer s3cret' localhost:18917/links -d '{"url":"https://blood-lang.org"}')" && break
    sleep 0.1
  done
  kill -TERM "$pid"; wait "$pid" || return 1
  [ "$made" = '{"id":1,"url":"https://blood-lang.org","hits":0}' ]
}

check_wasm() {
  copy_example wasm-lib
  step "wasm-lib: blood test" "$blood" test
  local cc; cc="$(wasm_clang)"
  if [ -z "$cc" ]; then echo "skip  wasm-lib: build needs clang 19 or newer"; return; fi
  step "wasm-lib: blood build" env BLOOD_CC="$cc" "$blood" build bytesum --target wasm32-unknown-unknown --emit cdylib -o bytesum.wasm
  if command -v node >/dev/null; then step "wasm-lib: runs in Node" test "$(node use.mjs bytesum.wasm)" = 528; fi
}

echo "$("$blood" --version)"
[ "$mode" = examples ] || check_docs
if [ "$mode" != docs ]; then
  check_app stint stint
  STINT_FILE="$tmp/stint.jsonl" step "stint: blood run" "$blood" run -- report
  check_app links links
  step "links: serves and drains" check_links_serves
  check_app tui-counter counter
  check_wasm
fi
echo
if [ "$failures" -eq 0 ]; then echo "all good"; else echo "$failures failed"; exit 1; fi
