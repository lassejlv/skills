# HTTP servers, clients and SQL

Start from [examples/links](../examples/links): a JSON API on SQLite with a typed router and client, migrations, clean shutdown, and tests that open no socket.

| File | Holds |
|---|---|
| `api.blood` | the contract: types, `ApiError` with its status codes, the `@derive(http.Api)` service |
| `auth.blood` | `layer WriteToken`: reading is open, writing takes `LINKS_TOKEN` |
| `store.blood` | migrations and `layer LinksInSql: Links`, which knows `sql.Db` and not SQLite |
| `main.blood` | settings from the environment, `sql.sqlite.Open`, listening, draining on SIGTERM |
| `links_tests.blood` | the router and the generated client over `sql.sqlite.Memory` |

Copy the manifest and lockfile together. Review the [capabilities and grants](packages.md#permissions) before adding the dependencies to an existing app.

## Routes

`@derive(http.Api)` on a service `T` writes `T.App` (the router), `T.Client` (a typed client), `T.Url` (links) and `T.contract().openapi()`.

```blood
@derive(std.Json, Eq, Show)
pub struct Note { id: u64, text: str }

@derive(std.Json)
pub struct NewNote { text: str }

@derive(Copy, Eq, Show)
pub enum NoteError { NotFound, Empty }

impl http.Status for NoteError {
    fn status(e: Self) -> u16 {
        match e { .NotFound => 404, .Empty => 400 }
    }
}

@derive(http.Api)
@http.api(prefix: "/notes")
pub service Notes {
    @http.get(path: "/{id}")
    fn get(id: u64) -> Note fails { NoteError }

    @http.get(path: "/")
    @http.query_params(q, limit)
    fn search(q: Option<str>, limit: Option<u64>) -> Vec<Note>

    @http.post(path: "/", status: 201)
    @http.headers(author: "X-Author")
    fn create(author: str, input: NewNote) -> Note fails { NoteError }
}

/// Answers from nothing, to show the shape. A real one needs `sql.Db`.
layer NotesFixed: Notes {
    fn get(id: u64) -> Note fails { NoteError } {
        if id == 0 { fail .NotFound }
        Note { id, text: "note $id" }
    }
    fn search(q: Option<str>, limit: Option<u64>) -> Vec<Note> {
        [Note { id: limit ?? 10, text: (q ?? "all").clone() }]
    }
    fn create(author: str, input: NewNote) -> Note fails { NoteError } {
        if input.text.is_empty() { fail .Empty }
        Note { id: 1, text: "$author: ${input.text}" }
    }
}

test "routes" {
    provide { NotesFixed, Notes.App, http.Exchange.FromApp } {
        let srv = http.TestServer.new()?
        assert srv.get("/notes/7").json<Note>()? == Note { id: 7, text: "note 7" }
        assert srv.get("/notes/0").status == 404
        assert srv.get("/notes/abc").status == 404
        assert srv.get("/notes?q=tea&limit=3").json<Vec<Note>>()?[0] == Note { id: 3, text: "tea" }

        let post = http.TestReq.post("/notes").header("Content-Type", "application/json").body_text("{\"text\":\"hi\"}")
        assert srv.call(post.header("X-Author", "ada")).json<Note>()?.text == "ada: hi"
    }
}
```

A path of `"/"` under a prefix is `/notes` without a slash at the end; `/notes/` is a 404.

What a handler returns decides the answer:

| Handler | Client sees |
|---|---|
| a value | 200, or the route's `status:`, as JSON |
| `()` | 204 |
| `fail NoteError.X` | its status, as `application/problem+json` |
| `http.With<T>` | your status and headers, as `follow` does in `store.blood` for a redirect |
| `http.Response` | exactly that: HTML, text, bytes |
| (body is not valid JSON for the type) | 422, before your code runs |
| (path value does not parse) | 404, before your code runs |
| (query value does not parse) | 400, before your code runs |

The error answer carries the status and nothing about the variant: two reasons that share 400 look the same to the client. When it must know why, give the reasons different statuses, or return an `http.Response.error_json(400, "bad_range", "from is after to")`.

HTML comes from an `http.HtmlBuf`. `.elem`, `.text` and `.attr` escape; `.raw` does not.

```blood
@derive(http.Api)
pub service Pages {
    @http.get(path: "/")
    fn home() -> http.Response
}

layer PagesLive: Pages {
    fn home() -> http.Response {
        let b = http.HtmlBuf.new()
        b.raw("<!doctype html><title>Rooms</title><ul>")
        for name in ["Fjord", "<b>Bay</b>"] { b.elem("li", [], name) }
        b.raw("</ul>")
        http.Response.html(200, http.HtmlBuf.finish(move b))
    }
}

test "names cannot add markup" {
    provide { PagesLive, Pages.App, http.Exchange.FromApp } {
        let page = http.TestServer.new()?.get("/")
        assert page.status == 200
        assert page.body_text()?.contains("<li>&lt;b&gt;Bay&lt;/b&gt;</li>")
    }
}
```

## Checks before every handler

Middleware is a layer that answers `http.Exchange` and needs `http.Exchange`; `..` passes on the operations it leaves alone. `check_head` runs before the body is read, `on_send` can add headers to every answer. `WriteToken` in [auth.blood](../examples/links/auth.blood) is the usual case; to protect reading as well, drop its `is_read`.

```blood
layer NoSniff: http.Exchange needs { http.Exchange } {
    fn on_send(meta: http.RequestMeta, mut head: http.ResponseHead) {
        let status = head.status
        // `with_header` takes the head, so a refused header leaves only the status to rebuild from.
        let next = try http.ResponseHead.with_header(move head, "X-Content-Type-Options", "nosniff")
        head = if move next is .Ok(h) { h } else { http.ResponseHead.new(status) }
        http.Exchange.on_send(meta, mut head)
    }
    ..
}

test "every answer carries the header" {
    provide { NotesFixed, Notes.App, http.Exchange.FromApp, NoSniff } {
        let srv = http.TestServer.new()?
        assert srv.get("/notes/7").header("X-Content-Type-Options") == .Some("nosniff")
        assert srv.get("/nowhere").header("X-Content-Type-Options") == .Some("nosniff")
    }
}
```

An `App` becomes an `Exchange` with `http.Exchange.FromApp`, and is served with `http.BoundServer.bind(..)` and `run_on_signals`. That needs four services most apps leave empty: provide `http.Ticker.None`, `http.SseHub.None`, `http.WorkerLane.None` and `http.PipeLane.None`, as [main.blood](../examples/links/main.blood) does. Several wrapping layers named without arguments stack in an order of the compiler's choosing, so nest the `provide`s when the order matters.

## Calling other services

Depend on `http.Client`. `http.Client.Host` in `main` is the real one with everything it needs; tests use the stub.

```blood
@derive(std.Json)
struct Repo { stargazers_count: u64 }

pub fn stars(base: str, repo: str) -> u64
    needs { http.Client }
    fails { http.ClientError, http.InvalidHeader }
{
    let req = http.ClientRequest.get("$base/repos/$repo").with_header("User-Agent", "stars/1")?
    http.Client.execute(req)?.filter_status_ok()?.json<Repo>()?.stargazers_count
}

test "reads the count, and reports a 404" {
    provide { http.Client.Stub(http.ClientStubConfig.empty()) } {
        http.ClientStubCtrl.on_get("/repos/a/b", 200, "{\"stargazers_count\":42}")
        assert stars("https://api.test", "a/b")? == 42

        http.ClientStubCtrl.on_get("/repos/a/gone", 404, "{}")
        let gone = try { stars("https://api.test", "a/gone")? } catch {
            http.ClientError.Response { status, .. } => status.to_u64(),
            _ => 0,
        }
        assert gone == 404
    }
}
```

`execute` accepts any status; `filter_status_ok` turns the rest into `ClientError.Response`. The client refuses plain `http://` and private addresses unless its `ClientReactorConfig` allows them. Retries, redirects, base URL and bearer token are layers: `http.Client.Retry`, `.Redirects`, `.BaseUrl`, `.Bearer`.

## SQL

`sql"..."` binds every `$name` and `${expr}` as a parameter, so it is safe with user input. Building the text with an ordinary string is not.

```blood
@derive(sql.Row, Eq, Show)
struct Account { id: i64, owner: str, cents: i64 }

enum TransferError { TooPoor, Store(sql.Error) }

/// Both updates or neither: a failure inside the block rolls back.
pub fn transfer(from: i64, to: i64, cents: i64) needs { sql.Db } fails { sql.Error } {
    sql.tx_write { mut tx =>
        let _ = tx.exec(sql"UPDATE accounts SET cents = cents - $cents WHERE id = $from")?
        let _ = tx.exec(sql"UPDATE accounts SET cents = cents + $cents WHERE id = $to")?
    }?
}

test "money moves whole or not at all" {
    provide { std.sys.Clock.Fixed, sql.sqlite.Memory } {
        sql.exec_script("CREATE TABLE accounts(id INTEGER PRIMARY KEY, owner TEXT NOT NULL, cents INTEGER NOT NULL CHECK (cents >= 0))")?
        let _ = sql"INSERT INTO accounts(owner, cents) VALUES ('ada', 100), ('bo', 0)".exec()?
        transfer(1, 2, 60)?
        assert (try transfer(1, 2, 60)) is .Err(sql.Error.Constraint)

        let rows = sql"SELECT id, owner, cents FROM accounts ORDER BY id".query_as<Account>()?
        assert rows[0].cents == 40 && rows[1].cents == 60

        let name = "x' OR 1=1 --"
        assert sql"SELECT id, owner, cents FROM accounts WHERE owner = $name".query_opt<Account>()? is .None
    }
}
```

- `tx_write` takes the write lock before it reads, so a check followed by an insert in one block is safe against another request doing the same. Inside it use `tx.scalar_opt<T>(sql"..")`, `tx.returning_one<T>(sql"..")` and `tx.exec(sql"..")`. Give the refusal its own small enum, `fail` it in the block, and map it outside.
- `query_as` answers a `Vec`, `query_opt` an `Option`, `query_one` fails on none, `scalar<T>` reads one value, `exec` counts changed rows. A write with `RETURNING` uses `returning_one` or `returning_opt`.
- `sql.migrate(MIGRATIONS)` applies what is missing and refuses an edited migration. Add new ones; leave old ones alone.
- `sql.sqlite.Memory` needs a clock. Use `std.sys.Clock.Fixed` for timeless tests or `std.sys.Clock.Test` to advance time. For file-backed SQLite, a custom `Fs` layer must report real file IDs and link counts. The default `Stat.nlink` of zero can cause writable opens to fail with `Io`.
- SQLite here is `bsqlite`, a reimplementation: no `WITH RECURSIVE`, no `RIGHT`/`FULL` joins, limited full-text search. PostgreSQL is `sql.pg`, which this skill has not been tested against.

## Before it faces the internet

- **TLS is unaudited.** Listen on plain HTTP and let Caddy, nginx or a load balancer hold the certificate. The HTTPS *client* uses the same code: keep real secrets out of it, or call through a local proxy.
- The default address is loopback. In a container, or behind a proxy on another machine, `links` takes `HOST=0.0.0.0`.
- Handlers run one at a time on the server's thread, so a slow one holds up everybody. Keep them short and give outgoing calls a timeout.
- Bodies over 1 MiB get 413. Change it with `http.ServerConfig { config: http.Config { max_body: .. }, .. }`.
- There is no static file serving ([#574](https://github.com/anomalyco/blood/issues/574)) and no IPv6 listener ([#573](https://github.com/anomalyco/blood/issues/573)) yet; let the proxy do both.
