# Debugging

## A refusal

1. Read the **first** refusal and its `hint:`. The hint is usually the exact edit. Fix it, run again, and leave the rest until then: `callee_facts`, `unprepared` and later errors are often echoes.
2. A name or signature is wrong: ask `blood map --sig 'std.text.*'` or `blood show --docs NAME` instead of guessing a second time.
3. The same error twice after two different edits: cut the function down to a few lines in a scratch package made with `blood new`. When it still fails there, look the code up in [error-codes.md](error-codes.md) and the message in [upstream's issues](https://github.com/anomalyco/blood/issues).
4. `check` passes and `build` or `test` refuses: that is a gap in the compiler more often than in your code. Restructure (one type instead of a generic, a smaller function) and keep a reduced copy.

## Messages that point somewhere else

For automation, `blood --json check` returns rendered strings in `diagnostics`. Project or manifest errors may instead return `error` and `message`. Check the status and shape before iterating.

| You see | It means | Do |
|---|---|---|
| `sealed_field_read` | a private field belongs to another package | use a public accessor, e.g. `hit.os_path()` for `cli.Hit` |
| `missing_provider` for `sql.sqlite.Memory` | the layer needs a clock | `provide { std.sys.Clock.Fixed, sql.sqlite.Memory }` |
| `--frozen checkout differs from the accepted head` | disk edits have yet to sync | verify the [store](packages.md#the-store) and run a normal check in the working copy when sync is intended |
| `a place this arm binds is used as a value but never raised` | the `e =>` arm still covers several error types | name all but one before it |
| `expected _ => ?` | `=> ?` on a named arm | `Err { a } => fail Err { a }`, or `_ => ?` |
| `a catch arm must name its error type` | `.Variant` in a `catch` | `MyError.Variant` |
| `` `try` wraps exactly one failure `` | the call has several error types | `catch` them, or bind an `Option` |
| `view_escapes` on `return .Some(x)` in a `for` | the loop's element cannot be lent out | loop over an index, or `.clone()` |
| `expected view u64, found u64` in `m.get_view(k) == .Some(2)` | comparing a view with a value | `m.get_view(k) is .Some(2)` |
| `expected T0, found [u64; 3]` | a list literal passed to a generic `Vec<T>` | take `[T]`, or bind `let xs: Vec<u64> = [..]` first |
| `expected std.Vec<str>, found [str; 2]` | a `let` holding a list literal is an array | take `[str]`, or annotate the `let` as `Vec<str>` |
| `no method .to_owned on str`, then `view_escapes` when you drop it | a slice used directly in a field or result | `s[a..b].clone()` |
| `this position takes no such pattern` on `assert x is .Ok(t)` | a name that nothing uses | `.Ok(_)` |
| `expected std.text.Char, found u32` | a character literal where a `Char` is wanted | `std.text.Char(' ')` |
| `host effects require native execution` | a test with a `std.Tape` provides `MemFs`, `Random` or another host layer | [testing.md](testing.md#properties) |
| `needs http.WorkerLane` (or `Ticker`, `SseHub`, `PipeLane`) | serving an `Exchange` | the `.None` layers in [links](../examples/links/main.blood) |
| `missing or invalid package provenance receipt` | a lock file without its packages | `blood pkg fetch` |
| `untyped_literal` on a number | nothing fixes its type | annotate the `let`, or suffix the first element |
| `duplicate_definition` naming a test | the title equals a function's name | reword the title |
| `unsupported closure` inside a closure or `fork` | a closure is called inside another | move the inner call to a named `fn` |
| `missing_struct_field: cwd` on `std.sys.Command` | it has required fields | `..std.sys.command("prog")` |
| `ffi.symbols does not admit C symbol X` | an `@export` missing from the manifest | list it in `ffi: Ffi { symbols: [..] }` |
| `generic_in_concrete` at build | a recursive generic type | make it concrete |
| `expected type` at `getelementptr nuw` in a wasm build | Clang older than 19 | `BLOOD_CC=clang-19` |
| hundreds of `blood lint` lines under `.blood/pkgs` | lint covers dependencies too | `blood lint NAMESPACE` |
| `no_project`, exit 2 | outside a package | run below `package.blood` |

## Wrong at run time

A trap ends the program with status 101 and a backtrace; an uncaught failure prints `blood failure:` and exits 1.

| Symptom | Look for |
|---|---|
| a write that never happened | `let x = v[i]`, then a change to `x`, which is a copy |
| a huge number, or `bounds_check` far from the cause | `.to_u64()` on a negative `i64`: it wraps |
| `integer_overflow` | `a - b` below zero on `u64`; compare first |
| a time of 1970 in a test | `Clock.Fixed`, which reads zero |
| status 141 when the output is piped | SIGPIPE: [cli.md](cli.md#the-shape-of-main) |
| a server that answers only on its own machine | it is bound to loopback, the default: `HOST=0.0.0.0` in `links` |
| a request that never returns | another handler still busy, or an outgoing call without a timeout |

In native dev builds, `dbg(x)` prints to stderr and returns the value. Release and IR builds evaluate the expression but strip the output (`dbg_in_release`). External dependencies reject it. Use `std.Log` for persistent logging. Pass `std.dbg_site()` directly to a site parameter such as the one in `std.test.expect_at`.

`blood test --trace NAME` steps a pure test through the VM.

When the failure needs a certain input, put that input in a test first. The fix is done when the test turns green, and the test stays.
