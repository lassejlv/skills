#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/skill-tools.XXXXXX")"
trap 'rm -r "$tmp_dir"' EXIT

require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "error: required command not found: $1" >&2
    exit 2
  fi
}

expect_output() {
  local file="$1"
  local pattern="$2"
  if ! grep -Fq -- "$pattern" "$file"; then
    echo "error: expected '$pattern' in $file" >&2
    sed -n '1,120p' "$file" >&2
    exit 1
  fi
}

require_command bash
require_command git
require_command node
require_command rustc
require_command python3

python3 "$repo_root/skills/use-goal/scripts/test_goal_state.py"
python3 -B -m unittest discover -s "$repo_root/skills/mentor-mode/tests"

while IFS= read -r -d '' script; do
  bash -n "$script"
done < <(find "$repo_root/skills" "$repo_root/scripts" -type f -name '*.sh' -print0)

inventory_output="$tmp_dir/project-inventory.txt"
"$repo_root/skills/project-orientation-sweep/scripts/project_inventory.sh" \
  "$repo_root" > "$inventory_output"
expect_output "$inventory_output" "# Project Inventory"
expect_output "$inventory_output" "git_root: $repo_root"
expect_output "$inventory_output" "scale_hint:"

reference_app="$repo_root/skills/build-gpui-apps/assets/reference-app"
gpui_output="$tmp_dir/build-gpui-inspector.txt"
"$repo_root/skills/build-gpui-apps/scripts/inspect_gpui_project.sh" \
  "$reference_app" > "$gpui_output"
expect_output "$gpui_output" "## GPUI declarations"
expect_output "$gpui_output" "#\[gpui::test\]"

kit_fixture="$tmp_dir/kit-project"
mkdir -p "$kit_fixture/src"
cat > "$kit_fixture/Cargo.toml" <<'TOML'
[package]
name = "kit-inspector-fixture"
version = "0.1.0"
[dependencies]
desktop-ui = { package = "gpui-kit", version = "0.7.0" }
gpui-shell = "0.7.0"
TOML
cat > "$kit_fixture/Cargo.lock" <<'TOML'
version = 4
[[package]]
name = "gpui-kit"
version = "0.7.0"
source = "registry+https://github.com/rust-lang/crates.io-index"

[[package]]
name = "gpui-pre"
version = "0.3.7"
source = "registry+https://github.com/rust-lang/crates.io-index"
TOML
cat > "$kit_fixture/src/main.rs" <<'RS'
use gpui_kit::*;
#[gpui_kit::test]
fn retained_state() {}
RS
kit_output="$tmp_dir/kit-inspector.txt"
"$repo_root/skills/build-gpui-apps/scripts/inspect_gpui_project.sh" \
  "$kit_fixture" > "$kit_output"
expect_output "$kit_output" 'desktop-ui = { package = "gpui-kit"'
expect_output "$kit_output" 'name = "gpui-kit"'
expect_output "$kit_output" 'name = "gpui-pre"'
expect_output "$kit_output" 'use gpui_kit::*;'
expect_output "$kit_output" '#\[gpui_kit::test\]'

python3 "$repo_root/skills/build-gpui-apps/scripts/sync_gpui_kit_docs.py" --check

rune_skill="$repo_root/skills/build-rune-apps"
rune_app="$rune_skill/assets/reference-app"
python3 "$rune_skill/scripts/sync_rune_docs.py" --check
rune_output="$tmp_dir/rune-inspector.txt"
"$rune_skill/scripts/inspect_rune_project.sh" "$rune_app" > "$rune_output"
expect_output "$rune_output" "## Rune dependencies"
expect_output "$rune_output" "rev = \"65f8eb43f710e078f92cb82039212de50cb03113\""
expect_output "$rune_output" "Kit constructors: 1"
expect_output "$rune_output" "scripts/add-task.json"

rune_rev="65f8eb43f710e078f92cb82039212de50cb03113"
rune_root="$tmp_dir/rune-root"
mkdir -p "$rune_root/crates/rune"
cat > "$rune_root/Cargo.toml" <<'TOML'
[workspace]
members = ["crates/rune"]
[patch.crates-io]
wgpu-hal = { path = "vendor/wgpu-hal" }
winit = { path = "vendor/winit" }
parley_engine = { path = "vendor/parley_engine" }
accesskit_windows = { path = "vendor/accesskit_windows" }
TOML
python3 "$rune_skill/scripts/check_rune_patches.py" "$rune_app" --rune-root "$rune_root" > "$tmp_dir/rune-patch-ok.txt"
expect_output "$tmp_dir/rune-patch-ok.txt" "ok: one rev"

rune_broken="$tmp_dir/rune-broken"
mkdir -p "$rune_broken"
cat > "$rune_broken/Cargo.toml" <<TOML
[package]
name = "broken"
version = "0.1.0"
[dependencies]
rune = { git = "https://github.com/anomalyco/rune", rev = "$rune_rev" }
rune-kit = { git = "https://github.com/anomalyco/rune", branch = "dev" }
[patch.crates-io]
winit = { git = "https://github.com/anomalyco/rune", rev = "0000000" }
TOML
set +e
python3 "$rune_skill/scripts/check_rune_patches.py" "$rune_broken" --rune-root "$rune_root" > "$tmp_dir/rune-patch-broken.txt"
rune_status="$?"
set -e
if [[ "$rune_status" -ne 1 ]]; then
  echo "error: broken Rune manifest returned $rune_status instead of 1" >&2
  sed -n '1,60p' "$tmp_dir/rune-patch-broken.txt" >&2
  exit 1
fi
expect_output "$tmp_dir/rune-patch-broken.txt" "pin a rev, not branch/tag"
expect_output "$tmp_dir/rune-patch-broken.txt" "is missing parley_engine"
expect_output "$tmp_dir/rune-patch-broken.txt" "winit: rev 0000000 differs"
python3 "$rune_skill/scripts/check_rune_patches.py" --print-table "$rune_rev" --rune-root "$rune_root" > "$tmp_dir/rune-table.txt"
expect_output "$tmp_dir/rune-table.txt" "accesskit_windows = { git = \"https://github.com/anomalyco/rune\", rev = \"$rune_rev\" }"

rune_checker="$rune_skill/scripts/check_rune_patches.py"
if CARGO_HOME="$tmp_dir/empty-cargo" python3 "$rune_checker" "$rune_app" > "$tmp_dir/rune-offline.txt"; then
  echo "error: Rune check passed without the upstream manifest" >&2
  exit 1
else
  test "$?" -eq 2
fi
expect_output "$tmp_dir/rune-offline.txt" "patch requirements unverified"

rune_modern="$tmp_dir/rune-modern"
mkdir -p "$rune_modern"
printf '[workspace]\n' > "$rune_root/Cargo.toml"
cat > "$rune_modern/Cargo.toml" <<TOML
[dependencies]
rune = { git = "https://github.com/anomalyco/rune", rev = "$rune_rev" }
[patch.crates-io]
local-crate = { path = "../local-crate" }
TOML
python3 "$rune_checker" "$rune_modern" --rune-root "$rune_root" > "$tmp_dir/rune-modern.txt"
expect_output "$tmp_dir/rune-modern.txt" "ok: one rev"
python3 "$rune_checker" --print-table "$rune_rev" --rune-root "$rune_root" > "$tmp_dir/rune-empty-table.txt"
expect_output "$tmp_dir/rune-empty-table.txt" "No Rune patches required"
if python3 "$rune_checker" "$rune_app" --rune-root "$rune_root" > "$tmp_dir/rune-obsolete.txt"; then
  echo "error: obsolete Rune patches passed" >&2
  exit 1
else
  test "$?" -eq 1
fi
expect_output "$tmp_dir/rune-obsolete.txt" "winit isn't in Rune's table"

paper_output="$tmp_dir/paper-gpui-inspector.txt"
"$repo_root/skills/paper-to-gpui/scripts/inspect_gpui_project.sh" \
  "$reference_app" > "$paper_output"
expect_output "$paper_output" "GPUI project inspection"
expect_output "$paper_output" "GPUI dependency declarations"

clean_output="$tmp_dir/no-vibe-clean.txt"
node "$repo_root/skills/no-vibe-code/slop-check.mjs" \
  "$repo_root/skills/no-vibe-code/samples/clean.html" --quiet > "$clean_output"
expect_output "$clean_output" "0 high · 0 medium · 0 low"
expect_output "$clean_output" "PASS"

slop_output="$tmp_dir/no-vibe-slop.txt"
set +e
node "$repo_root/skills/no-vibe-code/slop-check.mjs" \
  "$repo_root/skills/no-vibe-code/samples/slop.html" --quiet > "$slop_output" 2>&1
slop_status="$?"
set -e
if [[ "$slop_status" -ne 1 ]]; then
  echo "error: slop fixture returned $slop_status instead of 1" >&2
  sed -n '1,120p' "$slop_output" >&2
  exit 1
fi
expect_output "$slop_output" "16 high · 4 medium · 8 low"
expect_output "$slop_output" "FAIL"

spring_tests="$tmp_dir/gpui-spring-tests"
rustc --edition=2021 --test \
  "$repo_root/skills/build-gpui-apps/assets/spring.rs" \
  -o "$spring_tests"
"$spring_tests"

echo "Skill tool tests passed."
