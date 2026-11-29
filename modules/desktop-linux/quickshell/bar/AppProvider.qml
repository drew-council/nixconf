import QtQuick
import Quickshell

// Desktop applications, launched like fuzzel's default mode.
// Launch counts rank frequent apps first, as fuzzel does.
// Steam game shortcuts go to the games picker, not the app picker.
Scope {
    id: root

    required property LaunchHistory history
    property bool games: false

    readonly property string prompt: games ? "Launch a game" : "Launch an application"
    readonly property string glyph: games ? "\uf11b" : "\uf135"
    readonly property var items: DesktopEntries.applications.values.filter(e => !e.noDisplay && isSteamGame(e) === games).sort((a, b) => a.name.localeCompare(b.name)).map(e => ({
                label: e.name,
                detail: games ? "" : e.genericName || e.comment,
                search: [e.genericName, e.comment, ...e.keywords].join(" "),
                icon: e.icon,
                weight: history.count(e),
                entry: e
            }))

    function isSteamGame(entry) {
        return entry.execString.includes("steam://rungameid/");
    }

    function refresh() {
    }

    function activate(item) {
        item.entry.execute();
        history.record(item.entry);
    }
}
