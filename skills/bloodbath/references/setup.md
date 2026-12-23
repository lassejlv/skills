# Install, check, update

## Is it there already?

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood --version        # this skill was checked against 0.0.19
command -v ld.lld      # Linux: see "The linker" below
clang --version        # 16 or newer; 19 or newer for WebAssembly
```

## Install

Installing puts a compiler on somebody's machine. Do it when the user asked for Blood to be set up; otherwise ask first.

| Platform | Also needs |
|---|---|
| Linux x86-64, glibc 2.27+ | Clang 16+, `lld`, a CPU with AVX2 (Haswell, Zen or newer) |
| Linux arm64, glibc 2.27+ | Clang 16+, `lld`, Graviton2, Raspberry Pi 5 or newer |
| macOS 15+ on Apple silicon | Xcode Command Line Tools |
| Windows 10/11 x86-64 | experimental, no archive in 0.0.19: follow `docs/windows-bootstrap.md` upstream |
| anything else, Intel Macs and Alpine hosts included | no compiler. Say so and stop |

Take the installer from the release tag, read it, and pin the version. It checks the archive's SHA-256 before unpacking.

```sh
curl -fsSLO https://raw.githubusercontent.com/anomalyco/blood/v0.0.19/tools/install/install.sh
less install.sh
sh install.sh --version 0.0.19
export PATH="$HOME/.blood/bin:$PATH"
```

To check the archive by hand, download it and `SHA256SUMS.txt` from the [release](https://github.com/anomalyco/blood/releases/tag/v0.0.19), run `sha256sum -c --ignore-missing SHA256SUMS.txt`, then `sh install.sh --version 0.0.19 --archive FILE --checksums SHA256SUMS.txt`.

Done means this whole line succeeds:

```sh
blood new hello && cd hello && blood check && blood test && blood build && blood run
```

## The linker

On Linux 0.0.19 with GNU `ld`, `blood build` works while `blood test` and `blood run` fail:

```text
/usr/bin/ld: __blood_heap_allocs: TLS definition in ... mismatches non-TLS reference in ... libblood_std-....a
```

Your code is fine ([#59](https://github.com/anomalyco/blood/issues/59), fix planned for 0.0.20). Install `lld` (`sudo apt-get update && sudo apt-get install -y lld`) and both work unchanged. Without root, put `BLOOD_DEV_BACKEND=x64` in front of the command on x86-64, or use `--release`.

## Another version

There is no compatibility before 1.0: names, syntax and flags move between releases.

- **The project pins one** (`toolchain: "X.Y.Z"` in `package.blood` or `workspace.blood`): use that. `blood` downloads it when it is missing.
- **The installed version is not 0.0.19:** trust the compiler over this skill. Run `scripts/check-skill.sh`; what it refuses is what has moved. Then read `share/migrations/UPGRADE.md` beside the compiler (`~/.blood/toolchains/vX.Y.Z/share/`), and `share/skill/`, the upstream skill for exactly that version.
- **Moving a project up:** commit first, change the `toolchain:` pin, run `blood pkg update`, then the finish gate, and fix from the first refusal down. `blood update --check` only looks; `blood update` installs.

Pin the version in every project. `blood new` does not do it for you.

## Where to look things up

| Question | Ask |
|---|---|
| Syntax on one screen, or one topic | `blood guide`, `blood guide list`, `blood guide effects` |
| Which `std` functions exist | `blood guide std`, `blood map --sig 'std.text.*'`, `blood map --sig 'std.*gzip*'` |
| What one definition does | `blood show --docs std.sys.Fs.write_atomic`; plain `blood show NAME` prints fields and source |
| What an added package offers | `blood map --sig 'csv.*'` |
| **Any `std` name, fastest** | `rg 'rfc3339' ~/.blood/toolchains/v0.0.19/share/skill/std.sig` |
| **Anything in `http`, `sql`, `tui` and the other packages** | the same with `pkg.sig`: `rg 'http.*HtmlBuf' .../share/skill/pkg.sig` |
| Whole programs | `apps/`, `bench/everyday/` and `pkg/*/examples` in the [repository](https://github.com/anomalyco/blood/tree/v0.0.19), at the tag you run |

`blood map` and `blood show` need a project around them.
