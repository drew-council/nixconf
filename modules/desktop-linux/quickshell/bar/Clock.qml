import QtQuick
import Quickshell
import Quickshell.Io

BarButton {
    id: root

    property bool showDate: false
    // `date` output for New York: UTC offset, time, weekday, ISO date.
    property list<string> nyc: []
    // V4 caches the local timezone, so refresh it each tick
    // to follow automatic-timezoned changes.
    readonly property date now: {
        Date.timeZoneUpdated();
        return clock.date;
    }

    function hour12(hours) {
        return hours % 12 || 12;
    }

    // Empty when local time already matches New York.
    function nycTime(date) {
        if (nyc.length !== 4)
            return "";

        const [zone, time, weekday, day] = nyc;
        const sign = zone[0] === "-" ? -1 : 1;
        const offset = sign * (Number(zone.slice(1, 3)) * 60 + Number(zone.slice(3, 5)));
        const diff = offset + date.getTimezoneOffset();
        if (diff === 0)
            return "";

        const abs = Math.abs(diff);
        const delta = `${diff > 0 ? "+" : "-"}${Math.floor(abs / 60)}h${abs % 60 ? `${abs % 60}m` : ""}`;
        const otherDay = day === Qt.formatDate(date, "yyyy-MM-dd") ? "" : ` ${weekday}`;

        return `<font color="${Theme.subtext0}">NYC</font> <b>${time}</b>${otherDay} <font color="${Theme.overlay1}">${delta}</font><hr>`;
    }

    function calendar(date) {
        const year = date.getFullYear();
        const month = date.getMonth();
        const today = date.getDate();
        const firstWeekday = new Date(year, month, 1).getDay();
        const days = new Date(year, month + 1, 0).getDate();

        let cells = Array(firstWeekday).fill("  ");
        for (let day = 1; day <= days; day++) {
            const cell = String(day).padStart(2, " ");
            cells.push(day === today ? `<b><font color="${Theme.accent}">${cell}</font></b>` : cell);
        }

        let rows = ["Su Mo Tu We Th Fr Sa"];
        for (let i = 0; i < cells.length; i += 7)
            rows.push(cells.slice(i, i + 7).join(" "));

        const title = Qt.formatDate(date, "yyyy MMMM");
        return `${nycTime(date)}<big>${title}</big><pre>${rows.join("\n")}</pre>`;
    }

    text: {
        if (showDate)
            return Qt.formatDate(now, "yyyy-MM-dd");
        const hours = String(hour12(now.getHours())).padStart(2, "0");
        return `${hours}:${Qt.formatTime(now, "mm")}`;
    }
    font.pixelSize: 14
    font.bold: true
    tooltip: calendar(now)
    tooltipFormat: Text.RichText

    onClicked: showDate = !showDate
    onNowChanged: nycProc.running = true

    // tzdata owns the DST rules, so ask `date` instead of computing them.
    Process {
        id: nycProc
        running: true
        command: ["@date@", "+%z|%-I:%M %p|%a|%F"]
        environment: ({
                TZ: ":@nycZone@"
            })
        stdout: StdioCollector {
            onStreamFinished: root.nyc = text.trim().split("|")
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
