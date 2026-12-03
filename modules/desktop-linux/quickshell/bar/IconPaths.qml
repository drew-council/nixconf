import QtQuick
import Quickshell
import Quickshell.Io

// Image file for each application icon name.
// Resolving a themed icon through Qt takes milliseconds per icon
// and blocks the bar, so a helper resolves them all in its own process.
Scope {
    id: root

    // Icon name to file URL.
    property var paths: ({})

    function source(icon) {
        return icon.startsWith("/") ? `file://${icon}` : paths[icon] ?? "";
    }

    // New applications may bring new icons.
    function reload() {
        resolver.running = true;
    }

    Process {
        id: resolver
        command: ["@iconPaths@"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.paths = JSON.parse(text)
        }
    }
}
