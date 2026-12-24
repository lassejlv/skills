# Projects, packages, builds and releases

`blood guide packages` has the manifest reference and the list of Blood's own packages. Look there before writing a parser, a client or a data structure.

## Layout

```text
app/
  package.blood        name, version, toolchain, entry, deps, grants
  package.lock         exact contents of every dependency: commit it
  main.blood           main and run: argv, environment, exit status
  journal.blood        one file per concept, all in `namespace app`
  app_tests.blood      tests
  .blood/              project store and dependency mounts, ignored by git
```

A folder with its own `package.blood` is another package. Folders without one are only folders: every file states its `namespace`, and files that share it see each other. Several packages go under a `workspace.blood` with `Workspace { members: ["app", "pkg/*"] }`.

```text
Package {
    name: "stint"
    version: "0.1.0"
    toolchain: "0.0.22"
    entry: "stint.main"
}
```

## The store

Blood uses `.blood/store` when present, otherwise `.blood/store-main`. An explicit `--db DIR` or `BLOOD_DB` selects a different store. Keep that selection consistent across commands. On the default branch, ordinary checks sync disk edits automatically. `--frozen` rejects a checkout that differs from the accepted head.

When a dependency mount differs from its locked tree, check the selected store, toolchain and lockfile, then run `blood pkg fetch`. Preserve the existing store and reproduce in a fresh checkout if the problem persists.

## Permissions

A package from outside gets no files, network or clock until you say so. `blood pkg add NAME` either adds it or changes nothing, exits 3 and prints the lines it needs:

```text
$ blood pkg add http
pkg: authority approval required (no files modified)
  direct dependency 'http' requires caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler]
    manifest: Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
  transitive dependency 'tls' (via http -> tls) requires caps: [.Fs]
    grants:   Grant { via: ["http", "tls"], caps: [.Fs] }
  ...
```

1. Read what it asks for. A CSV parser that wants `.Net` is a question for the user, and so is any `allow_ffi: true`: native code runs with all your program's rights.
2. Paste the `manifest:` lines into `deps: [..]` and the `grants:` lines into `grants: [..]`.
3. Run `blood pkg lock`.

A package cannot be both. When you add one that you had granted, delete its grant, or `lock` answers "a direct dependency's authority stays on its Dep edge, not a grant". Adding `sql` next to `sql.sqlite` does this.

`regex`, `toml`, `csv` and `verify` add without questions. Other sources: `blood pkg add github:owner/repo@v1.0.0`, or `../local-lib` inside a workspace. There is no registry; publishing is pushing a git tag.

`.Blood` resolves against the compiler's release tag. The [development skill](https://github.com/anomalyco/blood/tree/dev/skills/blood) lists `pkg/html` and `pkg/mcp`, which are absent from v0.0.22. Check `blood guide packages` and the matching tag before recommending a dependency. For a compiler built from source, follow the guide's `.Git` instructions to match the exact commit.

## Build and ship

`blood build` is an optimized build with overflow checks on. `blood run` and `blood test` are unoptimized unless given `--release`.

| Want | Command |
|---|---|
| a binary for machines like this one | `blood build -o app` |
| one that runs on any Linux of this architecture | `blood build --target x86_64-unknown-linux-musl -o app` with `musl-dev` installed |
| older x86-64 CPUs, without AVX2 | `BLOOD_CPU=generic blood build -o app` |
| smaller | `--opt s --lto full` |

An ordinary Linux binary needs a glibc as new as the one it was linked with: built on Ubuntu 24.04 it starts on Debian 13 and stops on Debian 12 with `GLIBC_2.38 not found`. For a static musl build of `links`, try this image and test it on the target host.

```text
FROM alpine:3.20
COPY app /app
ENV HOST=0.0.0.0 PORT=8080 LINKS_DB=/data/links.db
# LINKS_TOKEN comes from docker run -e, never from the image
VOLUME /data
EXPOSE 8080
ENTRYPOINT ["/app"]
```

Cross-compiling to another architecture needs that platform's C libraries, so build on a machine of the kind you ship to.

A GitHub Actions job (upstream's action reads the `toolchain:` pin; this workflow has not been run here):

```text
steps:
  - uses: actions/checkout@v4
  - uses: anomalyco/blood/.github/actions/setup-blood@v0.0.22
  - run: blood check && blood test && blood lint && blood build -o app
```

Before a release: the finish gate from [SKILL.md](../SKILL.md#4-finish), then start the built binary on a clean machine or in a container and use it once.
