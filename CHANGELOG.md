# Changes

What's under a version is what its release says. Before 1.0, `0.X.0` can break scripts or hosts, and says how to change them
under "To change". `0.X.Y` breaks nothing: it fixes things, or adds small ones.

## 0.7.0

For Blood 0.0.30. It also works with 0.0.28. On ARM, Blood now takes Clang 18 or newer, or Apple's Clang 17 or newer.

To change:
- A line between the column of a `match`, `if` or `fun` and that of what's in it was read as an argument for what the whole `match`
  gives. Nobody means that, so now it's a mistake:

  ```
  let f x =
      match x with
      | _ ->
          Some
        (x)        // this line isn't part of anything
  ```

  Indent such a line further to go on with the one above. To really call what the `match` gives, put brackets around the `match`.
  Lines that start with an operator, such as `|>`, mean what they did.

## 0.6.1

More editors, and fixes for them. Scripts and programs don't have to change.

Added:
- Setups for Helix and Neovim, in `editors`.

Fixed:
- In the tree-sitter grammar, something unfinished in brackets that are closed already, such as `(fun x ->)`, keeps its tree and colours.
  Its queries for indenting work in Helix.
- `goblish lsp` and `goblish check` no longer wait for ever if there's a named pipe called `x.goblish` in the folder.
- `goblish lsp` takes changes of parts of a text, finds what's next to `file://localhost/x` and `file:/x`, answers with the right `id` if
  `method` isn't a text, and says nothing more after `shutdown`.

## 0.6.0

This one is for editors. Scripts and programs don't have to change.

Added:
- `goblish lsp` is a language server, for mistakes while typing, types, definitions, uses, new names, what can come next, what a function
  takes, and the outline of a file.
- `goblish fmt` puts scripts in the usual form, and `goblish fmt --check` says which ones aren't. Editors can ask `goblish lsp` for it, and
  programs `goblish.syntax.format`.
- A tree-sitter grammar in `editors/tree-sitter-goblish`, with queries for colours and text objects.
- Extensions for VS Code and Zed, in `editors`. They aren't in the shops yet, so their READMEs say how to install them.
- `Calling.arrows` says if a function has effects, after which parameter.

## 0.5.0

Heme is now called Goblish, as there's another language called Heme, with the same file ending and command. Scripts mean the same as
before. What's below about 0.4.1 and earlier has the old name.

To change:
- In `package.blood`, the packages are `goblish`, `goblish_tasks` and `goblish_loop`, from `https://github.com/ddombrow/goblish.git`, and the
  path of the first is `lang`.
- In programs, `heme.` is `goblish.`, `heme_tasks.` is `goblish_tasks.`, and `heme_loop.` is `goblish_loop.`.
- Scripts end in `.goblish`, and the command is `goblish`.

Added:
- `goblish check` works for scripts that use what a program gives them, if there's a `goblish.api` next to them or in a folder above.
  A program writes that file with `Host.outline`, and `Host.from_outline` reads one.
- `goblish.Folder` answers what editors ask about scripts, also unfinished ones: what a name is, where it's defined and used, what can
  come next, what a function takes, and what has to change for a new name.

## 0.4.1

Added:
- `{ x, y }` in a pattern is short for `{ x = x, y = y }`, as in `let { x, y } = point`.
- `Map.of_list`, `Map.map` and maps from a program take less time and memory, above all if their keys are in order. Then they also take
  fewer steps. `Json.parse` takes less memory for large objects.

Changed:
- A map from a program whose keys aren't in order takes a few more steps, as looking at their order counts too.

## 0.4.0

To change:
- `Str.take`, `Str.drop` and `Str.slice` stop before a character that they'd cut in two, instead of failing. So `Str.take 1 "é"` is
  `""`, and a loop that takes a few bytes at a time has to look out for that.
- `Float.to_int` fails for a number that's too large for an `Int`, and for one that's none. It gave the closest `Int`, or 0.
- `Json.parse` gives an error for a number that's too large for a `Float`, such as `1e999`. It gave infinity.

Added:
- `max_bytes` is for what a call holds, and not for all it ever makes: when there's no more room, what isn't used any more goes. That
  counts as steps, so near its limit a call can take more of them. Calls that don't get there are as before.
- Lists and maps are changed in place in more cases: `x <- ...` with an `if`, a `match` or a block that ends in a change, short functions
  that change what they're given, and `List.fold` with a function that's written right there. That function's steps are now those of a loop.
- `RunError.callers` has the last calls that led to a failure, and `heme run` shows them.
- `\u00e9` and `\U0001F600` in text, as in F#.
- What a script gives gets to the program faster if there are many tuples or cases in it.

Fixed:
- Better hints for keys of a map that aren't `Str`, and for what's in a list.
- An instance lost some of its `max_bytes` for good each time something with effects was called without `begin`.
- What a native function gives can have the room that its arguments took.

## 0.3.0

Added:
- Text between `"""` can go over several lines, and nothing in it has to be escaped. `$"""` can have values in it.
- `List.set i x list` gives the list with another item `i`. An `i` that isn't in it is a failure.
- `x <- List.set i v x` and `m <- Map.set k v m` change what's there if nothing else has it, for a name made with `let mut`. Nothing about a
  script's results is different, but in a loop each change now takes as long for a long list as for a short one.

Fixed:
- When a script takes too long, the line is that of the loop it's in, and not the one before.

## 0.2.1

Fixed:
- A file can use a type of its own that's called like one of a file it imports.
- `Host.handle` takes `Key` and `House.Key` in any order, and `Key` in a script is then the first of them. It refuses names of the
  library's types, such as `Db.Int`, which made `Int` impossible to write.
- `heme.file_of` with `_` or letters other than A to Z in a name.
- Better hints for a handle that a script tries to make, and for a type from a file that isn't imported.

## 0.2.0

For Blood 0.0.28. It also works with 0.0.25.

To change:
- `function`, `fn`, `mutable`, `elif` and `import` can't be names any more.
- `heme.Value` has a new case `Handle`, so a `match` in Blood that lists all of them needs one more.

New in scripts:
- Several files: after `import Shapes`, `Shapes.x` is what `shapes.heme` defines. `heme run` and `heme check` look for it next to the
  script.
- `Json.parse`, `Json.write` and `Json.get`, with the type `Json`.
- `Debug.log "x" v` gives `v`, and whoever runs the script gets the line `x: ...`. `heme run` writes it to stderr. `Debug.show` gives
  any value as text, as it would be in a script.
- `[1..n]`, `a @ b`, `function | A -> ...`, and operators as functions, such as `List.fold (+) 0`, all as in F#.
- `fn x -> x` is the same as `fun x -> x`, `let mutable` as `let mut`, and `elif` as `else if`.
- `List.sum_by`, `count_by`, `group_by`, `distinct`, `reduce`, `scan`, `take_while`, `drop_while`, `pairwise` and `chunk`.
- `Float.sin`, `cos`, `atan2`, `pow`, `log`, `pi` and `format`.

New for hosts:
- `heme_loop`, a new package: thousands of calls that wait, on one thread, for programs with an event loop of their own.
- `Host.handle` adds a type for something of the host's, which scripts can pass on but not make or look into.
- `Host.compile_all` compiles a script with its other files, `heme.imports` says which it needs, and `RunError.file` where it failed.
- `Answer.logs` and `RunError.logs` have the lines of `Debug.log`.
- `Program.run` gives a `Run`: an instance without a copy of its program, for hosts that have very many of them.
- What `host.expect` says helps to understand a script, such as when a field is in several records.

Fixed:
- A `List.sort` that ran out of memory no longer leaves an `Instance` with less of it. The same for comparing deep values and
  `Bytes.to_str`.

## 0.1.1

- `heme_tasks.run` no longer hangs, or leaves places unused, when what's stopped had taken all of `max_at_once` and more was
  waiting for its turn.
- `heme_tasks` doesn't begin what was given up before its turn, such as by `Task.race`.
- A host can have a module `Core` along with `Task`.
- Clearer messages when a function can't be kept, and when a script needs a pure function where the host gives any.

## 0.1.0

The first version, for Blood 0.0.25.

- `heme`: the language, and a `Host` to compile scripts and run them within limits for steps and memory.
- Instances, which keep what a script has worked out from one call to the next.
- Functions of the host, through a layer of `heme.Natives`, and effects, which scripts wait for.
- `Task`, for waiting for several things at once, and `heme_tasks`, which does that with Blood's tasks.
