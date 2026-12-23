---
name: bloodbath
description: Build, test, debug, review and ship apps in Blood (blood-lang.org), from an empty folder to a running binary. Use when a task touches `.blood` files or a `package.blood`, when someone wants a CLI, HTTP service, terminal UI or WebAssembly module written in Blood, or when a Blood compiler error needs decoding.
---

# Bloodbath

Blood is a young native language: ownership without lifetimes, effects in the signature, no garbage collector. You have not seen much of it, and what you remember may be another version. So the **compiler is the authority**: copy a shape that compiles, change it a little at a time, and look names up instead of guessing.

Checked against **Blood 0.0.19** (22 December 2026). Every `blood` block here and every app in `examples/` goes through that compiler with `scripts/check-skill.sh`.

## 1. Toolchain

```sh
export PATH="$HOME/.blood/bin:$PATH"; blood --version; command -v ld.lld
```

- **`blood` is missing, or this is Linux without `lld`:** read [setup.md](references/setup.md). Without `lld`, 0.0.19 fails to link tests with a "TLS definition mismatches" error that has nothing to do with your code.
- **The version is not 0.0.19:** the installed compiler wins over this skill. Run `scripts/check-skill.sh` to see what has moved, and read [setup.md](references/setup.md#another-version).

Done when `blood new hello && cd hello && blood check && blood test && blood build && blood run` succeeds.

## 2. Shape

Find the app in the table, copy its example out of this skill, and read the matching reference before writing.

| Building | Copy | Read |
|---|---|---|
| a command-line tool, or anything else | [examples/stint](examples/stint) | [cli.md](references/cli.md) |
| an HTTP API or web backend, SQL | [examples/links](examples/links) | [http.md](references/http.md) |
| a full-screen terminal app | [examples/tui-counter](examples/tui-counter) | [targets.md](references/targets.md#terminal-ui) |
| a WebAssembly module or C library | [examples/wasm-lib](examples/wasm-lib) | [targets.md](references/targets.md#webassembly) |
| a desktop window | none | [targets.md](references/targets.md#desktop) |

Pre-alpha means pre-alpha: the cryptography and TLS are unaudited, and any release may break the code. If the user is heading for production, or wants something listed under [not possible yet](references/targets.md#not-possible-yet-or-not-wise), tell them now.

After copying, replace the example's name in `package.blood` (`name`, `entry`), in every `namespace` line, in file names and in `.gitignore`. Where there is a `package.lock`, run `blood pkg fetch`. `name`, `namespace` and the part of `entry` before `.main` are the same word. Done when the renamed copy passes `blood check` and `blood test`, before any feature of yours is in it.

## 3. Build it

Work in slices that each end in a passing test: the types, then the pure functions, then the service calls, then `main`.

1. Write the types so wrong states cannot be written down, and the errors as an enum with `@derive(Eq, Show)`.
2. Put the logic in functions that take values and return values. Reach files, clock, network and database through `needs`, never from inside the logic.
3. Write the test in `NAME_tests.blood` with in-memory layers: [testing.md](references/testing.md).
4. Run `blood test`. On a refusal fix the first one, following its `hint:`. When a hint does not settle it: [debugging.md](references/debugging.md).
5. Keep `main` to four things: read the settings, provide the live layers, call `run`, turn the result into an exit status.

Before writing a parser, client or data structure, look for it: `blood guide std`, then `blood guide packages`.

### Rules that catch everyone

- `fn f(a: T, mut b: U, move c: V) -> R needs { Service } fails { Error }`, in that order. The call repeats it: `f(a, mut b, move c)`.
- `let` is already mutable. A lone number needs a type: `let n: u64 = 0`.
- No imports: full paths (`std.json.decode`), and a bare name only for the prelude (`Vec`, `Map`, `Option`, `Result`).
- `.Some(x)` and `.None` as values. In a `catch`, the type's name too: `MyError.Gone => ..`.
- `let x = v[i]` is a **copy**. Change an element through its place: `v[i].done = true`.
- `f()?` passes a failure on, `f() ?? d` replaces it, `f() catch { .. }` handles it. `v[i]`, `a - b` and `a / b` trap.
- A closure is written where it is passed, `xs.filter { x => x.ok }`, and gets parentheses in an `if`, `while` or `for` header.
- Text is `"$name (${n + 1})"`. Conversions are `x.to_i64()`.

[language.md](references/language.md) has the rest, with examples that compile.

## 4. Finish

```sh
blood test && blood check && blood lint NAMESPACE && blood build
```

All four, because each misses something: `test` passes while an untested `main` does not type-check, `check` passes code that `build` refuses, and `lint` fails on a warning but exits 0 on advice, so read what it prints.

Then **use the thing**. Run the binary the way a person would, including one wrong input and one missing file, and check the exit status. For a server, send requests with `curl`, stop it with SIGTERM, start it again and see that the data is still there.

Done when all of that has happened and you can say what you saw. To ship it as a static binary, a container or from CI: [packages.md](references/packages.md#build-and-ship).

## Reviewing Blood code

Run the finish gate first; the compiler finds the ordinary mistakes. Then look for what it lets through:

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
