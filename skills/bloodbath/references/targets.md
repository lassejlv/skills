# What Blood can build

The 0.0.22 examples were checked on macOS arm64. The table distinguishes runtime checks from other available targets.

| App | Verification | Start from |
|---|---|---|
| Command-line tool | Ran `start`, `stop`, `report --json` and checked a second `stop` exits 1 | [examples/stint](../examples/stint), [cli.md](cli.md) |
| HTTP API with SQLite | Created a link, drained on SIGTERM and read it back after restart | [examples/links](../examples/links), [http.md](http.md) |
| HTTPS client | Stubbed responses only. TLS is unaudited | [http.md](http.md#calling-other-services) |
| Terminal UI | Tested with `tui.TestApp` and exercised Add, Reset and quit in a terminal | [examples/tui-counter](../examples/tui-counter) |
| WebAssembly module | Built and ran in Node | [examples/wasm-lib](../examples/wasm-lib) |
| C library | See `blood guide ffi` | `blood build NAME --emit cdylib --emit-header out.h -o lib.so` on Linux |
| Desktop window | Verify on the target host | [Desktop](#desktop) |
| PostgreSQL, Redis, gRPC, WebSockets, HTTP/3, iOS, Android | Check upstream support | The package README at the project's tag |

## Terminal UI

`tui-counter` is the smallest whole program: `draw` declares the frame, `on` handles messages, `on_event` handles raw keys, and `tui.TestApp` clicks and reads the screen in a test. `draw` can run several times per frame, so it must not change anything. Text from outside goes through `v.text_untrusted`. `blood guide ui` lists the widgets.

## WebAssembly

Use Clang 19+ and `wasm-ld` from LLD. If needed, set `BLOOD_CC` and `BLOOD_WASM_LD` to their paths. Run from the skill directory.

```sh
cd examples/wasm-lib
blood build bytesum --target wasm32-unknown-unknown --emit cdylib -o bytesum.wasm
node use.mjs bytesum.wasm        # 528
```

The module imports nothing and has no system calls: no files, clock or printing. Everything goes in and out through exports, listed in `ffi.symbols`, and `use.mjs` shows the memory handling. `u64` arrives in JavaScript as a `BigInt`.

For a command that needs standard I/O, build `blood build app.main --target wasm32-wasip1 -o app.wasm`. WASI supports `std.sys.Stdio` only. Both targets run tasks on a single thread. SIMD128 is on by default. Set `BLOOD_CPU=-mno-simd128` for runtimes without it.

## Desktop

`ui` and `ui.app` draw on the GPU. macOS needs Xcode Command Line Tools 16.3+. Linux needs Clang 19+, a Vulkan driver, `wgpu-native` v29 in `/usr/local`, and the development packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig. Without them the program still **builds**, and then exits 2 with "native window host unavailable": a green build proves nothing here, so open the window. `blood guide ui` has a complete app and its manifest lines.

## Not possible yet, or not wise

| Wanted | Today |
|---|---|
| Production cryptography or TLS | unaudited. Put a proxy in front, or link an audited library |
| Stability | every release may break code. Pin the version, and say so before anyone bets a product on it |
| Memory safety as a guarantee | the ownership checker has [known gaps](https://github.com/anomalyco/blood/blob/v0.0.22/.github/SECURITY.md) |
| A package registry or a large ecosystem | Git tags and the first-party packages listed by `blood guide packages` |
| Compiling on Alpine or an Intel Mac | no compiler there. Static binaries do run on Alpine |
| Closures stored in a field, `dyn` callbacks in a table | an enum and a `match`, or a service |
| Operator overloading, `as`, macros, imports | not in the language |

If the user's goal needs something in this table, tell them before writing code.
