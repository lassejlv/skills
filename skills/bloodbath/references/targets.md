# What Blood can build

As of 0.0.19. "Run" means the example in this skill was built and used on Linux x86-64, not only compiled.

| App | State | Start from |
|---|---|---|
| Command-line tool | run | [examples/stint](../examples/stint), [cli.md](cli.md) |
| HTTP API, with SQLite | run, in Alpine too | [examples/links](../examples/links), [http.md](http.md) |
| HTTPS client | run against a live API; TLS unaudited | [http.md](http.md#calling-other-services) |
| Terminal UI | run in a pty | [examples/tui-counter](../examples/tui-counter) |
| WebAssembly module | run in Node; needs Clang 19+ | [examples/wasm-lib](../examples/wasm-lib) |
| C library | run: a `.so` called from C | `blood build NAME --emit cdylib --emit-header out.h -o lib.so`, `blood guide ffi` |
| Desktop window | compiled, no window opened | below |
| PostgreSQL, Redis, gRPC, WebSockets, HTTP/3, iOS, Android | upstream packages, not tried here | the package's README at your version's tag |

## Terminal UI

`tui-counter` is the smallest whole program: `draw` declares the frame, `on` handles messages, `on_event` handles raw keys, and `tui.TestApp` clicks and reads the screen in a test. `draw` can run several times per frame, so it must not change anything. Text from outside goes through `v.text_untrusted`. `blood guide ui` lists the widgets.

## WebAssembly

```sh
cd examples/wasm-lib
BLOOD_CC=clang-19 blood build bytesum --target wasm32-unknown-unknown --emit cdylib -o bytesum.wasm
node use.mjs bytesum.wasm        # 528
```

The module imports nothing and has no system calls: no files, clock or printing. Everything goes in and out through exports, listed in `ffi.symbols`, and `use.mjs` shows the memory handling. `u64` arrives in JavaScript as a `BigInt`.

## Desktop

`ui` and `ui.app` draw on the GPU. macOS needs Xcode Command Line Tools 16.3+. Linux needs Clang 19+, a Vulkan driver, `wgpu-native` v29 in `/usr/local`, and the development packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig. Without them the program still **builds**, and then exits 2 with "native window host unavailable": a green build proves nothing here, so open the window. `blood guide ui` has a complete app and its manifest lines.

## Not possible yet, or not wise

| Wanted | Today |
|---|---|
| Production cryptography or TLS | unaudited. Put a proxy in front, or link an audited library |
| Stability | every release may break code. Pin the version, and say so before anyone bets a product on it |
| Memory safety as a guarantee | the ownership checker has [known gaps](https://github.com/anomalyco/blood/blob/v0.0.19/.github/SECURITY.md) |
| A package registry or a large ecosystem | git tags and about ninety first-party packages |
| Compiling on Alpine or an Intel Mac | no compiler there. Static binaries do run on Alpine |
| Closures stored in a field, `dyn` callbacks in a table | an enum and a `match`, or a service |
| Operator overloading, `as`, macros, imports | not in the language |

If the user's goal needs something in this table, tell them before writing code.
