//@ pragma UseQApplication
//@ pragma RespectSystemStyle

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    // qs -c bar ipc call picker toggle <apps|games|clipboard|audio|monitors|emoji>
    IpcHandler {
        target: "picker"

        function toggle(kind: string): void {
            Pickers.toggle(kind, null);
        }

        function close(): void {
            Pickers.close();
        }
    }

    Toasts {}

    Osd {}

    PolkitDialog {}

    // Every picker has its own window, loaded at startup.
    Variants {
        model: Object.keys(Pickers.providers)

        CenteredPicker {
            required property string modelData
            kind: modelData
        }
    }
}
