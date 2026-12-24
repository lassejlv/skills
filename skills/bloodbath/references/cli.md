# Command-line apps

Start from [examples/stint](../examples/stint): subcommands, a JSON-lines file, exit status, and tests that drive the whole program. The parser is `cli`, part of `std`, so there is nothing to add.

## Arguments

`@derive(cli.Command)` on a struct makes options; on an enum it makes subcommands. Doc comments and `help:` become `--help`.

```blood
/// Count lines, words and bytes.
@derive(cli.Command)
pub struct Count {
    @cli.Command(short: "l", help: "Only lines")
    lines: bool,
    @cli.Command(short: "j", help: "How many files at once", default: "4")
    jobs: u64,
    @cli.Command(help: "Where to write; standard output when absent", env: "COUNT_OUT")
    out: Option<str>,
    @cli.Command(positional: true, help: "Files to read; standard input when none")
    files: Vec<str>,
}

test "options" {
    let c = cli.parse<Count>(["-l", "--jobs", "2", "a.txt", "b.txt"])?
    assert c.lines && c.jobs == 2 && c.out is .None && c.files.len() == 2
    assert cli.parse<Count>([])?.jobs == 4
    assert (try cli.parse<Count>(["--jobs", "x"])) is .Err(_)
}
```

Own types work too. An enum with a fixed set of spellings derives `cli.Value`; anything else implements it.

```blood
@derive(Copy, Eq, Ord, Show, cli.Value)
pub enum Level { Debug, Info, Warn, Error }

@derive(Copy, Eq, Show)
pub struct Since { at: std.time.Timestamp }

impl cli.Value for Since {
    fn kind() -> cli.Kind { .One }
    fn read(move texts: Vec<str>) -> Since fails { cli.ValueError } {
        let text = texts.pop() ?? ""
        let at = std.time.parse_rfc3339(text) catch {
            _ => fail cli.ValueError { text, expected: "a time such as 2026-12-23T01:12:17Z" },
        }
        Since { at }
    }
    fn choices() -> Vec<str> { [] }
}

@derive(cli.Command)
pub struct Filter {
    @cli.Command(help: "Only this level or worse", default: "info")
    level: Level,
    @cli.Command(help: "Only from this time on", value_name: "TIME")
    since: Option<Since>,
}

test "typed options" {
    let f = cli.parse<Filter>(["--level", "warn", "--since", "1970-01-01T00:00:01Z"])?
    assert f.level == .Warn && f.level > .Info
    assert f.since is .Some(s) && s.at.ns == 1_000_000_000
    assert (try cli.parse<Filter>(["--since", "yesterday"])) is .Err(_)
}
```

`blood show --docs cli.Command` lists every attribute (`conflicts`, `count`, `negatable`, `value_name`, `hidden`). An option taking a repeated `(str, u64)` pair compiles and then rejects every command line ([#679](https://github.com/anomalyco/blood/issues/679)); take `Vec<str>` and split it.

## The shape of `main`

```blood
pub struct Counts { lines: u64, words: u64, bytes: u64 }

pub fn count(text: str) -> Counts {
    let words: u64 = 0
    for line in text.lines() {
        for word in line.split(" ") { if !word.is_empty() { words += 1 } }
    }
    Counts { lines: text.lines().len(), words, bytes: text.len() }
}

/// One file, or standard input when there is none.
pub fn read_input(files: [str]) -> str
    needs { std.sys.Fs, std.sys.Stdio }
    fails { std.sys.IoError, std.Malformed }
{
    if files.is_empty() { return std.sys.Stdio.read_all_bytes(64 * 1024 * 1024)?.to_str()? }
    let all = ""
    for f in files { all.push(std.sys.Fs.read_text(f)?) }
    all
}

/// The exit status: 0 for success, 1 for a failure at run time. `cli.report` answers 2 for usage.
pub fn run(options: Count) -> u8 needs { std.sys.Fs, std.sys.Stdio } {
    try {
        let c = count(read_input(options.files)?)
        let text = if options.lines { "${c.lines}\n" } else { "${c.lines} ${c.words} ${c.bytes}\n" }
        // False when the reader has gone, as in `count big.txt | head`. Only `main` can make
        // that happen: until it ignores SIGPIPE, the signal ends the program first.
        let _ = std.sys.Stdio.write_out_or_broken_pipe(text)?
        0
    } catch {
        std.sys.IoError { kind, path } => {
            std.sys.Stdio.eprintln("count: $path: ${std.text.show(kind)}")
            1
        }
        std.Malformed { at } => {
            std.sys.Stdio.eprintln("count: not UTF-8 at byte $at")
            1
        }
    }
}

pub fn count_main() -> u8 needs { std.sys.Fs, std.sys.Stdio, std.sys.Env, std.sys.Process } {
    std.sys.Process.ignore_sigpipe()
    let options = cli.try_parse_env_as<Count>("count", "0.1.0") catch {
        usage => return cli.report(usage),
    }
    run(options)
}

test "counts standard input" {
    provide { std.sys.MemFs, std.sys.Stdio.Capture } {
        std.sys.Stdio.Capture.feed_text("one two\nthree\n")
        assert run(cli.parse<Count>([])?) == 0
        assert std.sys.Stdio.Capture.stdout_text()? == "2 3 14\n"
    }
}

test "a missing file is named on stderr" {
    provide { std.sys.MemFs, std.sys.Stdio.Capture } {
        assert run(cli.parse<Count>(["/nope"])?) == 1
        assert std.sys.Stdio.Capture.stderr_text()? == "count: /nope: No such file or directory\n"
    }
}
```

In a real program rename `count_main` to `main` and set `entry: "count.main"` in `package.blood`. A public, parameterless, non-generic `main` in the root package can receive default host layers for its `needs` within the manifest's capabilities. Helpers must declare their own `needs`. Provide custom layers explicitly.

- `read_input` holds everything in memory. For big input read line by line: `std.io.FdLineReader` over `std.sys.Fs.open(path, .Read)?`, `std.io.StdinLineReader` for standard input, each with `next_line()?` until `.None`.
- Aligned columns: `rg 'column_widths|push_row|push_pad' std.sig`.
- Results go to stdout, everything said to a person goes to stderr.
- Build large output in one `std.bytes.Bytes` and write it once; every `write_out` is a system call.
- Save with `std.sys.Fs.write_atomic`, so a crash leaves the old file. Two processes that read, change and save the same file need `std.sys.Fs.with_lock`.
- `cli.complete(spec, shell)` writes completion scripts.

## Running other programs

```blood
/// `run` fails `Nonzero` when the program fails; `Process.run_status` answers instead.
pub fn sort_unique(path: str) -> Vec<str>
    needs { std.sys.Process }
    fails { std.sys.IoError, std.sys.Nonzero }
{
    let cmd = std.sys.Command {
        args: ["-u", path.clone()],
        timeout_ns: 10_000_000_000,
        ..std.sys.command("sort")
    }
    std.sys.Process.run(cmd)?.stdout.lines()
}

test "sort runs" {
    provide { std.sys.Host } {
        assert sort_unique("/dev/null")?.is_empty()
        let missing = try { sort_unique("/definitely/not/here")?; "sorted" } catch {
            std.sys.Nonzero { output } => if output.stderr.is_empty() { "silent" } else { "explained" },
            std.sys.IoError { .. } => "no sort",
        }
        assert missing == "explained"
    }
}
```

Pass each argument separately, without shell quoting. `std.sys.Process.run` waits for the child and captures output. For streaming, `std.sys.spawn_io` returns a live child. Manage its pipes and wait for it explicitly.
