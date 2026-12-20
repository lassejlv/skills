# Project setup, revs and the development loop

Rune is pre-release. This workflow uses a git pin on `dev`. See
[sources.md](sources.md) for the revisions used here.

## Pick the rev

- New app: the newest `dev` commit.
  `git ls-remote https://github.com/anomalyco/rune refs/heads/dev` prints it.
  Record the SHA and its date in the app's README or manifest comment.
- Existing app: keep its rev. `Cargo.lock` is the truth
  (`source = "git+https://github.com/anomalyco/rune?rev=…#<sha>"`).
- Never `branch = "dev"` or a bare git dependency: the lock moves when someone
  runs `cargo update`, and the patch table below drifts out of step.

## Scaffold a new app

After settling the stack, use the [Rune CLI](https://github.com/anomalyco/rune/blob/f61a4bb4bc17b3c75a8f19c66800d7623c876fc6/crates/rune-cli/README.md)
when available. Set `skill` to this skill's absolute path and `rev` to the SHA.

```sh
cargo install --git https://github.com/anomalyco/rune --rev "$rev" rune-cli
rune new my-app --rev "$rev"
cd my-app
python3 "$skill/scripts/check_rune_patches.py" Cargo.toml --fetch
cargo check
```

Use `rune dev` for the development loop. Add `rune-kit` only if chosen.
For older revisions without the CLI use the manifest below.

## The manifest

```toml
[dependencies]
rune = { git = "https://github.com/anomalyco/rune", rev = "<rev>" }
rune-kit = { git = "https://github.com/anomalyco/rune", rev = "<rev>" }   # when chosen
```

Run `python3 "$skill/scripts/check_rune_patches.py" --print-table "$rev" --fetch`.
A dependency's `[patch]` doesn't propagate to the consuming workspace:

- At `f61a4bb4bc17` there are **no Rune patches**. Omit the table for a new
  project. When upgrading, remove only obsolete Rune entries.
- At `65f8eb43f710` repeat the printed `winit`, `parley_engine`, `wgpu-hal`
  and `accesskit_windows` patches in the workspace root. A missing table
  breaks resolution (`parley_engine` lacks `line-dictionaries`); missing
  `winit` breaks the macOS build (`set_ime_text`).
- For any other pin, use the output for that SHA. Keep app-owned patches.
  Run the checker on the member manifest declaring Rune. Without a cached
  checkout, supply `--fetch` or `--rune-root /path/to/pinned/rune`.
  Exit 2 means incomplete, not a match. “No Rune git dependency” means
  this check didn't cover the app.

## Dependencies and profiles

- Every Rune crate is addressed by package name from the same git URL and rev:
  `rune-kit`, `rune-motion`, `rune-fx`, `rune-light`, `rune-mac`,
  `rune-notify`, `rune-perf`, `rune-knobs`, `rune-i18n`, `rune-luau`. Mixing
  revs gives two copies of `rune` and type errors between them.
- `themes/opencode` (`rune-theme-opencode`) is OpenCode's brand as data. Use it
  for an OpenCode surface, not as a neutral default; use `Kit::neutral` or
  `Kit::from_palette` instead.
- Copy Rune's profiles (`debug = "line-tables-only"`, dependency debug off,
  release `codegen-units = 16`, `incremental = true`); full debug info makes
  test builds enormous.
- Match the toolchain to Rune's `rust-toolchain.toml` at the rev (1.99.1 at the
  audited rev) or newer. Rune uses edition 2024.

## Features worth knowing

The features and legacy development commands below describe the bundled
pin. Check `crates/rune/Cargo.toml` before copying them to another revision.
At `65f8eb43f710`, defaults are `accessibility`, `dbus`, `embedded-fonts`, `metal-backend`,
`ogg-audio`, `svg`.

| Feature | Use |
| --- | --- |
| `tooling` | `--snap`, `--tree`, `--script`, `--video` in release builds (debug always has them) |
| `keys-overlay` | `--keys` and `--pointer` keycaps over headless frames in release builds |
| `hot` | live Rust editing through `rune-hot`/`rune-dev` |
| `native-file-dialog` | native Open/Save/folder dialogs (rfd, XDG portal on Linux) |
| `embedded-fonts` | bundled Inter; turn off only when `AppSpec::fonts` supplies every face |
| `avif` | AVIF decoding (NASM needed on x86) |
| `segmenter-dictionaries` | Windows: link ICU word dictionaries instead of `icu.dll` |
| `macos-background-cursor` | private API; App Store review may reject it |
| `frame-profile`, `alloc-sites` | measurement builds only |

rune-kit adds `markdown` and `mermaid`. Read the exact list in
`crates/rune/Cargo.toml` at the rev; feature names move.

## Build prerequisites

- **Linux**: `libxkbcommon-dev libwayland-dev` (Debian/Ubuntu) at build time,
  `libxkbcommon-x11-0` to open windows, and a Vulkan driver (`mesa-vulkan-drivers`
  for software) to draw. Headless `--snap` needs neither display nor XKB.
- **Windows**: MSVC needs only the C++ build tools. The GNU toolchain also needs
  MinGW-w64 binutils (`dlltool`) on `PATH`.
- **Web**: `wasm32-unknown-unknown`, the `wasm-bindgen-cli` version in Rune's
  lockfile, and Rune's `scripts/web-build.sh`; see [web](upstream/web.md).
- **Video output** (`--video`): `ffmpeg` on `PATH`.

## Rune's own scripts

`scripts/mac-app`, `scripts/app-audit`, `scripts/rune-hot`, `scripts/rune-dev`,
`scripts/motion-audit` and `scripts/web-build.sh` live in the Rune repository.
Run them from Cargo's checkout of the pinned rev
(`~/.cargo/git/checkouts/rune-*/<first 7 of the rev>/scripts/`) or a clone at that
rev, so they match the library the app links.

## Upgrade a rev

1. Read `CHANGELOG.md` (`## dev`) and `changelog/unreleased/` between the old
   and new rev; each entry names what can move an app's output or break its build.
2. Preview `rune pins sync --rev "$rev" --dry-run` where supported. Move
   dependencies together, add required Rune patches and remove obsolete ones.
   Check each consuming manifest with `check_rune_patches.py <manifest> --fetch`.
3. Match the toolchain if Rune's moved.
4. Build. Rune avoids new public fields on types apps build as literals
   (`AppSpec`, `Env`, `RunOptions`, `ScrollSpec`, `TextStyle`, `OverlaySpec`,
   `Span`, …) and adds builder methods instead; end `AppSpec` literals with
   `..AppSpec::new(..)` so one that slips through doesn't break the app.
5. Re-render every scene light and dark and compare with the previous renders
   before accepting the bump. Text, motion and colour can change without a
   compile error.

## Development loop

- `cargo run` opens the window. Pass Rune's flags after `--`:
  `cargo run -- --snap out.png --scene many`.
- Headless renders are the fast loop: edit, build, snap, read the PNG. See
  [headless validation](headless-validation.md).
- **Live Rust editing**: add `hot = ["rune/hot"]`, install Dioxus CLI **0.7.10** as
  `dx` in Cargo's bin directory (the Homebrew `dx` is unrelated), then from the
  Rune checkout:
  `scripts/rune-hot --manifest ../my-app/Cargo.toml --patch 'src/ui/**/*.rs' -- APP ARGS`.
  Function bodies in the patched files reload in the open window; other edits
  rebuild and relaunch. State lives in `AppSpec::init`'s value; tip-crate
  statics and thread locals may reset; `setup` runs once. See
  [restart boundaries](upstream/rune/compatible-edits-and-restart-boundaries.md).
  `scripts/rune-dev` without `--local` assumes the maintainers' build workers.
- **Mac bundle while developing**: `scripts/mac-app` installs and relaunches a
  built binary as `~/Applications/NAME.app` without the window blinking; see
  [platform delivery](platform-delivery.md).
