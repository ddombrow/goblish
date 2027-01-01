# Games in a window

A game is one script. The program opens the window, and knows none of the games:

```sh
./blood build --release play.main -o ~/.local/bin/goblish-play     # with a whole path, as this runs in a folder of its own
goblish-play blocks.goblish
```

| Game | Keys |
|---|---|
| [`blocks.goblish`](blocks.goblish), falling blocks | `left` `right` `down` move, `up` and `z` turn, `space` drops, `p` pauses, `r` starts again |
| [`crates.goblish`](crates.goblish), pushing crates to their marks | arrows walk and push, `u` undoes, `r` starts the level again, `space` goes on once it's solved, `n` `p` other levels |
| [`many.goblish`](many.goblish), no game, but many squares that fly about | `up` doubles them, `down` halves them, `space` stops them |

`F11` fills the screen, and `Ctrl+Q` closes the window. When you save a script, its game starts anew.

## A game of your own

[`play.goblish`](play.goblish) is what games are made of, and has to be beside the script. This is a whole one, a square that moves by itself:

```fsharp
let red = Play.Rgb (220, 60, 60)

let update ms x = (x + ms / 4) % 400
let on_key (key: Play.Key) x = if key.name = "space" && not key.is_repeat then 0 else x
let view x = [Play.Rect (Int.to_float x, 140.0, 20.0, 20.0, red), Play.Text (10.0, 10.0, 16.0, red, $"{x}")]

let game seed = Play.game { title = "Square", size = (400, 300), start = 0, update = update, on_key = on_key, view = view }
```

- All of it is pure: the state goes in, and the next one comes out. Chance comes from `seed`, with `Play.random` and `Play.shuffle`, so
  the same seed and keys always give the same game.
- `size` is what the numbers in `view` are for. The window can have any size, and shows the picture as large as it fits.
- What's later in the list is drawn over what's before.
- If a script fails or takes too long, only that event is lost, and the window says why at the bottom.

`goblish-play FILE --picture out.png KEYS...` writes what a game looks like after these keys, without opening a window.

## How much fits

`goblish-play FILE --time KEYS...` says how long each part of a picture takes after these keys, without opening a window. For `many.goblish` on a
laptop with Intel graphics, in ms, and 60 pictures a second leave 16 for all of it:

| Squares | `update` | `view` | Drawing | All |
|---|---|---|---|---|
| 500 | 0.2 | 0.5 | 2.8 | 3.7 |
| 2,000 | 0.8 | 2.4 | 6.1 | 9.5 |
| 4,000 | 1.6 | 4.7 | 5.2 | 12.2 |
| 8,000 | 3.4 | 12.5 | 7.4 | 24.3 |

These are from the middle of 200 pictures, and one in 20 takes half as long again or more. Most of `view` goes into handing the shapes to the program, so fewer shapes help
more than a faster script.

## What it needs

The tests need nothing but Blood: `./blood test -k play.`. The window is from Blood's `ui`, which on Linux needs these to be built:

- Clang 19 or newer, and a Vulkan driver.
- The development packages of Wayland, xkbcommon, XCB, HarfBuzz, Fontconfig and FreeType. On Fedora:

  ```sh
  sudo dnf install clang wayland-devel libxkbcommon-devel libxcb-devel harfbuzz-devel fontconfig-devel freetype-devel
  ```
- [`wgpu-native`](https://github.com/gfx-rs/wgpu-native/releases) v29, in `/usr/local`, as Blood takes headers for packages only from
  the system's folders. From where you've unpacked it:

  ```sh
  sudo install -Dm644 -t /usr/local/include/webgpu include/webgpu/*.h
  sudo install -Dm755 -t /usr/local/lib lib/libwgpu_native.so
  ```

If something's missing, it's built even so, and says that the window can't be opened. After installing it, build it again.

## What's where

- [`game.blood`](src/game.blood) runs a script. It has no clock and no window, so the tests can play.
- [`draw.blood`](src/draw.blood) puts a picture into the window.
- [`main.blood`](src/main.blood) is the window, the keys and the time.

On Linux nobody hears of keys that are let go, so games only get that one was pressed, and again and again while it's held.
