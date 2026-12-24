---
name: bloodbath
description: Build, test, debug, review and ship apps in the Blood language. Use for .blood files, package.blood, workspace.blood, Blood compiler diagnostics, or a CLI, HTTP service, terminal UI or WebAssembly module written in Blood.
---

# Bloodbath

The examples and runnable snippets target **Blood 0.0.22**. Blood changes quickly. Trust the project's pinned compiler and its `blood guide` over remembered syntax.

## 1. Toolchain

Run `blood --version` and inspect `workspace.blood` or the standalone `package.blood` for `toolchain:`. The launcher can report a different version from the one a project uses. See [setup.md](references/setup.md) for installation, upgrades and [checking the examples](scripts/check-skill.sh).

Work from the package or workspace. By default, Blood syncs edits into its store when you run a check or test. If the project uses `--db`, `BLOOD_DB` or `--frozen`, check [how the store is selected](references/packages.md#the-store) before diagnosing stale results.

## 2. Shape

For a new app, start with the closest example or use `blood new NAME` (`--lib` for a library, `--workspace` for several packages). For existing code, follow its layout and use the examples as references.

| Building | Copy | Read |
|---|---|---|
| a command-line tool, or anything else | [examples/stint](examples/stint) | [cli.md](references/cli.md) |
| an HTTP API or web backend, SQL | [examples/links](examples/links) | [http.md](references/http.md) |
| a full-screen terminal app | [examples/tui-counter](examples/tui-counter) | [targets.md](references/targets.md#terminal-ui) |
| a WebAssembly module or C library | [examples/wasm-lib](examples/wasm-lib) | [targets.md](references/targets.md#webassembly) |
| a desktop window | none | [targets.md](references/targets.md#desktop) |

Blood is pre-alpha. Cryptography and TLS are unaudited, and any release may break the code. If the user is heading for production, or wants something listed under [not possible yet](references/targets.md#not-possible-yet-or-not-wise), tell them now.

If you copy an example, replace the example's name in `package.blood` (`name`, `entry`), in every `namespace` line, in file names and in `.gitignore`. In a workspace, keep the toolchain pin on the workspace. Fetch locked dependencies with `blood pkg fetch`. Check the renamed copy with `blood check` and `blood test`.

## 3. Build it

Work in slices that each end in a passing test: the types, then the pure functions, then the service calls, then `main`.

1. Write the types so wrong states cannot be written down, and the errors as an enum with `@derive(Eq, Show)`.
2. Put the logic in functions that take values and return values. Reach files, clock, network and database through `needs`, never from inside the logic.
3. Write the test in `NAME_tests.blood` with in-memory layers: [testing.md](references/testing.md).
4. Run `blood test`. On a refusal fix the first one, following its `hint:`. When a hint does not settle it: [debugging.md](references/debugging.md).
5. Keep `main` to four things: read the settings, provide the live layers, call `run`, turn the result into an exit status.

Check `blood guide std` and `blood guide packages` before building a parser or client. Use `blood map --sig 'std.text.*'` for signatures and `blood show --expanded NAME` to inspect a derive.

### Rules that catch everyone

- `fn f(a: T, mut b: U, move c: V) -> R needs { Service } fails { Error }`, in that order. The call repeats it: `f(a, mut b, move c)`.
- `let` is already mutable. A lone number needs a type: `let n: u64 = 0`.
- No imports: full paths (`std.json.decode`), and a bare name only for the prelude (`Vec`, `Map`, `Option`, `Result`).
- `.Some(x)` and `.None` as values. In a `catch`, the type's name too: `MyError.Gone => ..`.
- `let x = v[i]` is a **copy**. Change an element through its place: `v[i].done = true`.
- `f()?` passes a failure on, `f() ?? d` replaces it, `f() catch { .. }` handles it. Bounds errors, unsigned underflow and integer division by zero trap.
- A closure is written where it is passed, `xs.filter { x => x.ok }`, and gets parentheses in an `if`, `while`, `match` or `for` header.
- Use `"$name"` for a variable and `"${user.name}"` for a field. `"$user.name"` appends the literal text `.name`.

[language.md](references/language.md) has the rest, with examples that compile.

## 4. Finish

```sh
blood test && blood check && blood lint NAMESPACE && blood build
```

Use the package namespace for `NAMESPACE`. Build the intended target (see [targets.md](references/targets.md) for libraries). Tests can miss an untested `main`, and type checking can miss link errors. Read lint advice even on exit 0.

Then **use the thing**. Run the binary the way a person would, including one wrong input and one missing file, and check the exit status. For a server, send requests with `curl`, stop it with SIGTERM, start it again and see that the data is still there.

Done when all of that has happened and you can say what you saw. To ship it as a static binary, a container or from CI: [packages.md](references/packages.md#build-and-ship).

## Reviewing Blood code

Use the checks above where applicable. Review for these problems too.

- a `let x = v[i]` that is changed afterwards
- a secret compared with `==` instead of `std.crypto.ct_eq`
- `.to_u64()` on something that can be negative, and `u64` subtraction without a comparison before it
- `_ =>` in a `match` over your own enum, and a `catch` that throws the reason away
- `Map` keys that come from users or the network (`std.SecureMap`)
- clones in loops: [performance.md](references/performance.md)
- SQL built with `"..."` instead of `sql"..."`, HTML built with `.raw`
- new `caps`, `grants` or `allow_ffi` in `package.blood`, and no `toolchain:` pin
- effects in helpers that could take a value instead, and tests that only cover success

## References

| Read | When |
|---|---|
| [setup.md](references/setup.md) | installing, another version, where to look things up |
| [language.md](references/language.md) | ownership, failures, services, types, text, collections |
| [testing.md](references/testing.md) | fakes, properties, what each command proves |
| [debugging.md](references/debugging.md) | a refusal or trap the hint did not settle |
| [error-codes.md](references/error-codes.md) | one checker code, looked up |
| [cli.md](references/cli.md) | arguments, stdin, exit status, running other programs |
| [http.md](references/http.md) | routes, middleware, HTTP clients, SQL, exposure |
| [concurrency.md](references/concurrency.md) | tasks, queues, deadlines, threads |
| [performance.md](references/performance.md) | profiling, benchmarks, hidden clones |
| [packages.md](references/packages.md) | dependencies and permissions, layout, release builds, containers, CI |
| [targets.md](references/targets.md) | what Blood can and cannot build today |
| [std.md](references/std.md) | common `std` signatures, without a compiler at hand |

Text copied from Blood is credited in [THIRD-PARTY.md](THIRD-PARTY.md).
