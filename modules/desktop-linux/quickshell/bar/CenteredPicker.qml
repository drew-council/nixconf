import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The picker named kind, centered on the focused monitor like fuzzel.
// It stays loaded while closed, so opening it only maps a surface.
// Hyprland opens it with the global shortcut quickshell:picker-<kind>.
//
// No screen is set, so the compositor places each new surface on the focused monitor.
// The screen MUST NOT follow the focused monitor while the picker shows:
// Quickshell hides and shows a visible window again to move it.
PanelWindow {
    id: root

    required property string kind
    readonly property bool open: Pickers.kind === kind && Pickers.anchor === null

    // Hides this window whatever Pickers holds, so a visible picker always closes.
    function dismiss() {
        Pickers.close();
        visible = false;
    }

    visible: false
    onOpenChanged: visible = open
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-picker"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    implicitWidth: view.implicitWidth
    implicitHeight: view.implicitHeight

    onVisibleChanged: {
        // The window shows only while its picker is open.
        if (visible) {
            if (!open) {
                console.warn(`${kind} picker shown while closed, hiding it`);
                visible = false;
            }
            return;
        }
        // The compositor may hide the window itself, so report that back.
        if (open)
            Pickers.close();
        // Reset while closed, leaving nothing to do on the next open.
        view.reset();
    }

    PickerView {
        id: view
        anchors.fill: parent
        provider: Pickers.providers[root.kind]
        onCloseRequested: root.dismiss()
    }

    HyprlandFocusGrab {
        active: root.visible
        windows: [root]
        onCleared: root.dismiss()
    }

    GlobalShortcut {
        // A bind that fires on key release or on a click sends only "released".
        property bool held: false

        name: `picker-${root.kind}`
        description: `Toggle the ${root.kind} picker`
        onPressed: {
            held = true;
            Pickers.toggle(root.kind, null);
        }
        onReleased: {
            if (!held)
                Pickers.toggle(root.kind, null);
            held = false;
        }
    }
}
