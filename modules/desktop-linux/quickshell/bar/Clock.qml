import QtQuick
import Quickshell

BarButton {
    id: root

    property bool showDate: false
    // V4 caches the local timezone, so refresh it each tick
    // to follow automatic-timezoned changes.
    readonly property date now: {
        Date.timeZoneUpdated();
        return clock.date;
    }

    function hour12(hours) {
        return hours % 12 || 12;
    }

    // UTC offset of America/New_York in minutes.
    // US DST runs from the second Sunday of March, 2:00 EST,
    // to the first Sunday of November, 2:00 EDT.
    function nycOffset(date) {
        const year = date.getUTCFullYear();
        const sunday = (month, nth) => {
            const first = new Date(Date.UTC(year, month, 1)).getUTCDay();
            return 1 + (7 - first) % 7 + 7 * (nth - 1);
        };
        const start = Date.UTC(year, 2, sunday(2, 2), 7);
        const end = Date.UTC(year, 10, sunday(10, 1), 6);
        const t = date.getTime();
        return t >= start && t < end ? -240 : -300;
    }

    // Empty when local time already matches New York.
    function nycTime(date) {
        const offset = nycOffset(date);
        const diff = offset + date.getTimezoneOffset();
        if (diff === 0)
            return "";

        const nyc = new Date(date.getTime() + offset * 60000);
        const minutes = String(nyc.getUTCMinutes()).padStart(2, "0");
        const meridiem = nyc.getUTCHours() < 12 ? "AM" : "PM";
        const time = `${hour12(nyc.getUTCHours())}:${minutes} ${meridiem}`;

        const abs = Math.abs(diff);
        const sign = diff > 0 ? "+" : "-";
        const delta = `${sign}${Math.floor(abs / 60)}h${abs % 60 ? `${abs % 60}m` : ""}`;

        const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        const day = nyc.getUTCDate() === date.getDate() ? "" : ` ${days[nyc.getUTCDay()]}`;

        return `<font color="${Theme.subtext0}">NYC</font> <b>${time}</b>${day} <font color="${Theme.overlay1}">${delta}</font><hr>`;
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

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
