# Concurrency

`blood guide concurrency` is the API card. Tasks need `needs { std.tasks.Tasks }`; `main` provides threads: `provide { std.tasks.PoolTasks } { run(options) }`. A scope does not return until every task in it has ended.

## Pick the shape

| You have | Use |
|---|---|
| a list and a pure function | `std.tasks.par_map(items, { x => f(x) })`, in order |
| a list whose items differ much in size, such as files | `std.tasks.par_map_dynamic(items, 1) { x => f(x) }` |
| a fixed few different calls | `let (a, b) = all { load(x)?, load(y)? }`: a failure cancels the others |
| the first answer wins | `race { .. }`, or `race_ok { .. }` to ignore failures |
| a deadline | `with_timeout(std.time.seconds(2)) { .. }`, fails `std.tasks.Timeout` |
| a queue and workers | `scope` + `fork` + `std.sync.Channel` |

```blood
priv fn work(n: u64) -> u64 {
    let acc: u64 = 0
    for i in 0..n { acc += i }
    acc
}

pub fn total(sizes: [u64]) -> u64 needs { std.tasks.Tasks } {
    let sum: u64 = 0
    for part in std.tasks.par_map(sizes, { n => work(n) }) { sum += part }
    sum
}

/// Takes jobs until the channel is closed and empty.
priv fn worker(jobs: std.sync.Channel<u64>, done: std.sync.Mutex<Vec<u64>>) {
    while (try jobs.recv()).ok() is .Some(n) { keep(done, work(n)) }
}

/// Locking sits in a named function because a closure cannot be called inside a closure or `fork`.
priv fn keep(done: std.sync.Mutex<Vec<u64>>, x: u64) {
    done.with { mut v => v.push(x) }
}

pub fn drain(sizes: [u64]) -> Vec<u64> needs { std.tasks.Tasks } {
    let jobs: std.sync.Channel<u64> = std.sync.Channel.new(16)
    let done: std.sync.Mutex<Vec<u64>> = std.sync.Mutex.new([])
    scope {
        let a = fork { worker(jobs, done) }
        let b = fork { worker(jobs, done) }
        for n in sizes { let _ = jobs.send(n) }
        std.sync.Channel.close(jobs)
        a.join_ok()
        b.join_ok()
    }
    std.sync.Channel.release(move jobs)
    let out = std.sync.Mutex.into_inner(move done)
    out.sort()
    out
}

test "threads agree with one thread" {
    provide { std.tasks.PoolTasks } {
        assert total([10, 100, 1000]) == 45 + 4950 + 499500
        assert drain([100, 10]) == [45, 4950]
    }
}
```

Close the channel before joining its readers, and give a channel a bound so a slow reader slows the writer.

## Test it

`std.tasks.Tasks.Deterministic` runs tasks as fibers on virtual time: a one-second sleep takes no time and every run is the same.

```blood
priv fn slow(ms: i64) -> str needs { std.tasks.Tasks } fails { std.tasks.Cancelled } {
    std.tasks.sleep(std.time.millis(ms))?
    "slept $ms"
}

pub fn with_deadline(ms: i64) -> str needs { std.tasks.Tasks } {
    try {
        with_timeout(std.time.millis(50)) { slow(ms)? }
    } catch {
        std.tasks.Timeout {} => "too slow",
        std.tasks.Cancelled {} => "cancelled",
    }
}

test "the deadline cuts in" {
    provide { std.tasks.Tasks.Deterministic } {
        assert with_deadline(10) == "slept 10"
        assert with_deadline(1000) == "too slow"
    }
}
```

## Limits

- On WebAssembly, `PoolTasks` runs inline with one worker. Avoid blocking on a channel that needs another task to make progress.
- Cancelling wakes `std.tasks.sleep` and flag waits. It does **not** wake a blocking socket call or `Channel.recv` ([#571](https://github.com/anomalyco/blood/issues/571)): set a socket or client timeout, or close the channel.
- Many `race`, `all` or `with_timeout` blocks in one function can pass `check` and fail `build` with `UseUninit` ([#581](https://github.com/anomalyco/blood/issues/581)). One per function avoids it.
- Workers reach only `shareable` services. Database handles are not among them: do the SQL outside `par_map`.
