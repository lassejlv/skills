# Testing

`blood guide testing` lists every flag and helper. This is how to get an app covered.

## What each command proves

| Command | Proves | Misses |
|---|---|---|
| `blood test` | the tests, and the code they reach | **anything untested, `main` above all**: it can pass while `main` does not type-check |
| `blood check` | types and ownership everywhere | link-time refusals such as `generic_in_concrete` |
| `blood build` | it links | whether it works: run it |

Use `blood test -k TEXT --list` to check a filter. A source file target selects sibling tests and direct callers first. Use `--all-reaching` to widen coverage, then run the full suite before shipping. Zero matches exit 2. `blood test --failed` reruns failures. Reserve `--update` for intentional source changes.

## Test the program without the machine

Put everything `main` does behind `run(options)` with `needs`, and drive it with in-memory layers.

| Service | In a test | Looking inside |
|---|---|---|
| `std.sys.Fs` | `std.sys.MemFs` | the same `Fs` calls |
| `std.sys.Stdio` | `std.sys.Stdio.Capture` | `.stdout_text()?`, `.stderr_text()?`, `.feed_text("stdin")` |
| `std.sys.Clock` | `std.sys.Clock.Test` | `.advance(std.time.seconds(5))` |
| `std.sys.Env` | `std.sys.Env.Fixed(move map)`, `.Empty` | |
| `sql.Db` | `std.sys.Clock.Fixed, sql.sqlite.Memory` | The database layer needs a clock. |
| `http.Client` | `http.Client.Stub(..)` | [http.md](http.md#calling-other-services) |
| `std.tasks.Tasks` | `std.tasks.Tasks.Deterministic` | [concurrency.md](concurrency.md#test-it) |

Each `provide` starts fresh, so tests cannot leak into each other.

```blood
/// Copies stdin to the file `$OUT` names, or to `out.txt`.
pub fn tee() -> u64
    needs { std.sys.Fs, std.sys.Stdio, std.sys.Env }
    fails { std.sys.IoError, std.Malformed }
{
    let path = std.sys.Env.var("OUT") ?? "out.txt"
    let text = std.sys.Stdio.read_all_bytes(1_000_000)?.to_str()?
    std.sys.Fs.write_atomic(path, text)?
    std.sys.Stdio.write_out(text)?
    text.len()
}

test "stdin lands in the named file" {
    let vars = std.sys.EnvMap.from([("OUT", "/log")])?
    provide { std.sys.MemFs, std.sys.Stdio.Capture, std.sys.Env.Fixed(move vars) } {
        std.sys.Stdio.Capture.feed_text("hello")
        assert tee()? == 5
        assert std.sys.Fs.read_text("/log")? == "hello"
        assert std.sys.Stdio.Capture.stdout_text()? == "hello"
    }
}

test "the clock moves when told to" {
    provide { std.sys.Clock.Test } {
        let timer = std.time.Timer.start()
        std.sys.Clock.Test.advance(std.time.seconds(5))
        assert timer.elapsed_ms() == 5000
    }
}
```

`std.sys.Clock.Fixed` always reads zero, wall clock included. For a chosen date write a small layer: `WallAt` in [stint_tests.blood](../examples/stint/stint_tests.blood).

## Properties

A test that takes a tape runs on generated input and shrinks what fails. Use one for any pair that must agree: encode and decode, fast and simple, before and after.

```blood
pub fn run_lengths(text: str) -> Vec<(u8, u64)> {
    let out: Vec<(u8, u64)> = []
    for i in 0..text.len() {
        let c = text.byte(i)
        let last = out.len()
        if last > 0 && out[last - 1].0 == c { out[last - 1].1 += 1 } else { out.push((c, 1)) }
    }
    out
}

test "run lengths add up to the input" (seed: u64, mut random: std.Tape) {
    let text = ""
    for _ in 0..random.pick(20) { text.push(if random.pick(2) == 0 { "a" } else { "b" }) }
    let total: u64 = 0
    for run in run_lengths(text) { total += run.1 }
    assert total == text.len()
}
```

A test with a tape runs on the VM, which has no host: `MemFs`, `Stdio.Capture` and `Random.Fixed` are all refused with "host effects require native execution". Keep the property pure, or take only the seed. Then services work and shrinking does not:

```blood
test "what is written comes back" (seed: u64) {
    let random = std.tape.fresh(seed)
    let text = random.utf8(40)
    provide { std.sys.MemFs } {
        std.sys.Fs.write_atomic("/f", text)?
        assert std.sys.Fs.read_text("/f")? == text
    }
}
```

`blood test --seeds 0:500` widens the search. On 0.0.22, the printed `rerun:` command replays the reduced case. To investigate the original input, pass the `original:` token to `blood test --replay TOKEN`. For state machines and linearizability there is `verify` (`blood pkg add verify --test`).

## Habits

- Tests live in `foo_tests.blood` beside `foo.blood`, in the same namespace, and can call its `priv fn`.
- A test title shares the namespace with functions: `test "parse"` beside `fn parse` is `duplicate_definition`. Titles are sentences.
- Assert the failure too: `assert (try f(x)) is .Err(MyError.Bad { .. })`.
- `assert a == b` prints both sides, so prefer it to `assert ok`.
- In native dev builds, `dbg(x)` prints to stderr, `--show-output` shows passing tests' output, and `-k text` picks tests by name.
