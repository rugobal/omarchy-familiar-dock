.pragma library

// Offered clipboard text is never inspected here. Paste text is whatever a
// bounded reader already accepted, and editing plans only describe a splice.
function plain(value) {
    return String(value == null ? "" : value)
        .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, "")
        .replace(/[\n\r\t\u2028\u2029]/g, " ")
}

// remove [removeStart, removeEnd), then insert at removeStart. TextInput.remove
// and insert apply this without consulting the clipboard. maximumLength <= 0
// means Qt's own default cap.
function plan(text, selStart, selEnd, chunk, maxLen) {
    var body = String(text == null ? "" : text)
    var a = Math.min(selStart | 0, selEnd | 0)
    var b = Math.max(selStart | 0, selEnd | 0)
    if (a < 0) a = 0
    if (b > body.length) b = body.length
    if (a > body.length) a = body.length
    var cap = typeof maxLen === "number" && maxLen > 0 ? maxLen : 32767
    var room = cap - (body.length - (b - a))
    if (room < 0) room = 0
    var insert = String(chunk == null ? "" : chunk)
    if (insert.length > room) insert = insert.slice(0, room)
    return {removeStart: a, removeEnd: b, insert: insert, changed: b > a || insert.length > 0}
}

function clamp(n, from, to) {
    n = Math.round(Number(n))
    if (!isFinite(n)) n = from
    return Math.max(from, Math.min(to, n))
}

// `scratch` is the digits typed so far, so a minimum does not swallow a
// leading digit that is still below it. `fresh` replaces that scratch.
function numberKey(value, from, to, fresh, scratch, input) {
    input = input || {}
    if (input.ctrl || input.alt) return null
    from = Number(from)
    to = Number(to)
    var typed = fresh ? "" : String(scratch == null ? "" : scratch)
    if (input.backspace || input.del) {
        if (!fresh) typed = typed.slice(0, -1)
        else typed = ""
        var cleared = typed === "" || typed === "-"
        return {handled: true, fresh: cleared, scratch: cleared ? "" : typed,
            value: cleared ? clamp(0, from, to) : clamp(parseInt(typed, 10), from, to)}
    }
    var text = input.text ? String(input.text) : ""
    if (text === "-" && from < 0) {
        typed = typed.charAt(0) === "-" ? typed.slice(1) : "-" + typed
        if (typed === "-") return {handled: true, fresh: false, scratch: "-", value: clamp(0, from, to)}
        return {handled: true, fresh: false, scratch: typed, value: clamp(parseInt(typed, 10), from, to)}
    }
    if (!/^[0-9]$/.test(text)) return null
    typed += text
    if (typed.replace(/-/g, "").length > 8) return {handled: true, fresh: false, scratch: typed.slice(0, typed.charAt(0) === "-" ? 9 : 8), value: clamp(value, from, to)}
    return {handled: true, fresh: false, scratch: typed, value: clamp(parseInt(typed, 10), from, to)}
}

// "$@" is an optional wl-paste flag (--primary). timeout ends a stalled owner;
// head closes the pipe so the shell never takes more than 64 KiB.
var pasteScript = 'timeout -k 1 2 wl-paste --no-newline --type text "$@" | head -c 65536 || true\n'
