# Goblish

A small scripting language to embed in any [Blood](https://github.com/anomalyco/blood) program. It looks like F# scripts:

```fsharp
type Shape =
    | Circle of Float
    | Box of Float * Float

let area shape =
    match shape with
    | Circle r -> 3.14159 * r * r
    | Box (w, h) -> w * h

let total shapes = shapes |> List.map area |> List.sum
```

- **Checked before it runs.** Types are found out, not written down, and `match` has to think of every case. A mistake gets an error with its line and column.
- **Harmless.** A script can only work something out. It has no files, network, clock or randomness, and can't change anything outside of it.
- **Bounded.** Every call has a limit for steps and for memory. A script that never ends is a failure like any other. Only what a script still uses counts as memory: when a call has no more room, what it doesn't need any more goes.
- **Small.** All of it is Blood, with no C and no dependencies other than Blood's `std`.

## Pin a version

Up to 0.4.1 this was called Heme. [CHANGELOG.md](CHANGELOG.md) says what to change.

In `package.blood` of a program, or with `blood pkg add github:ddombrow/goblish@v0.7.0 --path lang`:

```blood
deps: [
    Dep { name: "goblish", source: .Git { url: "https://github.com/ddombrow/goblish.git", tag: "v0.7.0", path: "lang" }, caps: [] }
    // Only for scripts that wait for several things at once
    Dep { name: "goblish_tasks", source: .Git { url: "https://github.com/ddombrow/goblish.git", tag: "v0.7.0", path: "tasks" }, caps: [.Clock, .Scheduler] }
    // Only for programs with an event loop of their own
    Dep { name: "goblish_loop", source: .Git { url: "https://github.com/ddombrow/goblish.git", tag: "v0.7.0", path: "loop" }, caps: [] }
]
```

Then `blood pkg lock` writes the commit and a hash of it to `package.lock`. To go to another version, change `tag` and do that
again. `caps: []` means that Goblish itself can't reach anything. [CHANGELOG.md](CHANGELOG.md) says what's in each version, which
Blood it's for, and what to change.

## In a program

```blood
pub fn main() needs { goblish.Natives, std.sys.Stdio } fails { std.sys.IoError } {
    let host = goblish.Host.new()
    let src = "let greet name = \"Hello, \" + name + \"!\""
    let program = match host.compile(src) {
        .Ok(p) => p.clone()
        .Err(problems) => { std.sys.Stdio.eprintln(problems[0].render("greet.goblish", src)); return }
    }
    let answer = program.call("greet", [.Str("Ada")], goblish.Limits {}) catch { e => { std.sys.Stdio.eprintln(e.fault.message); return } }
    std.sys.Stdio.write_out("${answer.text() ?? ""}\n")?
}
```

What a host can do besides:

| | |
|---|---|
| `host.module("Shop", src)` | Types and functions for all scripts, written in Goblish |
| `host.native("Shop.matches", "Str -> Str -> Bool")` | A function for all scripts, written in Blood: see below |
| `host.effect("Http.get", "Str => Str")` | A function that scripts wait for: see "Effects" |
| `host.expect("discount", "Order -> Int")` | What every script has to define. One that doesn't isn't compiled |
| `host.driver(src)` | What's called instead of the script itself, in Goblish. It can use what can't leave a script, such as a list of functions |
| `program.answer(...)` | Like `call`, and says what it took |
| `program.start(limits)` | An `Instance`, which keeps things from one call to the next |

What `host.native` promises is done by a layer of `goblish.Natives`, which `main` provides:

```blood
layer Shop: goblish.Natives {
    fn call(name: str, args: [goblish.Value]) -> Result<goblish.Value, str> {
        match name {
            "Shop.matches" => .Ok(.Bool(args[0].text() == args[1].text()))
            _ => .Err("there's no `$name`")
        }
    }
}
```

So functions between `main` and a call of a script say `needs { goblish.Natives }`. A program without such functions provides
nothing, and a test `goblish.Natives.None`. A program that has some and forgets its layer still builds: its scripts then fail
with "nothing provides `goblish.Natives`" when they call one.

### Effects

Some things take time, such as a request. A host says which there are, with `=>` for their last arrow:

```blood
host.effect("Http.get", "Str => Result<Str, Str>")?
```

Scripts call them like any function, and wait there:

```fsharp
let title url = match Http.get url with Ok page -> Str.take 20 page | Error _ -> "?"
let titles urls = List.map title urls
```

Nothing has to be marked. Goblish finds out that `titles` has effects, and that `List.map` only has them if its function does.
Values at the top of a script and conditions after `when` can't have any. In a type that's written down, `->` is for pure
functions and `=>` for those that may have effects: `type Command = { name: Str, run: Str => Unit }`. The same goes for
`host.expect`, so a host can demand a pure function. Only for a parameter, as in `(f: Int -> Str)`, does `->` allow both.

An `Instance` runs such a function until it has to wait, and the host decides how to do what's asked:

```blood
let step = one.begin("titles", [urls])?
while step is .Asks { new, .. } { step = one.resume(new[0].id, fetch(new[0].args))? }
// Now it's .Done(answer)
```

- `begin_keep` keeps what it gives, like `keep`. `cancel` gives up. `call` and `keep` refuse a function that has to wait.
- While a call waits, what's kept can be read, but nothing else can be called.
- `max_steps` is for the whole call. How long the host takes isn't counted.
- If a call fails or is cancelled, what's kept is as it was. What the host has already done stays done.
- `.Err` for `resume` ends the call. What a script should handle itself is a `Result` in the type.

### Several things at once

With `host.tasks()`, scripts have the module `Task`:

```fsharp
let load id = Task.both (fun () -> Http.get $"/users/{id}") (fun () -> Http.get $"/posts/{id}")
let all ids = Task.map 8 load ids                              // at most 8 at a time, in the order of `ids`
let quick url = Task.timeout 500 (fun () -> Http.get url)      // `None` after 500 milliseconds
```

| | |
|---|---|
| `Task.both : (Unit => 'a) -> (Unit => 'b) => 'a * 'b` | Both |
| `Task.all : List<Unit => 'a> => List<'a>` | All, in order |
| `Task.try_all : List<Unit => Result<'a, 'e>> => Result<List<'a>, 'e>` | The same, but the first `Error` stops the others |
| `Task.map : Int -> ('a => 'b) -> List<'a> => List<'b>` | At most that many at a time |
| `Task.race : List<Unit => 'a> => 'a` | The first one that's done stops the others |
| `Task.timeout : Int -> (Unit => 'a) => Option<'a>` | Stops it after so many milliseconds |
| `Task.sleep : Int => Unit` | Waits so many milliseconds |

Nothing goes on by itself: what these begin is over when they are. Only waiting is done at the same time. The script itself runs
on one thread, each function until it waits, so the same answers in the same order always give the same. All of it shares the
limits of the call, and a failure anywhere ends it.

The package `goblish_tasks`, in [`tasks`](tasks), does what's asked with Blood's tasks. The host says how in a layer:

```blood
pub layer Web: goblish_tasks.Effects needs { std.tasks.Tasks } {
    fn perform(name: str, args: [goblish.Value]) -> Result<goblish.Value, str> { ... }
}

provide { goblish.Natives.None, std.sys.Host, std.tasks.PoolTasks, Web } {
    let answer = goblish_tasks.run(mut one, "all", [ids], 16)?    // at most 16 requests at once, whatever the script says
}
```

- `perform` is called from many tasks at once. What nobody waits for any more is cancelled, which ends `std.tasks.sleep` and
  what waits for a socket. If it doesn't notice, `run` waits for it at its end.
- If the scope around `run` is cancelled, so is the call. `run_keep` keeps what it gives.
- With `std.tasks.Tasks.Deterministic` and `std.tasks.SimClock`, a test of a host doesn't have to wait for real.
- Without the package, `.Asks` has what's `new`, and the ids of what's `gone`: asked before, but not needed any more. After a
  `resume` there can be nothing new. `Task.sleep` is asked for like any other effect.

### Thousands of calls

`goblish_tasks` has a thread for each thing that's waited for. A server or a game has a loop of its own, and can keep many
thousands of calls on one thread with the package `goblish_loop`, in [`loop`](loop). It does no input or output, and no waiting:

```blood
let calls = goblish_loop.Calls.new(goblish_loop.Room { calls: 10000 })
let page = calls.add(program)                                                  // all of its calls share it
let call = calls.start(tag, page, "handle", [request], limits, now)            // `None` if there's no room
for e in calls.turn(now) {
    match e {
        .Ask { call, id, name, args } => ...         // sooner or later: calls.finish(call, id, .Ok(value), now)
        .Gone { call, id } => ...                    // nobody waits for that any more
        .Done { tag, answer, .. } => ...
    }
}
let wait_until = calls.next_deadline()               // for `Task.sleep`, which it counts itself
```

A small script that waits takes some 5 KB. One that works holds up the others, so give it few `max_steps`.
[`examples/server`](examples/server) is a web server made like that.

### In many tasks

A `Program` doesn't change and can be used by many of Blood's tasks at once, such as with `std.tasks.par_map`. An `Instance`
belongs to one task at a time, and gets to another through a `std.sync.Channel`.

### Keeping state

Every `program.call` starts from nothing. An instance works out its top-level values once, and can keep what a call gives:

```blood
let one = program.start(goblish.Limits {})?
one.keep("state", "start", [])?                             // what `start` is, kept as `state`
one.keep("state", "tick", [.Int(5), .Kept("state")])?       // what `tick` gives for that, in its place
let shown = one.call("show", [.Kept("state")])?             // only this is converted
```

What's kept can be of any size. A function can be kept in a record or union whose definition says the function's type, but not
in a list, a tuple or by itself. The type has to be fixed, so say what it is with `host.expect`:
a script's own `let tick n list = List.push n list` works for lists of anything, and nothing says which. It never changes:
`keep` replaces it, and if the call fails, it stays as it was. `max_bytes` is for all of an instance, and `max_steps` for each call. What's kept can be about half of `max_bytes`: what grows is moved to a larger place, and for that moment there has to be room for both. Instances share nothing.

## Without one

```sh
tools/get-blood.sh                                 # the Blood compiler for this project, once
./blood build goblish_cli.main --release -o goblish
./goblish run examples/tour.goblish                      # `main` gets the arguments, and stdin if it wants it
./goblish check examples/tour.goblish
```

### Scripts that use what a program gives them

`goblish check` finds out what that is from a file `goblish.api`, next to the scripts or in a folder above them:

```
type Db.Connection
Db.name : Db.Connection -> Str
Http.get : Str => Result<Str, Str>
expect main : List<Str> -> Str
module Ui
    type Look = Plain | Loud
```

`host.outline()` gives this text, so the program can write it, or a test can make sure that it's still right. The examples do the
latter. Files that others import, and those that are modules of the host, don't have to define what's expected.

### The usual form

`goblish fmt` puts scripts in the usual form, and says which ones weren't. With `--check` it changes nothing, and fails if there are any.

```sh
./goblish fmt examples/*.goblish
```

It settles blanks, indents by 4, leaves at most one empty line, and lines up comments after code on lines below each other. Where lines end
is up to you, however long they are. A script with a mistake in it stays as it is. The result is checked to be the same script before it's
written. There's nothing to set.

### In an editor

`goblish lsp` is a language server. An editor that has it for `.goblish` files shows mistakes while you type, types and comments of what's
under the cursor, and what can come next or what a function takes. It goes to definitions, finds uses, gives things another name in all
scripts of a folder, and formats as `goblish fmt` does. It uses `goblish.api` as `goblish check` does, and files that are open count as they are in the editor.

It wants the whole text at each change, counts columns in UTF-8 or UTF-16, and needs no settings.

There are extensions for [VS Code](editors/vscode) and [Zed](editors/zed), and setups for [Helix](editors/helix) and
[Neovim](editors/neovim), which start it.
[`editors/tree-sitter-goblish`](editors/tree-sitter-goblish) is a grammar for tree-sitter, with queries for colours and text objects.

## Examples

[`examples/tour.goblish`](examples/tour.goblish) is the language on one page. The others are programs with scripts:

| | What scripts do there | Run it |
|---|---|---|
| [`hello`](examples/hello) | The least it takes | `./blood run hello.main` |
| [`config`](examples/config) | Settings with conditions and lists, checked before the program starts | `./blood run config.main` |
| [`rules`](examples/rules) | Rules from people who don't know each other. One never ends and one wants all the memory, and the others don't notice | `./blood run rules.main` |
| [`game`](examples/game) | Decide for creatures at every step, and remember things from one to the next | `./blood run game.main` |
| [`filter`](examples/filter) | Turn one table into another, also a large one | `./blood run filter.main -- examples/filter/slow.goblish < examples/filter/log.csv` |
| [`web`](examples/web) | Answer the requests to a web server | `cd examples/web && ./blood run web.main` |
| [`server`](examples/server) | Answer requests by loading other pages, waiting, and with a cache: a small OpenResty | `cd examples/server && ./blood run server.main` |
| [`panel`](examples/panel) | Panels in the terminal with state of their own, such as a test runner. They have programs run, and you're asked first | [Build it first](examples/panel/README.md), as it's for the folder you're in |
| [`store`](examples/store) | Change a small Redis, each as one transaction: if a script fails, nothing of it stays | `cd examples/store && ./blood run --release store.main` |
| [`migrate`](examples/migrate) | Change the tables and the data of an SQLite database, each as one transaction, after a trial run | [Build it first](examples/migrate/README.md), as it's for your own folder |
| [`play`](examples/play) | Are whole games, falling blocks and pushing crates, in a window that knows none of them | [Build it first](examples/play/README.md), as windows need some packages |
| [`tasks`](examples/tasks) | Load pages one by one, at the same time, and with a timeout | `./blood run tasks.main` |
| [`exercism`](examples/exercism) | 39 exercises from [Exercism](https://github.com/exercism/fsharp)'s F# track, with their tests | `./blood test -k exercism` |
| [`goblin`](examples/goblin) | Commands for a text editor. Only the scripts: the program is goblin | `./blood test -k goblin` |

`web` and `server` need Blood's `http` package, `store` needs `kv`, `migrate` needs `bsqlite` and `play` needs `ui`, so they have a script of their own for `blood`, which downloads that the first time.

## Several files

A file is a module for the others: after `import UserPages`, what `user_pages.goblish` defines is `UserPages.x`. `goblish run` and
`goblish check` look for these files next to the script.

```fsharp
// shapes.goblish
type Shape = | Dot | Circle of Float
let area s = match s with Dot -> 0.0 | Circle r -> r * r * Float.pi

// main.goblish
import Shapes

let main args = Float.format 2 (Shapes.area (Circle 2.0))
```

Types, cases and fields can also be used without the `Shapes.`. A file only sees those it imports itself, so it always means the
same, whatever else there is. Files can't import each other in a circle. What Goblish and the host have, such as `List`, is always there
and isn't imported. An import is a name and not a path, so where files are is up to the host, and not up to a script.

A program gives them to `host.compile_all([("Shapes", shapes)], main)`, and only those that are imported are compiled. It can find
out with `goblish.imports(src)` which modules a script imports, and with `goblish.file_of(module)` what their files are called. A `Problem` says
in which file it is, and so does `RunError.file`. `RunError.callers` has the last calls that led to a failure, each with its file.

## Handles

Some things only the host can have, such as a connection. A script gets a handle for one, which it can pass on, keep and compare:

```blood
host.handle("Upstream")?
host.effect("Http.get", "Upstream -> Str => Result<Str, Str>")?
// and when a script is called
program.call("handle", [.Handle { kind: "Upstream", id: 7 }], limits)?
```

- A script can't make a handle, see its number or turn it into text, so it can only use what it was given. `Debug.show` has `<Upstream>`.
- The host says what the numbers mean. In a layer or an effect, `args[0].handle("Upstream")` is the number, and `None` for another kind.
- The host isn't told when a script lets go of a handle, so it's the host that decides how long one is good.
- What a function without effects says about a handle should never change. What can change is read with an effect.

[`examples/server`](examples/server) has its upstreams as handles.

## JSON

```fsharp
let name (page: Str) =
    match Json.parse page with
    | Error why -> $"no JSON: {why}"                      // "there should be a value, at byte 12"
    | Ok j ->
        match Json.get "name" j with
        | Some (Json.Text s) -> s
        | _ -> "nobody"
let answer n = Json.write (Json.Object (Map.of_list [("count", Json.Number (Int.to_float n))]))
```

The cases are `Json.Null`, `Bool`, `Number`, `Text`, `List` and `Object`, always with `Json.` before them. All numbers are `Float`s,
so whole ones are only exact up to 2^53: larger ids should be sent as text. Parsing counts for the limits like anything else, and
stops at a depth of 200. A number that's too large for a `Float` is an error.

## Finding mistakes

`Debug.log "total" x` gives `x`, and the line `total: ...` to whoever runs the script: `goblish run` writes it to stderr, and a
program finds it in `Answer.logs`, or in `RunError.logs` if the call fails. It works with values of any type:

```fsharp
let sum = orders |> Debug.log "orders" |> List.sum_by (fun o -> o.price)
// orders: [{ name = "tea", price = 3 }, { name = "cup", price = 9 }]
```

These lines are memory of the call, so a script can't fill up a log without limits. `Debug.show x` gives the text itself.

## Good to know

- With `program.call`, values at the top level are worked out again in every call that uses them. In an instance that happens once, and the first call that uses one pays for it.
- Lists and maps never change, but `x <- List.set i v x` and `m <- Map.set k v m` don't make a new one if nothing else has the old
  one. So in a loop they're fast for any size. Once `x` is put somewhere, given back or looped over, the next change makes a copy. Functions that
  only look at it, such as `let at i list = List.get i list`, don't count. This is for names made with `let mut` and for what a
  `List.fold` collects, if its function is written right there, but not for fields of records.
- Numbers don't become others by themselves, and an `Int` that gets too large is a failure.
- `a + b` of unknown types is for `Int`s. Say `(a: Float)` or `(a: Str)` for others.
- Not in the language: classes, exceptions to catch, operators of your own, type classes, macros, and input or output.

### If you know F# or OCaml

Much is the same as in F#. This isn't:

| | |
|---|---|
| `[1, 2, 3]` and `{ x = 1, y = 2 }` | With `,` and not `;`, or each on its own line. `[1..3]` is as in F# |
| `let { x, y } = point` | Short for `{ x = x, y = y }`, in every pattern. Making a record needs all of it |
| `let mut x = 1` | `let mutable x = 1` is the same thing. Unlike in F#, a function inside can't use `x` |
| `fun x -> x` | `fn x -> x` is the same thing. `fun \| A -> 1 \| B -> 2` works like `function` |
| `else if` | `elif` is the same thing |
| `import Shapes` | For `#load "shapes.fsx"`. There's no `open`: functions always need the `Shapes.` |
| `let x = 1` | Always on a line of its own: there's no `let … in` |
| `List<Int>`, `Str`, `List.sort_by` | Types start with a capital letter, and other names are in snake case |
| `Str.len "é"` is 2 | Lengths and places in a `Str` are in bytes. `Str.take`, `drop` and `slice` never cut a character in two: they stop before it. `Str.split ""` gives the characters |
| `Map<Str, 'a>` | The keys of a map are always `Str` |
| `"a` | Text ends on its line, unless it's between `"""`, which works as in F#. Line ends in there are always `\n` |
| `'a'` is 97 | There's no type for a character |
| `9223372036854775807 + 1` is a failure | An `Int` has 64 bits and never wraps around. So is `Float.to_int` of a number that's too large, or none |
| `List.reduce` gives an `Option` | So does everything else that can have no answer, such as `List.find` and `Map.get` |
| `a = b`, `a < b` | `=` is for everything without a function in it, and `<` only for `Int`, `Float` and `Str` |
| `match` | Leaving out a case is an error, and so is a result that nothing is done with |
| `Str => Str` | A function with effects: see "Effects" |

There's no `>>`, `<|`, `sprintf`, `as` in patterns, list comprehension, active pattern or computation expression.

## Working on it

`tools/check.sh` does all of this: `./blood check`, `./blood test`, `./blood lint`, and the same for the examples with packages of
Blood's: `web`, `server`, `panel`, `store`, `migrate` and `play`.

For a new version, write its part of `CHANGELOG.md` and run `tools/release.sh 0.2.0`. That tries everything and pushes a tag,
and GitHub makes the release after trying it as a project that pins it. A version doesn't change after that.

## License

[MIT](LICENSE), like Blood.
