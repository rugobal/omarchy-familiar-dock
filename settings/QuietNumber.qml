pragma ComponentBehavior: Bound
import QtQuick
import qs.Ui as Ui
import "QuietInput.js" as Quiet

// NumberField's text input is writable while editable is true, and that input
// reads clipboard offers the same way a text field does. It stays read-only.
// Digits, backspace and a bounded paste update the value; the spinner still
// steps it.
Ui.NumberField {
    id: root
    property var nav: null
    property bool fresh: true
    property string scratch: ""
    field.editable: false

    function focusInput() {
        fresh = true
        scratch = ""
        field.forceActiveFocus()
        if (field.contentItem) {
            field.contentItem.forceActiveFocus()
            if (field.contentItem.selectAll) field.contentItem.selectAll()
        }
    }
    function applyKey(event) {
        if (event.accepted) return
        var ctrl = (event.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) !== 0
        if (ctrl && event.key === Qt.Key_V) { root.requestPaste(); event.accepted = true; return }
        var result = Quiet.numberKey(value, from, to, fresh, scratch, {
            text: event.text,
            backspace: event.key === Qt.Key_Backspace,
            del: event.key === Qt.Key_Delete,
            ctrl: ctrl,
            alt: (event.modifiers & Qt.AltModifier) !== 0
        })
        if (!result || !result.handled) return
        fresh = result.fresh
        scratch = result.scratch
        if (result.value !== value) modified(result.value)
        event.accepted = true
    }
    function requestPaste() {
        if (!nav || !nav.pasteText) return
        nav.pasteText(function(text) {
            var clean = Quiet.plain(text).replace(/[^\d-]/g, "")
            var n = parseInt(clean, 10)
            if (!isFinite(n)) return
            root.fresh = false
            root.scratch = String(n)
            root.modified(Math.max(root.from, Math.min(root.to, n)))
        }, false)
    }
    Component.onCompleted: {
        field.editable = false
        if (field.contentItem) field.contentItem.Keys.pressed.connect(root.applyKey)
        field.Keys.pressed.connect(root.applyKey)
    }
}
