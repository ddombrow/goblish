# A Redis with scripts

A small Redis whose scripts are transactions, on Blood's `kv`. It speaks Redis's protocol, so `redis-cli` and other clients work.

```sh
cd examples/store
./blood run --release store.main                                    # port 6379, only from this computer
redis-cli -x SCRIPT.LOAD transfer < transfer.goblish
redis-cli SET account:ann 100
redis-cli CALL transfer ann bob 30                                  # 70 and 30
redis-cli CALL transfer ann bob 100                                 # ERR ann has only 70
```

```fsharp
let balance name = Store.get $"account:{name}" |> Option.bind Int.parse |> Option.default 0

let add name amount =
    let left = balance name + amount
    Store.set $"account:{name}" $"{left}"
    left

let run args = match args with
    | [from, to] ->
        let left = add from (-1)
        let _ = add to 1
        if left < 0 then Fail $"{from} has nothing" else Int left
    | _ -> Fail "FROM TO"
```

- **All of a script stays, or nothing.** If it gives a `Fail`, breaks, takes too long or wants too much, everything it has changed
  is taken back. That's why the one above can look at what's left at the end. Redis keeps what a Lua script did before it failed.
- **Nothing comes in between.** There's one thread, and a script can't wait for anything: `Store.get`, `set`, `delete`, `scan` and
  `now` are all there is, and each is answered at once. So a script that's slow holds up everybody, and can take 5 million steps.
- **An answer means that it's on the disk.** What many clients send at the same time is written together. If the computer stops in
  the middle of that, each script is there completely or not at all.
- **Scripts are checked when they're loaded**, and one with a mistake doesn't take the place of the old one. They're kept in the
  store. `run` has to be a `List<Str> => Reply`: see [`reply.goblish`](reply.goblish).
- **For a script everything is text.** Clients can store any bytes, but a script that reads some that aren't UTF-8 fails.

The commands are `PING`, `GET`, `SET key value`, `DEL`, `EXISTS`, `INCR`, `SCAN cursor [MATCH pattern] [COUNT count]`,
`SCRIPT.LOAD name source` and `CALL name [argument]...`. There are no passwords, no times when keys end, and only version 2 of the
protocol.

[`limit.goblish`](limit.goblish) allows something so many times in so long, and [`richest.goblish`](richest.goblish) looks through many keys.

On one computer, with 100 commands sent at once: a million calls a second of a script that does nothing, 57,000 of `transfer`, and
91,000 `SET`s. A single `SET` takes 1 ms, and that's the disk. A `Store.get` in a script takes 0.6 µs, and half of that is for
leaving the script and coming back.
