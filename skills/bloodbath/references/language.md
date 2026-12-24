# The language, by what you will reach for

Contents: [write this, not that](#write-this-not-that) · [ownership](#ownership) · [failures](#failures) · [services](#services) · [data types](#data-types) · [text and bytes](#text-and-bytes) · [collections](#collections) · [closures and generics](#closures-and-generics)

`blood guide language`, `ownership`, `effects`, `bytes`, `style` and `naming` are the one-screen cards. The full rules are in `share/skill/references/language.md` beside the installed compiler.

## Write this, not that

Adapted from Blood's own skill ([credit](../THIRD-PARTY.md)).

| Write | Not |
|---|---|
| `std.json.decode<T>(s)`: full paths, no imports | `import`, `use`, `::` |
| `let i: u64 = 0`, then `i += 1` | `let mut` |
| `let n: u64 = 5` when nothing else fixes the type | `let n = 5` |
| `.Some(x)`, `.None`, `.Ok(x)`, `.Err(e)` | bare `Some(x)` as a value |
| `if x is .Some(v) { .. }`, `let .Some(v) = x else { return }` | a two-arm `match` |
| `f(mut x)`, `f(move x)`; a dot call adds the receiver's `mut` itself | `f(x)` for a `mut` or `move` parameter |
| `fn f(x: T) -> U needs { S } fails { E }` | `needs` or `fails` before `-> U` |
| `f()?`, `f() ?? fallback`, `f() catch { e => .. }` | an ignored failure |
| `"hi $name (${user.age + 1})"`, `s.push(t)` | `+` on `str`, `format!` |
| `x.to_u64()` | `x as u64` |
| `xs.filter { x => x.ok }` | `\|x\| x.ok`, `xs.iter()` |
| `if xs.any({ x => x > 0 }) { .. }`: parentheses in a header | `if xs.any { x => x > 0 } { .. }` |
| `loop (i: u64 = 0) { .. continue(i + 1) }` | tail recursion |
| `@derive(Copy, Eq, Show)`; `.clone()` is built in | `@derive(Clone)` |
| `pub` on what others use, `priv` on the rest | bare items, which are public today |
| `//` and `///` | `/* */` |
| `std.os.args()[0]` is the first user argument | treating slot zero as the executable name |

## Ownership

A `priv` field can be read across namespaces within its package. From another package, use a public accessor such as `hit.os_path()` on `cli.Hit`. Direct reads now fail with `sealed_field_read`.

A parameter borrows unless it says otherwise, and the call repeats what the parameter says.

```blood
pub struct Task { title: str, done: bool = false }

pub fn finish(mut t: Task) { t.done = true }

pub fn into_title(move t: Task) -> str {
    let Task { title, .. } = move t
    title
}

/// Lends from `ts`. No lifetimes: the checker works out where the view came from.
pub fn first_open(ts: Vec<Task>) -> Option<view Task> {
    for i in 0..ts.len() {
        if !ts[i].done { return .Some(ts[i]) }
    }
    .None
}

test "borrow, edit, consume" {
    let ts: Vec<Task> = [Task { title: "write" }, Task { title: "ship" }]
    finish(mut ts[0])
    assert ts[0].done
    assert first_open(ts) is .Some(t) && t.title == "ship"
    assert into_title(ts.remove(0)?) == "write"
}
```

`first_open` indexes on purpose: the element a `for x in xs` loop binds cannot be returned as a view.

When the checker objects, pick in this order: borrow with a `view` or an index, `move` when this is the last use, then `.clone()`.

**A `let` from an index copies, silently.** Writes to the copy never reach the element, and neither `check` nor `lint` says so ([#649](https://github.com/anomalyco/blood/issues/649)). Write through the place:

```blood
test "write through the place" {
    let ts: Vec<Task> = [Task { title: "write" }]
    let copy = ts[0]
    copy.done = true
    assert !ts[0].done

    ts[0].done = true
    for t in mut ts { t.title.push("!") }
    assert ts[0].done && ts[0].title == "write!"
}
```

A `linear` value (`std.os.Fd`, `Task`, `Shared`, `SignalWatcher`) must be consumed exactly once. Put `defer X.close(move h)` on the line after you open it. The block runs in reverse order on every exit but a trap.

## Failures

Two separate things: a **failure** is in the signature and gets handled, a **trap** (overflow, bounds, `assert`) is a bug and ends the program.

```blood
@derive(Eq, Show)
pub enum ConfigError { Missing(str), BadPort { text: str } }

pub fn port(settings: Map<str, str>) -> u16 fails { ConfigError } {
    let text = settings.get("port") catch { _ => fail .Missing("port") }
    let n = std.num.parse_u64(text) catch {
        std.Malformed { .. } | std.Overflow {} => fail .BadPort { text },
    }
    if n == 0 || n > 65535 { fail .BadPort { text } }
    n.to_u16()
}

pub fn port_or_default(settings: Map<str, str>) -> u16 {
    port(settings) catch {
        ConfigError.Missing(_) => 8080,
        ConfigError.BadPort { .. } => 8080,
    }
}

test "every way it fails" {
    let settings: Map<str, str> = Map.new()
    assert (try port(settings)) == .Err(.Missing("port"))
    settings.insert("port", "abc")
    assert (try port(settings)) is .Err(ConfigError.BadPort { .. })
    settings.insert("port", "18446744073709551616")
    assert (try port(settings)) is .Err(ConfigError.BadPort { .. })
    settings.insert("port", "70000")
    assert (try port(settings)) is .Err(ConfigError.BadPort { .. })
    settings.insert("port", "9000")
    assert port(settings)? == 9000
}
```

- `try f()` gives a `Result` when `f` has **one** error type. With several, catch them, or write `let x: Option<T> = try f()` to drop them. `f()?` passes the failure up. In a `test`, `?` fails the test and needs no `fails` row.
- `catch` arms carry the type's name, `ConfigError.Missing(_)`; the leading-dot form is for `match`. The last arm can be `_ => ?` (pass the rest on) or `e => ..`.
- Join patterns with `|` when they bind the same names, even across error types. The port parser handles malformed input and overflow together.
- A final `e => fail e` can rethrow multiple remaining error types. To inspect or print `e`, narrow it to one type first.
- An enum has no arm of its own, only its variants do: to pass one on beside another error, list them (`Refusal.Taken => fail .Overlap`) and let `e =>` take what is left.
- `blood lint` fails on `catch { _ => return .None }`. Name what you expect: `std.NotFound {} => return .None`, `std.Malformed { .. } => return .None`.
- `assert x is .Ok(t)` alone is refused. Write `.Ok(_)`, or use the name: `assert x is .Ok(t) && t == 1`.
- An error enum needs `Show` to be printed and `Eq` to be compared.

## Services

Everything outside the program is a service. A function names what it uses in `needs`; `main` and tests decide what answers.

```blood
pub service Mailer {
    fn send(to: str, body: str)
}

/// The production layer. It may need services of its own.
pub layer Mailer.Stderr: Mailer needs { std.sys.Stdio } {
    fn send(to: str, body: str) { std.sys.Stdio.eprintln("to $to: $body") }
}

pub service Outbox { fn sent() -> u64 }

/// A fake with state. One layer can answer two services: the one under test and the one that
/// lets the test look inside.
pub layer Mailer.Memory: Mailer, Outbox {
    let count: std.sync.Atomic<u64> = std.sync.Atomic.new(0)
    fn send(_to: str, _body: str) { let _ = count.fetch_add(1, .AcqRel) }
    fn sent() -> u64 { count.load(.Acquire) }
}

pub fn welcome(names: Vec<str>) needs { Mailer } {
    for name in names { Mailer.send(name, "welcome") }
}

test "one mail each" {
    provide { Mailer.Memory } {
        welcome(["ada", "bo"])
        assert Outbox.sent() == 2
    }
}

test "the real layer, with its output captured" {
    provide { std.sys.Stdio.Capture, Mailer.Stderr } {
        welcome(["ada"])
        assert std.sys.Stdio.Capture.stderr_text()? == "to ada: welcome\n"
    }
}
```

- `std.sys.Host` bundles the usual host services: `Fs`, `Clock`, `Process`, `Net`, `Dns`, `Poll`, `Signals`, `Env`, `Stdio`, `Tty`, `Random`. Provide it in `main`, and name the narrow service in every helper.
- To change one operation and keep the rest, write a layer that needs the service it answers and end it with `..`. `WallAt` in [stint_tests.blood](../examples/stint/stint_tests.blood) does this to the clock.
- `std.os.print`, `std.os.exit` and `std.os.Libc` are FFI. Use `std.sys.Stdio` and the `u8` returned by `main`.

## Data types

```blood
/// Impossible states do not exist: a closed ticket always has a reason.
@derive(Eq, Show, std.Json)
pub enum Ticket {
    Open,
    Assigned { to: str, since_s: i64 },
    Closed { why: str },
}

/// A refined type. `Percent.check(n)` answers an `Option`; `Percent(n)` traps when it is broken.
pub type Percent = u8 where self <= 100

@derive(Eq, Show, std.Json)
pub struct Settings {
    name: str,
    retries: u64 = 3,
    @std.Json(omit_empty: true)
    note: Option<str> = .None,
}

pub fn label(t: Ticket) -> str {
    match t {
        .Open => "open",
        .Assigned { to, .. } if to.is_empty() => "assigned to nobody",
        .Assigned { to, .. } => "assigned to $to",
        .Closed { why } => "closed: $why",
    }
}

test "types" {
    assert label(.Closed { why: "done" }) == "closed: done"
    assert std.json.encode(Ticket.Open) == "\"Open\""
    assert std.json.encode(Ticket.Closed { why: "x" }) == "{\"Closed\":{\"why\":\"x\"}}"
    assert Percent.check(101) is .None
    let s = std.json.decode<Settings>("{\"name\":\"a\"}")?
    assert s == Settings { name: "a" }
    assert Settings { retries: 5, ..s }.retries == 5
}
```

Name the fields of any variant that becomes JSON: `Closed(str)` encodes as `{"Closed":{"0":"x"}}`. `@std.Json(tag: "type")` on the enum writes one flat object instead.

`match` must be exhaustive. Name the variants instead of writing `_`, so adding one shows you every place to revisit. There are no range or slice patterns; use a guard.

## Text and bytes

`str` is owned UTF-8, `view str` is borrowed, `[u8]` is borrowed bytes, `Vec<u8>` is owned bytes and `std.bytes.Bytes` is the growable buffer for output.

```blood
test "text" {
    let line = "  level=warn msg=disk full  "
    let pair = std.text.split_once(line.trim(), " ")?
    assert pair.before == "level=warn" && pair.after == "msg=disk full"
    assert "${pair.before}!" == "level=warn!"
    assert "a,b,,c".split(",").len() == 4
    assert std.text.join(["a", "b"], "/") == "a/b"
    assert std.text.upper("abc") == "ABC"
    assert "caf\u{e9}".len() == 5

    let price: f64 = 12.5
    assert std.text.fmt_f64_fixed(price, 2) == "12.50"
    let n: u64 = 5
    assert "cost: $$${n + 1}" == "cost: $$6"
}
```

A slice of a `str` is a view. To keep one, in a field or as a result, clone it:

```blood
pub struct Pair { key: str, value: str }

pub fn parse_pair(line: str) -> Option<Pair> {
    let eq = line.find("=") catch { std.NotFound {} => return .None }
    let value: view str = line[eq + 1..]
    if value.is_empty() { return .None }
    .Some(Pair { key: line[..eq].clone(), value: value.to_owned() })
}

test "pairs" {
    assert parse_pair("a=1") is .Some(p) && p.key == "a" && p.value == "1"
    assert parse_pair("a=") is .None && parse_pair("a") is .None
}
```

A character literal takes the integer type of its slot: `s.byte(i) == 'a'` compares a `u8`. A parameter of type `std.text.Char` wants `std.text.Char(' ')`.

`len` and slicing count bytes, and a slice that cuts a character traps. `std.sys.Fs.read_text` fails `std.Malformed` on bytes that are not UTF-8: use `Fs.read` with `std.text.from_utf8_lossy` for files you did not write.

## Collections

```blood
test "collections" {
    let words = ["b", "a", "b"]
    let counts: Map<str, u64> = Map.new()
    for w in words {
        let n = counts.get(w) ?? 0
        counts.insert(w.clone(), n + 1)
    }
    assert counts.get_view("b") is .Some(2)

    let rows: Vec<(str, u64)> = []
    counts.for_each { word, n => rows.push((word.clone(), n)) }
    rows.sort_by { x, y => y.1.cmp(x.1).then(x.0.cmp(y.0)) }
    assert rows[0].0 == "b"

    let big = [n * 10 for n in [1u64, 2, 3] if n > 1]
    assert big == [20, 30]
    let last = big.pop() ?? 0
    assert last == 30 && big.get_view(9) is .None
}
```

- A list literal takes its type from the slot it fills, else from a suffix on its **first** element: `[1u64, 2, 3]`.
- `m.get(k)` and `v.get(i)` fail `NotFound` and clone on a hit. `get_view` borrows, `v[i]` borrows and traps.
- A `Map` keeps insertion order until something is removed; `for x in map` does not exist, so use `for_each`.
- `["a", "b"]` in a `let` is an array, and a `Vec<str>` parameter refuses it. Read-only parameters take `[str]`, which accepts both.
- `Map` and `Set` hash without a seed, so keys that come from outside go in `std.SecureMap`. `SecureMap.new()` needs `std.sys.Random` and can fail; to keep logic pure, draw the key once in `run` with `std.crypto.SipKey.random()?`, pass it down, and call `std.SecureMap.with_key(key)`.
- `a - b` on `u64` traps below zero, and `(-1).to_u64()` silently wraps. Compare first, or keep the arithmetic in `i64`.

## Closures and generics

Pass a closure directly to its caller. It cannot be kept in a local or a field. In an `if`, `while`, `match` or `for` header, parenthesize the call or the callback, as in `if (xs.any { x => x > 0 }) { .. }`. For a zero-argument callback use `retry() { .. }`.

```blood
pub fn retry<T: std.Clone>(times: u64, attempt: u64 -> Option<T>) -> Option<T> {
    for i in 0..times {
        if attempt(i) is .Some(v) { return .Some(v.clone()) }
    }
    .None
}

pub fn largest<T: std.Ord + std.Clone>(xs: [T]) -> Option<T> {
    if xs.is_empty() { return .None }
    let best = xs[0].clone()
    for x in xs { if x > best { best = x.clone() } }
    .Some(best)
}

test "closures and generics" {
    assert retry(5) { i => if i == 3 { .Some(i * 2) } else { .None } } == .Some(6)
    assert largest([3u64, 9, 4]) == .Some(9)
}
```

Take `[T]` rather than `Vec<T>` when you only read: it accepts a `Vec`, an array and a literal. Cloning a `T` needs the `std.Clone` bound.

A trait is implemented with `impl`:

```blood
pub trait Priced { fn cents(x: Self) -> u64 }

pub struct Coffee { shots: u64 }

impl Priced for Coffee {
    fn cents(x: Self) -> u64 { 300 + x.shots * 50 }
}

pub fn bill<T: Priced>(items: [T]) -> u64 {
    let sum: u64 = 0
    for item in items { sum += Priced.cents(item) }
    sum
}

test "traits" { assert bill([Coffee { shots: 1 }, Coffee { shots: 2 }]) == 750 }
```

Generic types cannot be recursive yet: `enum Tree<T> { Leaf(T), Node(Vec<Tree<T>>) }` passes `check` and fails `build` with `generic_in_concrete` ([#700](https://github.com/anomalyco/blood/issues/700)). Write the tree for one concrete type.
