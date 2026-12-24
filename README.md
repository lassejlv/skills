# Skills

Personal agent skills packaged as a multi-skill repository.

Repository: https://github.com/lassejlv/skills

## Install

List available skills:

```sh
npx skills add lassejlv/skills --list
```

Install every skill:

```sh
npx skills add lassejlv/skills --skill '*'
```

Install one skill:

```sh
npx skills add lassejlv/skills --skill aws-account-cleanup
npx skills add lassejlv/skills --skill gcp-account-cleanup
npx skills add lassejlv/skills --skill legal-policy-drafter
npx skills add lassejlv/skills --skill plain-design-engineer
npx skills add lassejlv/skills --skill backend-security-audit
npx skills add lassejlv/skills --skill libtermy-implementation
npx skills add lassejlv/skills --skill use-libtermy
npx skills add lassejlv/skills --skill use-aws
npx skills add lassejlv/skills --skill no-vibe-code
npx skills add lassejlv/skills --skill no-yak-shaving
npx skills add lassejlv/skills --skill just-fucking-do-it
npx skills add lassejlv/skills --skill project-orientation-sweep
npx skills add lassejlv/skills --skill project-roadmap
npx skills add lassejlv/skills --skill gitty
npx skills add lassejlv/skills --skill paper-to-gpui
npx skills add lassejlv/skills --skill clean-codebase
npx skills add lassejlv/skills --skill clean-macos
npx skills add lassejlv/skills --skill build-planetscale-landing-pages
npx skills add lassejlv/skills --skill build-gpui-apps
npx skills add lassejlv/skills --skill build-rune-apps
npx skills add lassejlv/skills --skill minimize-api-responses
npx skills add lassejlv/skills --skill tcut-terminal-video
npx skills add lassejlv/skills --skill use-goal
npx skills add lassejlv/skills --skill codex-image-generation
npx skills add lassejlv/skills --skill the-cloudflare-stack
npx skills add lassejlv/skills --skill create-ui-kit-from-website
npx skills add lassejlv/skills --skill use-design-system
npx skills add lassejlv/skills --skill sign-macos-for-github
npx skills add lassejlv/skills --skill mentor-mode
npx skills add lassejlv/skills --skill project-board
npx skills add lassejlv/skills --skill use-svgl
npx skills add lassejlv/skills --skill design-with-intent
npx skills add lassejlv/skills --skill bloodbath
```

You can also install from the full GitHub URL:

```sh
npx skills add https://github.com/lassejlv/skills --skill aws-account-cleanup
npx skills add https://github.com/lassejlv/skills --skill gcp-account-cleanup
npx skills add https://github.com/lassejlv/skills --skill legal-policy-drafter
npx skills add https://github.com/lassejlv/skills --skill plain-design-engineer
npx skills add https://github.com/lassejlv/skills --skill backend-security-audit
npx skills add https://github.com/lassejlv/skills --skill libtermy-implementation
npx skills add https://github.com/lassejlv/skills --skill use-libtermy
npx skills add https://github.com/lassejlv/skills --skill use-aws
npx skills add https://github.com/lassejlv/skills --skill no-vibe-code
npx skills add https://github.com/lassejlv/skills --skill no-yak-shaving
npx skills add https://github.com/lassejlv/skills --skill just-fucking-do-it
npx skills add https://github.com/lassejlv/skills --skill project-orientation-sweep
npx skills add https://github.com/lassejlv/skills --skill project-roadmap
npx skills add https://github.com/lassejlv/skills --skill gitty
npx skills add https://github.com/lassejlv/skills --skill paper-to-gpui
npx skills add https://github.com/lassejlv/skills --skill clean-codebase
npx skills add https://github.com/lassejlv/skills --skill clean-macos
npx skills add https://github.com/lassejlv/skills --skill build-planetscale-landing-pages
npx skills add https://github.com/lassejlv/skills --skill build-gpui-apps
npx skills add https://github.com/lassejlv/skills --skill build-rune-apps
npx skills add https://github.com/lassejlv/skills --skill minimize-api-responses
npx skills add https://github.com/lassejlv/skills --skill tcut-terminal-video
npx skills add https://github.com/lassejlv/skills --skill use-goal
npx skills add https://github.com/lassejlv/skills --skill codex-image-generation
npx skills add https://github.com/lassejlv/skills --skill the-cloudflare-stack
npx skills add https://github.com/lassejlv/skills --skill create-ui-kit-from-website
npx skills add https://github.com/lassejlv/skills --skill use-design-system
npx skills add https://github.com/lassejlv/skills --skill sign-macos-for-github
npx skills add https://github.com/lassejlv/skills --skill mentor-mode
npx skills add https://github.com/lassejlv/skills --skill project-board
npx skills add https://github.com/lassejlv/skills --skill use-svgl
npx skills add https://github.com/lassejlv/skills --skill design-with-intent
npx skills add https://github.com/lassejlv/skills --skill bloodbath
```

For local development from this checkout:

```sh
npx skills add . --list
npx skills add . --skill aws-account-cleanup
npx skills add . --skill gcp-account-cleanup
npx skills add . --skill legal-policy-drafter
npx skills add . --skill plain-design-engineer
npx skills add . --skill backend-security-audit
npx skills add . --skill libtermy-implementation
npx skills add . --skill use-libtermy
npx skills add . --skill use-aws
npx skills add . --skill no-vibe-code
npx skills add . --skill no-yak-shaving
npx skills add . --skill just-fucking-do-it
npx skills add . --skill project-orientation-sweep
npx skills add . --skill project-roadmap
npx skills add . --skill gitty
npx skills add . --skill paper-to-gpui
npx skills add . --skill clean-codebase
npx skills add . --skill clean-macos
npx skills add . --skill build-planetscale-landing-pages
npx skills add . --skill build-gpui-apps
npx skills add . --skill build-rune-apps
npx skills add . --skill minimize-api-responses
npx skills add . --skill tcut-terminal-video
npx skills add . --skill use-goal
npx skills add . --skill codex-image-generation
npx skills add . --skill the-cloudflare-stack
npx skills add . --skill create-ui-kit-from-website
npx skills add . --skill use-design-system
npx skills add . --skill sign-macos-for-github
npx skills add . --skill mentor-mode
npx skills add . --skill project-board
npx skills add . --skill use-svgl
npx skills add . --skill design-with-intent
npx skills add . --skill bloodbath
```

## Layout

Each skill lives in its own directory under `skills/` and must include a
`SKILL.md` file with YAML frontmatter plus `agents/openai.yaml` interface
metadata:

```text
skills/
  aws-account-cleanup/
    SKILL.md
    references/
    agents/
  gcp-account-cleanup/
    SKILL.md
    references/
    agents/
  backend-security-audit/
    SKILL.md
    references/
    agents/
  legal-policy-drafter/
    SKILL.md
    references/
    agents/
  libtermy-implementation/
    SKILL.md
    scripts/
    references/
    agents/
  use-libtermy/
    SKILL.md
    references/          # native (Rust, C ABI, engine, Swift) and web (@termysh) guides
    agents/
  plain-design-engineer/
    SKILL.md
    references/
    agents/
  use-aws/
    SKILL.md
    scripts/
    references/
    agents/
  no-vibe-code/
    SKILL.md
    slop-check.mjs
    samples/
    agents/
  no-yak-shaving/
    SKILL.md
    agents/
  just-fucking-do-it/
    SKILL.md
    agents/
  project-orientation-sweep/
    SKILL.md
    scripts/
    references/
    agents/
  project-roadmap/
    SKILL.md
    agents/
  gitty/
    SKILL.md
    references/
    agents/
  paper-to-gpui/
    SKILL.md
    scripts/
    references/
    agents/
  clean-codebase/
    SKILL.md
    references/
    agents/
  clean-macos/
    SKILL.md
    scripts/             # read-only scan, leftover check and per-app footprint search
    references/
    agents/
  build-planetscale-landing-pages/
    SKILL.md
    references/
    assets/
    agents/
  build-gpui-apps/
    SKILL.md
    scripts/
    references/
      gpui-kit/            # merged skills and full indexed documentation
    assets/
      reference-app/       # direct upstream GPUI compile/test fixture
    tests/                 # realistic forward-test scenarios
    agents/
  build-rune-apps/
    SKILL.md
    scripts/             # project inspector, patch-table check, docs sync, fixture validation
    references/
      upstream/            # Rune's Markdown docs at the audited rev, split by section
    assets/
      reference-app/       # rune-kit task list pinned to the audited rev
    tests/
    agents/
  minimize-api-responses/
    SKILL.md
    references/
    agents/
  tcut-terminal-video/
    SKILL.md
    references/
    agents/
  use-goal/
    SKILL.md
    examples.md
    references/
    scripts/
    agents/
  codex-image-generation/
    SKILL.md
    references/
    agents/
  create-ui-kit-from-website/
    SKILL.md
    examples.md
    agents/
  use-design-system/
    SKILL.md
    references/
    agents/
  the-cloudflare-stack/
    SKILL.md
    references/
    agents/
  sign-macos-for-github/
    SKILL.md
    agents/
  mentor-mode/
    SKILL.md
    scripts/             # session-restore hook, hook installer, reset helper
    tests/
    assets/
    agents/
  project-board/
    SKILL.md
    scripts/             # board init, path lookup, and consistency check
    references/
    assets/
    agents/
  use-svgl/
    SKILL.md
    scripts/             # SVGL search and download helper
    agents/
  design-with-intent/
    SKILL.md
    references/          # worked example taken through every step
    agents/
  bloodbath/
    SKILL.md
    scripts/             # compiles every Blood block and example app
    references/
    examples/            # CLI, HTTP + SQLite, terminal UI and WebAssembly apps
    agents/
```

## Validate

Validate every skill package, metadata file, Markdown fence, and local link:

```sh
python -m pip install pyyaml==6.0.3
python scripts/validate_skills.py
```

Exercise the deterministic inventory, GPUI inspection, frontend lint, spring,
and goal-state recovery fixtures:

```sh
scripts/test_skill_tools.sh
```

The GPUI suite also has an exact-revision compile/test fixture:

```sh
skills/build-gpui-apps/scripts/validate_reference_app.sh
```

So does the Rune suite, which also renders the fixture headless and checks its
element and accessibility tree:

```sh
skills/build-rune-apps/scripts/validate_reference_app.sh
```

The same checks run in GitHub Actions on pull requests and pushes to `main`.

Run Bloodbath's documentation and example checks locally with Blood and Clang.
The WebAssembly build needs Clang 19+ and `wasm-ld`. Node runs the resulting module.

```sh
skills/bloodbath/scripts/check-skill.sh
```

## Skills

- `aws-account-cleanup`: Dry-run AWS account inventory and guarded resource
  deletion with explicit confirmation gates.
- `gcp-account-cleanup`: Dry-run Google Cloud project inventory and guarded
  resource deletion with explicit confirmation gates.
- `backend-security-audit`: Review backend code, auth, data access, secrets,
  integrations, dependencies, and deployment settings for confirmed security
  findings.
- `legal-policy-drafter`: Draft professional Terms of Service and Privacy Policy
  markdown files from a real codebase.
- `libtermy-implementation`: Implement and optimize libtermy hosts across the
  Rust core, C FFI, and native macOS Swift rendering stack.
- `use-libtermy`: Embed Termy's terminal engine in apps through the Rust crate,
  C ABI, engine-only library, Swift SDK, or the `@termysh` web packages, with
  do/don't rules for rendering, input, protocol replies, ownership, shutdown,
  bundlers, xterm.js and node-pty migration, and troubleshooting.
- `plain-design-engineer`: Create, restyle, or review frontend interfaces with a
  plain infrastructure-product visual direction.
- `use-aws`: Operate and investigate AWS accounts through profile-aware CLI
  workflows with read-only discovery first and explicit safety gates.
- `no-vibe-code`: Review frontend source and rendered UI for generic design
  patterns with a zero-dependency Node linter, triage matches against the brief,
  and preserve intentional brand choices.
- `no-yak-shaving`: Keep implementation direct and proportionate, reject
  speculative abstractions, and add only tests that protect meaningful behavior.
- `just-fucking-do-it`: Finish authorized tasks after diagnosis, make routine
  choices without needless approval requests, and report results concisely.
- `project-orientation-sweep`: Map an unfamiliar checkout, classify its scale,
  identify active surfaces, and choose proportionate validation before editing.
- `project-roadmap`: Inspect the current project and write an evidence-backed
  Markdown roadmap with a clear starting point, phased priorities, useful ideas,
  project guidelines, risks, dependencies, and measurable exit criteria.
- `gitty`: Inspect repository changes and generate, copy, commit, or push
  repository-aware commit messages through Codex, Claude Code, or OpenCode.
- `paper-to-gpui`: Inspect selected Paper designs through MCP and translate
  their layout, typography, assets, states, and tokens into faithful native
  Rust/GPUI views with screenshot-driven validation.
- `clean-codebase`: Coordinate eight evidence-first cleanup agents across
  duplication, types, dead code, cycles, error handling, legacy paths, and slop.
- `clean-macos`: Deep-clean a Mac dry run first: scan the disk read-only, report
  findings in tiers, verify each item is unused before deleting, and report what
  was freed. Also finds and wipes every trace of one app or CLI tool, with
  guards for signing keys, credentials, and anything still in use.
- `build-planetscale-landing-pages`: Design and implement technical,
  proof-heavy landing pages with monospace type, ruled grids, editorial copy,
  restrained accents, and responsive production QA.
- `build-gpui-apps`: Build native Rust desktop apps with GPUI Kit recommended
  and an explicit framework choice before adoption. Merges the GPUI Kit
  component and design skills with all 183 English application, Component,
  Base, and Shell documentation pages, including coding/design, packaging,
  auto updates, native integration, accessibility, testing, and production
  delivery. Retains a separate pinned upstream GPUI path and Paper workflows.
- `build-rune-apps`: Build GPU-rendered Rust apps with Rune, recommending
  rune-kit and asking before adopting it. Covers native AppKit and SwiftUI
  hosting on macOS, asks whether to make components reusable, checks patch
  requirements at the pinned revision and tests Rune views headlessly (PNG renders,
  element and accessibility trees, scripted input, `Runtime` tests), and bundles
  Rune's documentation split by section with guides for state, layout, motion,
  input, performance, delivery and Paper designs, plus a compile- and
  render-checked reference app.
- `minimize-api-responses`: Build and review API endpoints so each caller gets
  only the fields it needs and is authorized to access, backed by explicit
  response schemas and negative contract tests.
- `tcut-terminal-video`: Create polished, repeatable terminal demos with tcut,
  from easy scripted recordings to TUI automation, browser compositing,
  deterministic tests, re-rendering, and guarded S3-compatible publishing.
- `use-goal`: Run persistent goals through verified completion with YAML
  metadata for harnesses, revision-checked atomic checkpoints, local memory,
  previous-goal history, and explicit lifecycle commands.
- `codex-image-generation`: Generate or edit raster images through Codex CLI's
  built-in image tool, with complete option boundaries, reference-image
  handling, safe workspace output, and artifact validation.
- `the-cloudflare-stack`: Build full-stack TanStack Start applications on
  Cloudflare Workers with Vite 8, Better Auth, Drizzle, the correct D1 or
  Hyperdrive database lane, R2 storage, Tailwind CSS v4, shadcn/ui, and coss ui.
- `create-ui-kit-from-website`: Inspect websites with available browser tools and
  extract editable components, original SVGs, tokens, states, and motion guides
  into Paper, with an HTML/CSS fallback and evidence-based visual verification.
- `use-design-system`: Turn app briefs, existing products, or references
  into reusable foundations, tokens, components, and usage patterns on a
  dedicated design-system page. Defaults to Paper, then Figma, with targeted
  questions when important context or a workable design destination is missing.
- `sign-macos-for-github`: Configure Developer ID signing, generic Apple
  credentials, runner keychains, and notarized macOS DMG/ZIP downloads, then
  verify a credentialed GitHub build and its distributed artifacts.
- `mentor-mode`: Learning-first development: the agent asks for your approach,
  explains concepts, and writes only the code you approve through Build, Design,
  and Implementation checkpoints. Keeps local notes in `.mentor-mode/`, restores
  them through an optional per-agent SessionStart hook, and supports a guarded reset.
- `project-board`: Keep a private, local `.board/BOARD.md` for the agent with
  current state, next step, open and waiting work, findings, and standing rules,
  so long projects survive new sessions and compacts. Never committed or shared.
- `use-svgl`: Find official brand and technology SVG logos on svgl.app through
  its free API, pick icon or wordmark and light/dark variants, and add them to
  the project as local, themed, accessible assets with a stdlib helper script.
- `design-with-intent`: Design screens and flows from purpose instead of copied
  patterns: an intent brief per surface, a named job for every element, and
  checks for misplaced complexity, explaining onboarding, sidebar-only
  navigation, and design with no position.
- `bloodbath`: Build, test, debug, review and ship apps in the Blood language,
  checked against Blood 0.0.22. Four complete apps to copy (CLI, HTTP API on
  SQLite, terminal UI, WebAssembly), guides from installation to a static binary,
  what Blood can't do yet, and a script that compiles every example to show what
  a newer version has changed.
