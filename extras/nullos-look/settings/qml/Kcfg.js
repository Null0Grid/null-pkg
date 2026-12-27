// Reading and writing KDE config files with kreadconfig6 / kwriteconfig6.
.pragma library
// get(nullos, "kwinrc", ["NightColor"], "Active", false) -> "true" / "false" / the value
function get(n, file, groups, key, fallback) {
    var args = ["--file", file]
    groups.forEach(function (g) { args.push("--group", g) })
    args.push("--key", key, "--default", String(fallback))
    var v = n.read("kreadconfig6", args).trim()
    return v === "" ? String(fallback) : v
}
// args for kwriteconfig6; notify tells programs watching the file (Plasma, KWin) to reload
function set(file, groups, key, value, notify) {
    var args = ["--file", file]
    groups.forEach(function (g) { args.push("--group", g) })
    args.push("--key", key)
    if (typeof value === "boolean") args.push("--type", "bool")
    if (notify) args.push("--notify")
    args.push(String(value))
    return args
}
