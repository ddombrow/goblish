#!/bin/sh
# Makes a new project that pins Goblish, as another repository would, and runs a script in it with all packages.
#
#     tools/check_pin.sh             what's here, also if it isn't committed
#     tools/check_pin.sh v0.1.0      that version on GitHub
set -eu
cd "$(dirname "$0")/.."
root=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [ $# -gt 0 ]; then url=https://github.com/ddombrow/goblish.git tag=$1; else
    # From a copy, as it needs a commit and a tag.
    git clone -q "$root" "$tmp/goblish"
    if ! git diff --quiet HEAD; then
        git diff --binary HEAD | git -C "$tmp/goblish" apply --index
        git -C "$tmp/goblish" -c user.name=check -c user.email=check@localhost commit -qm "What's here"
    fi
    git -C "$tmp/goblish" tag -f v0.0.0-check >/dev/null
    url=file://$tmp/goblish tag=v0.0.0-check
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
        Dep { name: "goblish", source: .Git { url: "$url", tag: "$tag", path: "lang" }, caps: [] }
        Dep { name: "goblish_tasks", source: .Git { url: "$url", tag: "$tag", path: "tasks" }, caps: [.Clock, .Scheduler] }
        Dep { name: "goblish_loop", source: .Git { url: "$url", tag: "$tag", path: "loop" }, caps: [] }
    ]
}
END
cat > src/app.blood <<'END'
namespace app

priv layer Web: goblish_tasks.Effects needs { std.tasks.Tasks } {
    fn perform(name: str, args: [goblish.Value]) -> Result<goblish.Value, str> {
        std.tasks.sleep(std.time.millis(20)) catch { std.tasks.Cancelled {} => return .Err(name.clone()) }
        .Ok(args[0].clone())
    }
}

pub fn main() -> u8 {
    provide { goblish.Natives.None, std.sys.Host, std.tasks.PoolTasks, Web } {
        let host = goblish.Host.new()
        host.effect("Web.double", "Int => Int") catch { _d => return 1 }
        host.tasks()
        let p = match host.compile("let main n = Task.map 4 Web.double (List.range 0 n) |> List.sum") { .Ok(p) => p.clone(), .Err(_) => return 2 }
        let one = p.start(goblish.Limits {}) catch { _e => return 3 }
        let answer = goblish_tasks.run(mut one, "main", [.Int(10)], 4) catch { _ => return 4 }
        if answer.value.int() is .Some(45) { 0 } else { 5 }
    }
}
END
"$root/blood" pkg lock
grep -E 'name:|commit:|hash:' package.lock
"$root/blood" run app.main
echo "a project can pin $tag"
