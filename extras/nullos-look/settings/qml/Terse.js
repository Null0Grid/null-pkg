// nmcli -t prints fields split by ':' and escapes ':' and '\' inside a field with '\'.
.pragma library
function fields(line) {
    var out = [], cur = "", esc = false
    for (var i = 0; i < line.length; i++) {
        var c = line[i]
        if (esc) { cur += c; esc = false }
        else if (c === "\\") esc = true
        else if (c === ":") { out.push(cur); cur = "" }
        else cur += c
    }
    out.push(cur)
    return out
}
function rows(text) {
    return text.split("\n").filter(function (l) { return l.length > 0 }).map(fields)
}
