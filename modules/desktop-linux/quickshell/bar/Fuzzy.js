.pragma library

// normalize prepares a query for match: lowercase, without whitespace.
function normalize(query) {
    return query.toLowerCase().replace(/\s+/g, "");
}

// match scores text as an in-order, case-insensitive subsequence of q,
// a query from normalize.
// It returns null when text does not contain every character of q.
// Consecutive matches and matches at word starts score higher.
function match(q, text) {
    const t = text.toLowerCase();
    const positions = [];
    let score = 0;
    let j = -1;
    for (const c of q) {
        const found = t.indexOf(c, j + 1);
        if (found < 0)
            return null;
        if (found === j + 1)
            score += 4;
        if (found === 0 || " \t-_./".includes(t[found - 1]))
            score += 3;
        score += 1 - Math.min(found - j - 1, 10) * 0.1;
        positions.push(found);
        j = found;
    }
    // Prefer shorter labels among equal matches.
    return { score: score - t.length * 0.01, positions };
}

// filter returns the items that query matches, best match first.
// It matches an item's label, falling back to its search text with a penalty.
// An item's weight, such as a launch count, breaks near ties,
// and orders the items when query is empty.
// Items otherwise keep their original order.
function filter(items, query) {
    const q = normalize(query);
    if (q === "")
        return items.map((item, index) => ({ item, weight: item.weight ?? 0, index }))
            .sort((a, b) => b.weight - a.weight || a.index - b.index)
            .map(r => r.item);
    const results = [];
    items.forEach((item, index) => {
        let m = match(q, item.label);
        let penalty = 0;
        if (!m && item.search) {
            m = match(q, item.search);
            penalty = 5;
        }
        if (m) {
            const score = m.score - penalty + Math.log2(1 + (item.weight ?? 0)) * 0.4;
            results.push({ item, score, index });
        }
    });
    return results.sort((a, b) => b.score - a.score || a.index - b.index).map(r => r.item);
}

// positions returns the indexes of the characters of text that query matches.
function positions(query, text) {
    return match(normalize(query), text)?.positions ?? [];
}

function escape(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// highlight returns StyledText with the matched positions bold in color
// and the rest dimmed.
function highlight(text, positions, color, dim) {
    if (positions.length === 0)
        return escape(text);
    const hit = new Set(positions);
    let out = "";
    for (let i = 0; i < text.length; i++) {
        const c = escape(text[i]);
        out += hit.has(i) ? `<b><font color="${color}">${c}</font></b>` : c;
    }
    return `<font color="${dim}">${out}</font>`;
}
