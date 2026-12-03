pragma Singleton

import QtQuick
import Quickshell

// Which picker is open, and where.
Singleton {
    id: root

    // kind names the open picker, or "" when none is open.
    property string kind: ""
    // anchor is the bar item the picker hangs from,
    // or null to center it on the focused monitor.
    property Item anchor: null

    readonly property var providers: ({
            apps: apps,
            games: games,
            clipboard: clipboard,
            audio: audio,
            emoji: emoji,
            monitors: monitors
        })
    readonly property var provider: providers[kind] ?? null

    function toggle(name: string, item: Item) {
        if (kind === name && anchor === item) {
            close();
            return;
        }
        if (!providers[name]) {
            console.warn(`unknown picker: ${name}`);
            return;
        }
        // Close first so no other picker shows while kind and anchor change.
        close();
        anchor = item;
        kind = name;
        provider.refresh();
    }

    function close() {
        kind = "";
        anchor = null;
    }

    LaunchHistory {
        id: launchHistory
    }

    IconPaths {
        id: iconPaths
    }

    AppProvider {
        id: apps
        history: launchHistory
        icons: iconPaths
    }

    AppProvider {
        id: games
        history: launchHistory
        icons: iconPaths
        games: true
    }

    ClipboardProvider {
        id: clipboard
    }

    AudioProvider {
        id: audio
    }

    MonitorProvider {
        id: monitors
    }

    EmojiProvider {
        id: emoji
    }
}
