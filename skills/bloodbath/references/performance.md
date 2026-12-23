# Performance

Measure, change one thing, measure again. `blood guide perf` has every flag.

```sh
blood profile stint.main --lines -- report    # where the time goes; Linux needs `perf` installed
blood profile stint.main --alloc -- report    # what allocates
blood bench --save before                     # then change the code
blood bench --compare before
```

Compare release builds: `blood run` and `blood test` are unoptimized by default.

## The usual causes, in order

1. **A hidden clone in a loop.** Adapted from Blood's own trap list ([credit](../THIRD-PARTY.md)):

   | Clones | Borrows or moves |
   |---|---|
   | `v.get(i)`, `v.find(p)`, `v.filter(keep)` | `v[i]` or `v.get_view(i)`, `v.find_index(p)`, `v.retain(keep)` |
   | `m.get(k)`, `m.lookup(k)` | `m.get_view(k)` |
   | `m.keys()`, `m.values()`, `m.entries()` | `m.keys_view()`, `m.values_view()`, `m.for_each`, `m.into_entries()` |
   | `v.slice(a, b)` | `v.view_of()[a..b]` |
   | `Vec.append_cloned(mut v, more)` | `Vec.append_move(mut v, move more)` |
   | `json.get(key)` on a `std.json.Value` | `json.get_view(key)`, or decode into a struct |
   | `let t = s[a..b]` | `let t: view str = s[a..b]` |

2. **Many small writes.** Collect output in a `std.bytes.Bytes` and write once.
3. **A scan inside a loop.** Build a `Map` first. Taking from the front of a `Vec` shifts the rest: use `std.VecDeque`.
4. **A new buffer each round.** Keep one and call `.clear()`.
5. **One core.** `std.tasks.par_map` for pure work: [concurrency.md](concurrency.md).

A benchmark is a public `bench_*` function:

```blood
pub fn count_byte(data: [u8], want: u8) -> u64 {
    let n: u64 = 0
    for b in data { if b == want { n += 1 } }
    n
}

pub fn bench_count_byte(mut b: std.perf.Bencher) -> u64 {
    let data: Vec<u8> = Vec.filled(4096, 7)
    let acc: u64 = 0
    while b.step() { acc = acc.wrapping_add(count_byte(data, 7).black_box()) }
    acc
}

test "counting allocates nothing" {
    let data: Vec<u8> = Vec.filled(4096, 7)
    let before = std.perf.heap_allocs()
    assert count_byte(data, 7) == 4096
    assert std.perf.heap_allocs() == before
}
```

The last test keeps a hot path free of allocations for good. `@overflow(wrap)` belongs on hash and checksum arithmetic, where wrapping is the meaning, and nowhere else.
