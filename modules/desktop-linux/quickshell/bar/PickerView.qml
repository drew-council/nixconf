import QtQuick
import Quickshell.Widgets
import "Fuzzy.js" as Fuzzy

// Fuzzy-searchable list for a picker provider.
// A provider has prompt, glyph, items, and activate(item).
// Each item has label and optionally detail, search, icon, glyph, selected, and weight.
// icon is an image URL, and glyph a character shown in its place.
Rectangle {
    id: root

    required property var provider
    readonly property int rowHeight: 34
    readonly property int maxRows: 10

    property string query: ""
    // The matching items, best first.
    readonly property var results: Fuzzy.filter(provider?.items ?? [], query)
    // Index in results of the selected item, and of the item in the top row.
    property int current: 0
    property int first: 0
    // Wheel movement not yet turned into whole rows.
    property real wheelRows: 0

    signal closeRequested

    onResultsChanged: rewind()

    // Selects a result, scrolling just far enough to show it.
    function select(index) {
        current = index;
        first = Math.max(Math.min(first, index), index - maxRows + 1);
    }

    // Start on the selected item, such as the active sink, until the user types.
    function rewind() {
        first = 0;
        select(query === "" ? Math.max(0, results.findIndex(item => item.selected)) : 0);
    }

    function accept() {
        const item = results[current];
        if (!item)
            return;
        // Closing may clear provider, so hold on to it.
        const target = provider;
        closeRequested();
        target.activate(item);
    }

    function move(delta) {
        if (results.length > 0)
            select((current + delta + results.length) % results.length);
    }

    // One wheel notch, an angle of 120, scrolls three rows.
    // A touchpad sends smaller angles and scrolls in proportion.
    function scroll(angle) {
        wheelRows -= angle / 40;
        const rows = Math.trunc(wheelRows);
        wheelRows -= rows;
        first = Math.max(0, Math.min(first + rows, results.length - maxRows));
    }

    // Returns the view to its just-opened state.
    function reset() {
        input.clear();
        input.forceActiveFocus();
        rewind();
    }

    implicitWidth: 560
    // Size by the unfiltered list so the box does not jump while typing.
    implicitHeight: header.height + list.height + 29
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.94)
    border.color: Theme.accent
    border.width: 2
    radius: 12

    Component.onCompleted: input.forceActiveFocus()

    Item {
        id: header
        x: 14
        y: 12
        width: parent.width - 28
        height: 30

        Text {
            id: glyph
            anchors.verticalCenter: parent.verticalCenter
            text: root.provider?.glyph ?? ""
            color: Theme.accent
            font.family: Theme.font
            font.pixelSize: 16
        }

        TextInput {
            id: input
            anchors.left: glyph.right
            anchors.leftMargin: 10
            anchors.right: count.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            selectionColor: Theme.surface1
            font.family: Theme.font
            font.pixelSize: 15
            clip: true
            onTextChanged: root.query = text

            Text {
                visible: input.text === ""
                text: root.provider?.prompt ?? ""
                color: Theme.overlay1
                font: input.font
            }

            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                if (event.key === Qt.Key_Escape)
                    root.closeRequested();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    root.accept();
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N))
                    root.move(1);
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P))
                    root.move(-1);
                else
                    return;
                event.accepted = true;
            }
        }

        Text {
            id: count
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: `${root.results.length}/${root.provider?.items.length ?? 0}`
            color: Theme.overlay1
            font.family: Theme.font
            font.pixelSize: 12
        }
    }

    Rectangle {
        id: rule
        anchors.top: header.bottom
        anchors.topMargin: 8
        x: 2
        width: parent.width - 4
        height: 1
        color: Theme.surface0
    }

    // The rows are created once and rebound to the results they show.
    // Typing then costs no more than updating the visible rows.
    Item {
        id: list
        anchors.top: rule.bottom
        anchors.topMargin: 6
        x: 8
        width: parent.width - 16
        height: Math.max(1, Math.min(root.provider?.items.length ?? 0, root.maxRows)) * root.rowHeight
        clip: true

        Rectangle {
            y: (root.current - root.first) * root.rowHeight
            width: list.width
            height: root.rowHeight
            visible: root.results.length > 0
            color: Theme.surface0
            radius: 8

            Rectangle {
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: parent.height - 14
                radius: 2
                color: Theme.accent
            }
        }

        Repeater {
            model: root.maxRows

            Item {
                id: row
                required property int index
                readonly property int resultIndex: root.first + index
                readonly property var item: root.results[resultIndex] ?? null

                y: index * root.rowHeight
                width: list.width
                height: root.rowHeight
                visible: item !== null

                // Items with an icon field fall back to a generic glyph
                // when they have no image, so labels stay aligned.
                readonly property string glyph: item?.glyph ?? (item?.icon !== undefined ? "\uf2d0" : "")

                IconImage {
                    id: icon
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 22
                    // Decode off the UI thread, so a row never waits on its image.
                    asynchronous: true
                    source: row.item?.icon ?? ""
                }

                Text {
                    id: rowGlyph
                    x: 12
                    width: 22
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.glyph !== "" && (icon.status === Image.Null || icon.status === Image.Error)
                    horizontalAlignment: Text.AlignHCenter
                    text: row.glyph
                    color: row.resultIndex === root.current ? Theme.accent : Theme.subtext0
                    font.family: Theme.font
                    font.pixelSize: 16
                }

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: row.glyph !== "" ? 46 : 14
                    anchors.right: check.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        id: label
                        readonly property string plain: row.item?.label ?? ""
                        width: Math.min(implicitWidth, parent.width)
                        elide: Text.ElideRight
                        textFormat: Text.StyledText
                        text: Fuzzy.highlight(plain, Fuzzy.positions(root.query, plain), Theme.accent, Theme.subtext0)
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                    }

                    Text {
                        width: parent.width - label.width - parent.spacing
                        anchors.baseline: label.baseline
                        visible: text !== "" && width > 40
                        elide: Text.ElideRight
                        text: row.item?.detail ?? ""
                        color: Theme.overlay1
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }
                }

                Text {
                    id: check
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.item?.selected ? "\uf00c" : ""
                    color: Theme.green
                    font.family: Theme.font
                    font.pixelSize: 14
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: root.current = row.resultIndex
                    onClicked: root.accept()
                    onWheel: wheel => root.scroll(wheel.angleDelta.y)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.results.length === 0
            text: (root.provider?.items.length ?? 0) === 0 ? "Loading…" : "No matches"
            color: Theme.overlay1
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }
}
