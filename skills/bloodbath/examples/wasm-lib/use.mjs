// Loads bytesum.wasm in Node and calls the export through the module's own allocator.
import { readFile } from "node:fs/promises"

const { instance } = await WebAssembly.instantiate(await readFile(process.argv[2]), {})
const e = instance.exports
e.__wasm_call_ctors()

const input = new TextEncoder().encode("blood")
const at = e.blood_alloc(input.length, 16) >>> 0
if (at === 0) throw new Error("out of memory")
new Uint8Array(e.memory.buffer).set(input, at)
console.log(String(e.sum_bytes(at, input.length)))
e.blood_free(at, input.length)
