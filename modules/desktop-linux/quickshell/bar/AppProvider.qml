import QtQuick
import Quickshell

// Desktop applications, launched like fuzzel's default mode.
// Launch counts rank frequent apps first, as fuzzel does.
// Steam game shortcuts go to the games picker, not the app picker.
Scope {
    id: root

    required property LaunchHistory history
    required property IconPaths icons
    property bool games: false

    readonly property string prompt: games ? "Launch a game" : "Launch an application"
    readonly property string glyph: games ? "" : ""
    property var items: []

    function isSteamGame(entry) {
        return entry.execString.includes("steam://rungameid/");
    }

    // Icon and weight are read when a row or a search needs them,
    // so they are current without rebuilding the items.
    function reload() {
        const next = DesktopEntries.applications.values.filter(e => !e.noDisplay && isSteamGame(e) === games).map(e => {
            const id = history.key(e);
            return {
                id: id,
                label: e.name,
                detail: games ? "" : e.genericName || e.comment,
                search: [e.genericName, e.comment, ...e.keywords].join(" "),
                entry: e,
                get icon() {
                    return root.icons.source(this.entry.icon);
                },
                get weight() {
                    return root.history.launches[id] ?? 0;
                }
            };
        }).sort((a, b) => a.label.localeCompare(b.label) || a.id.localeCompare(b.id));
        // A rescan reorders the entries, and replaces some, even when none changed.
        // Keeping the items then keeps an open picker's selection.
        const same = (a, b) => a.id === b.id && a.label === b.label && a.detail === b.detail && a.search === b.search;
        if (next.length === items.length && next.every((item, i) => same(item, items[i]))) {
            next.forEach((item, i) => items[i].entry = item.entry);
            return;
        }
        items = next;
        icons.reload();
    }

    function refresh() {
    }

    function activate(item) {
        item.entry.execute();
        history.record(item.entry);
    }

    // Entries arrive one at a time, so rebuild once after they settle.
    // DesktopEntries.applicationsChanged is no use here:
    // it fires on every rescan, even when no entry changed.
    readonly property var entries: DesktopEntries.applications.values
    onEntriesChanged: Qt.callLater(reload)
    Component.onCompleted: reload()
}
