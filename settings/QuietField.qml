pragma ComponentBehavior: Bound
import QtQuick
import qs.Ui as Ui
import "QuietInput.js" as Quiet

// Ui.TextField is a Qt Quick TextInput. While it is writable, q_canPasteChanged
// reads the whole clipboard offer on every clipboard change, before any paste.
// readOnly skips that read. remove/insert still edit the text, and they do not
// ask the clipboard whether paste is available. Callers keep text, textEdited
// and editingFinished; this must stay read-only for its whole life.
Ui.TextField {
    id: root
    property var nav: null
    readOnly: true
    selectByMouse: true
    signal commandKey(var event)

    function applyEdit(chunk) {
        var change = Quiet.plan(text, selectionStart, selectionEnd, chunk, maximumLength)
        if (!change.changed) return
        var before = text
        var cursor = change.removeStart + change.insert.length
        if (change.removeEnd > change.removeStart) remove(change.removeStart, change.removeEnd)
        if (change.insert) insert(change.removeStart, change.insert)
        // A bound text value may be written back by the edit signal. Put the
        // cursor back after that, at the end of what was just inserted.
        if (text !== before) textEdited()
        cursorPosition = Math.min(cursor, text.length)
    }
    function deleteKey(forward) {
        var a = Math.min(selectionStart, selectionEnd)
        var b = Math.max(selectionStart, selectionEnd)
        if (a === b) {
            if (forward) b = Math.min(text.length, a + 1)
            else a = Math.max(0, b - 1)
        }
        if (a === b) return
        var before = text
        remove(a, b)
        if (text !== before) textEdited()
        cursorPosition = Math.min(a, text.length)
    }
    function cut() {
        if (selectionStart === selectionEnd) return
        copy()
        root.deleteKey(false)
    }
    function requestPaste(primary) {
        if (!nav || !nav.pasteText) return
        nav.pasteText(function(value) {
            var clean = Quiet.plain(value)
            if (clean) root.applyEdit(clean)
        }, !!primary)
    }

    Keys.onPressed: function(event) {
        var ctrl = (event.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) !== 0
        var alt = (event.modifiers & Qt.AltModifier) !== 0
        var shift = (event.modifiers & Qt.ShiftModifier) !== 0
        if (ctrl && !alt && event.key === Qt.Key_A) { selectAll(); event.accepted = true; return }
        if (ctrl && !alt && event.key === Qt.Key_C) { copy(); event.accepted = true; return }
        if (ctrl && !alt && event.key === Qt.Key_V) { root.requestPaste(false); event.accepted = true; return }
        if (ctrl && !alt && event.key === Qt.Key_X) { root.cut(); event.accepted = true; return }
        if (!ctrl && shift && event.key === Qt.Key_Insert) { root.requestPaste(false); event.accepted = true; return }
        if (event.key === Qt.Key_Paste) { root.requestPaste(false); event.accepted = true; return }
        if (!ctrl && !alt && (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete)) {
            root.deleteKey(event.key === Qt.Key_Delete)
            event.accepted = true
            return
        }
        if (!ctrl && !alt && event.text
                && event.key !== Qt.Key_Escape && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter
                && event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab) {
            root.applyEdit(event.text)
            event.accepted = true
            return
        }
        root.commandKey(event)
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        onClicked: root.requestPaste(true)
    }
}
