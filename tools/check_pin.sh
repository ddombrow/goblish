#!/bin/sh
# Makes a new project that pins Heme, as another repository would, and runs a script in it with all packages.
#
#     tools/check_pin.sh             what's here, also if it isn't committed
#     tools/check_pin.sh v0.1.0      that version on GitHub
set -eu
cd "$(dirname "$0")/.."
root=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [ $# -gt 0 ]; then url=https://github.com/ddombrow/heme.git tag=$1; else
    # From a copy, as it needs a commit and a tag.
    git clone -q "$root" "$tmp/heme"
    if ! git diff --quiet HEAD; then
        git diff --binary HEAD | git -C "$tmp/heme" apply --index
        git -C "$tmp/heme" -c user.name=check -c user.email=check@localhost commit -qm "What's here"
    fi
    git -C "$tmp/heme" tag -f v0.0.0-check >/dev/null
    url=file://$tmp/heme tag=v0.0.0-check
    export BLOOD_PKG_ALLOW_LOCAL=1
fi
mkdir -p "$tmp/app/src"
cd "$tmp/app"
cat > package.blood <<END
Package {
    name: "app"
    src: "src"
    toolchain: "$(sed -n 's/.*toolchain: "\([^"]*\)".*/\1/p' "$root/workspace.blood")"
    deps: [
        Dep { name: "heme", source: .Git { url: "$url", tag: "$tag", path: "heme" }, caps: [] }
        Dep { name: "heme_tasks", source: .Git { url: "$url", tag: "$tag", path: "tasks" }, caps: [.Clock, .Scheduler] }
        Dep { name: "heme_loop", source: .Git { url: "$url", tag: "$tag", path: "loop" }, caps: [] }
    ]
}
END
cat > src/app.blood <<'END'
namespace app

priv layer Web: heme_tasks.Effects needs { std.tasks.Tasks } {
    fn perform(name: str, args: [heme.Value]) -> Result<heme.Value, str> {
        std.tasks.sleep(std.time.millis(20)) catch { std.tasks.Cancelled {} => return .Err(name.clone()) }
        .Ok(args[0].clone())
    }
}

pub fn main() -> u8 {
    provide { heme.Natives.None, std.sys.Host, std.tasks.PoolTasks, Web } {
        let host = heme.Host.new()
        host.effect("Web.double", "Int => Int") catch { _d => return 1 }
        host.tasks()
        let p = match host.compile("let main n = Task.map 4 Web.double (List.range 0 n) |> List.sum") { .Ok(p) => p.clone(), .Err(_) => return 2 }
        let one = p.start(heme.Limits {}) catch { _e => return 3 }
        let answer = heme_tasks.run(mut one, "main", [.Int(10)], 4) catch { _ => return 4 }
        if answer.value.int() is .Some(45) { 0 } else { 5 }
    }
}
END
"$root/blood" pkg lock
grep -E 'name:|commit:|hash:' package.lock
"$root/blood" run app.main
echo "a project can pin $tag"
