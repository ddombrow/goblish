# A small OpenResty

Each file in `routes` answers what's below its name: `routes/users.goblish` is for `/users` and `/users/1`, and `index.goblish` for
`/`. A script gets a request and gives a response, and in between it can wait. Nothing else is held up by that.

```sh
./blood run server.main -- 8080 users=http://127.0.0.1:9000
curl 'http://localhost:8080/both?one=/slow&two=/hello'
```

```fsharp
// routes/profile.goblish
let handle request =
    let id = Map.get "id" request.query |> Option.default "1"
    match Cache.get $"profile {id}" with
    | Some page -> Web.text page
    | None ->
        match Task.timeout 500 (fun () -> Http.get request.upstreams.users $"/users/{id}") with
        | Some (Ok answer) ->
            Cache.set 5000 $"profile {id}" answer.body
            Web.text answer.body
        | Some (Error why) -> Web.error 502 why
        | None -> Web.error 504 "users takes too long"
```

- `Http.get upstream path` and `Http.post upstream path body`. Upstreams are named when the server is started, and are fields of
  `request.upstreams`. A script can't make one, so it can't reach anything else. `self` is the server itself.
- `Cache.get key`, `Cache.set ms key text`, and `Cache.add ms key text`, which says whether it was put there: at most one of
  the requests that come at the same time gets `true`. The cache is for all requests.
- `Log.info text`, and `Task` with all it has, such as `Task.both` and `Task.sleep`.
- What `web.goblish` has can be used as `Web.x`.

When a file changes, the next request gets the new script, and those that have begun go on with the old one. If there's
something wrong with it, the server says what, and the old one stays.

## What to expect

Measured on a computer with 12 threads, with the client on it as well:

- 10,000 requests that each wait for a second are all answered after 1.2 seconds. The server has 7 threads, however many
  requests there are, and each that waits takes some 6.5 KB.
- 103,000 requests per second for `hello`. [`web`](../web), whose scripts can't wait, does 136,000.
- 4,000 requests that each load a page that takes a second are answered after 1.0 to 2.4 seconds. That needs a connection for
  each, but no thread. `loads` in the settings says how many there can be, and more wait for their turn.

## What it can't do

- **Notice everyone who leaves.** A connection that's reset ends its request at once. One that's only closed on the other side
  can't be told from someone who has said everything and waits for the answer, so that goes on, for at most 30 seconds. That's
  also when anyone who still waits gets a 504.
- Interrupt a script that works: it holds up others on its thread until it has used up its `max_steps`, some milliseconds.
- TLS, WebSockets, and bodies that come bit by bit. It only listens on `localhost`: it's an example, and belongs behind something
  that's made for the internet.
