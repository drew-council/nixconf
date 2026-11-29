import QtQuick
import Quickshell
import Quickshell.Io

// Launch counts per desktop file, shared by the app and game pickers.
Scope {
    id: root

    // Desktop file name to launch count.
    property var launches: ({})

    function key(entry) {
        return entry.id.endsWith(".desktop") ? entry.id : `${entry.id}.desktop`;
    }

    function count(entry) {
        return launches[key(entry)] ?? 0;
    }

    function record(entry) {
        const k = key(entry);
        launches = Object.assign({}, launches, {
            [k]: (launches[k] ?? 0) + 1
        });
        file.setText(Object.entries(launches).map(([id, n]) => `${id}|${n}\n`).join(""));
    }

    // One "name.desktop|count" line per app, the format of fuzzel's cache.
    FileView {
        id: file
        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/quickshell/app-launches`
        printErrors: false
        onLoaded: {
            const counts = {};
            for (const line of text().split("\n")) {
                const [id, n] = line.split("|");
                if (id && Number(n) > 0)
                    counts[id] = Number(n);
            }
            root.launches = counts;
        }
    }
}
