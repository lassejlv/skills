# Install, check, update

Start with `command -v blood`, `blood --version`, `blood toolchain list` and `clang --version`. Check the project's pin and any `BLOOD_TOOLCHAIN` override before changing anything.

## Install

[Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22) ships these archives. Use the project's release for an existing app.

| Host | Requirements |
|---|---|
| macOS 15+ on Apple silicon | Xcode Command Line Tools |
| Linux x86-64-v3 | glibc 2.27+, Clang 16+, Haswell or Zen or newer |
| Linux arm64 | glibc 2.27+, Clang 16+. Generated programs assume Armv8.2 with dot product unless built with `BLOOD_CPU=generic` |
| Windows 10/11 x86-64-v3 | Experimental. PowerShell 7, Clang 16+, `lld-link`, MSVC C++ Build Tools and the Windows SDK |

For an authorized install on macOS or Linux, download and inspect the tagged installer in a temporary directory. It verifies the archive checksum and installs the compiler and its matching `std-store` together.

```sh
curl -fsSLO https://raw.githubusercontent.com/anomalyco/blood/v0.0.22/tools/install/install.sh
less install.sh
sh install.sh --version 0.0.22
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

With a local archive, pass both `--archive FILE` and `--checksums SHA256SUMS.txt`. On Windows, inspect [install.ps1](https://github.com/anomalyco/blood/blob/v0.0.22/tools/install/install.ps1), run `pwsh -File install.ps1 -Version 0.0.22` and reopen the terminal. See [Windows setup](https://github.com/anomalyco/blood/blob/v0.0.22/docs/windows-bootstrap.md).

Verify in a fresh directory with `blood new hello && cd hello && blood check && blood test && blood build && blood run`.

## Another version

- Put `toolchain: "0.0.22"` in `workspace.blood`, or in `package.blood` for a standalone package. `blood new` leaves it out. The launcher checks parent directories and can download missing versions on macOS and Linux. Set `BLOOD_TOOLCHAIN_AUTO=0` to require an installed version.
- When upgrading, read the release notes for each intervening version. Run `blood toolchain use 0.0.22` at the project root, then `blood pkg update` for packages with dependencies. Review lockfile and permission changes and run the [finish checks](../SKILL.md#4-finish). `blood update --check` checks for compiler updates. `blood update` changes the installation.
- To check this skill, run `scripts/check-skill.sh` from its directory. It uses temporary copies and the example pins. `docs` checks only Markdown snippets and `examples` checks only apps. For a compatibility probe, `BLOOD_TOOLCHAIN=local scripts/check-skill.sh` uses the selected binary while the example lockfiles still pin their dependencies.
- For older Linux projects pinned to 0.0.19, a GNU linker error about mismatched TLS definitions is [issue 59](https://github.com/anomalyco/blood/issues/59). Use `lld` or run with `--release` on that version.

## Where to look things up

| Question | Ask |
|---|---|
| Syntax, traps or one topic | `blood guide`, `blood guide traps`, `blood guide list` |
| Which functions exist | `blood guide std`, `blood map --sig 'std.text.*'`, `blood map --sig 'std.*gzip*'` |
| What one definition does | `blood show --docs std.sys.Fs.write_atomic`, `blood show --callers NAME`, `blood show --expanded NAME` |
| What an added package offers | `blood map --sig 'csv.*'` |
| Exact signatures without a project | Search `std.sig` and `pkg.sig` under `~/.blood/toolchains/v0.0.22/share/skill/` |
| Matching examples and language rules | `examples/` and `references/` in that same directory, or [the upstream skill](https://github.com/anomalyco/blood/tree/v0.0.22/skills/blood) |

Use `blood map` and `blood show` inside the project. For changes to the compiler itself, start with the checkout's `AGENTS.md` and `docs/compiler-workflow.md`.
