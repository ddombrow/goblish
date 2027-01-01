# Panels

A panel in the terminal that's a script, as plugins of an editor could be. It has state of its own, reacts to keys, and can have
programs run.

```sh
./blood build --release panel.main -o ~/.local/bin/panel      # with a whole path, as this runs in a folder of its own
cd some/project
panel ~/code/goblish/examples/panel/history.goblish                 # the files that git knows, and their history
panel ~/code/goblish/examples/panel/tests.goblish                   # what `blood test --json` says, failures first
panel ~/code/goblish/examples/panel/tests.goblish ./blood test --json
```

```fsharp
let finished result count = match result with
    | Ok (output: Output) -> (count + output.code, [])
    | Error why -> (count, [])

let on event count = match event with
    | Key "q" -> (count, [Close])
    | Key "r" -> (count, [Run ("make", ["test"], finished)])
    | Key _ -> (count + 1, [])
    | _ -> (count, [])

let view count = Text [Ui.line Strong $"{count}"]

let plugin (args: List<Str>) = Ui.panel { title = "Counter", start = (0, []), view = view, on = on }
```

- **The state can be anything.** `on` gets it with each event and gives the next one, and `view` says what it looks like. The host
  only gets functions, and the state is inside of them: see `made` in [`ui.goblish`](ui.goblish). So the host needs no type for it.
- **A script does nothing itself.** It gives a list of what it wants done. `Run` has a function for the output, which gets the
  state there is *by then*, so keys work while a program runs. With an effect instead, the script would wait, and so would you.
- **You're asked before a program is run** for the first time, by its name. The answer is for any arguments, so think twice about
  `sh`. It's forgotten when the panel is closed.
- **What goes wrong costs one event.** If a script fails, takes too long or wants too much memory, the panel stays as it was, and
  the bottom row says why. When the file changes it starts anew, unless there's something wrong with it.
- **What it can look like** is `Text`, `Pick` for a list, `Input` for a line that's typed, `Row` and `Column`. The host draws those,
  and nothing a script or program says can tell the terminal what to do. Lines that are too long are cut.

`src/panel.blood` runs a script without a terminal, and that's what most tests use. `src/jobs.blood` runs the programs, at most 4
at once, and stops them all when the panel closes.
