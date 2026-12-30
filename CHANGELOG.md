# Changes

What's under a version is what its release says. Before 1.0, `0.X.0` can break scripts or hosts, and says how to change them
under "To change". `0.X.Y` only fixes things.

## 0.1.0

The first version, for Blood 0.0.25.

- `heme`: the language, and a `Host` to compile scripts and run them within limits for steps and memory.
- Instances, which keep what a script has worked out from one call to the next.
- Functions of the host, through a layer of `heme.Natives`, and effects, which scripts wait for.
- `Task`, for waiting for several things at once, and `heme_tasks`, which does that with Blood's tasks.
