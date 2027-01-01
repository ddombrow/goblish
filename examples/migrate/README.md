# Migrations for SQLite

Changes to a database that are Goblish scripts, so they can also change what's in the tables. On Blood's `bsqlite`, which is SQLite
written in Blood.

```sh
cd examples/migrate
./blood build --release migrate.main -o ~/.local/bin/migrate      # with a whole path, as this runs in a folder of its own
migrate check                       # compiles everything in the folder `migrations`, without a database
migrate status app.db               # what has been run, and what's new
migrate try app.db                  # runs what's new, and takes it all back
migrate up app.db                   # runs what's new
```

A migration is a file like `003_split_names.goblish`, and they're run in the order of their numbers:

```fsharp
let split name = match Str.split " " (Str.trim name) |> List.rev with
    | [only] -> (only, Null)
    | last :: first -> (first |> List.rev |> Str.join " ", Text last)
    | [] -> ("", Null)

let change row = match row with
    | [Int id, Text name] ->
        let (first, last) = split name
        if first = "" then failwith $"person {id} has no name"
        Db.exec "UPDATE people SET first = ?, last = ? WHERE id = ?" [Text first, last, Int id]
    | _ -> failwith "this isn't a person"

let up () =
    Db.exec "ALTER TABLE people ADD COLUMN first TEXT" []
    Db.exec "ALTER TABLE people ADD COLUMN last TEXT" []
    for row in Db.query "SELECT id, name FROM people" [] do change row
```

- **All of a migration stays, or nothing.** Each is one transaction, also with its changes to tables. If it fails, takes too long or
  the computer stops, the database is as it was before it, and those before it stay. `failwith` is for data that isn't as expected.
- **A mistake is found before the database is touched**, as all of them are compiled first. That's for the Goblish in them: whether
  there's such a table is only found out by `migrate try`.
- **`try` is the real thing**, with your data, and a rollback at the end. The database is locked for others for as long as it takes.
- **Values are never a part of the SQL.** They're `Null`, `Int`, `Real` or `Text`, and go where a `?` is. A `BLOB` can only be read
  with `hex(...)`.
- **What has been run can't change.** The table `goblish_migrations` has a hash of each file. If one is different by now, is gone, or is
  new but comes before one that has been run, nothing is run.
- **References are checked at the end**, with `PRAGMA foreign_key_check`. In between they can be broken, as when a table is made anew,
  and so `ON DELETE CASCADE` does nothing here.

`Db.exec` and `Db.query` take one statement, `Db.changed ()` says how many rows the last one has changed, and `Db.last_id ()` is the id of
the last new row. `COMMIT` and the like, `VACUUM` and most `PRAGMA`s can't be used. There's no way back except a new migration.

A query gives all its rows at once, and that has a limit, so large tables are read in parts: see `all` in
[`003_split_names.goblish`](migrations/003_split_names.goblish). That one takes 38 s for a million people, and `004_plain_phones.goblish` takes
17 s, with 28 MB of memory.
