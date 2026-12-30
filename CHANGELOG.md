# Changes

What's under a version is what its release says. Before 1.0, `0.X.0` can break scripts or hosts, and says how to change them
under "To change". `0.X.Y` only fixes things.

## Next

For Blood 0.0.28.

- `heme_loop`, a new package: thousands of calls that wait, on one thread, for programs with an event loop of their own.
- What `host.expect` says about the parameters helps to understand a script, such as when a field is in several records.
- `Program.run` gives a `Run`: an instance without a copy of its program, for hosts that have very many of them.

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
