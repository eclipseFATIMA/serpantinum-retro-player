.pragma library

function formatTime(sec) {
    var s = Math.max(0, Math.floor(Number(sec) || 0));
    var h = Math.floor(s / 3600);
    var m = Math.floor((s % 3600) / 60);
    var rem = s % 60;
    var rStr = rem < 10 ? ("0" + rem) : String(rem);
    if (h > 0) {
        var mStr = m < 10 ? ("0" + m) : String(m);
        return h + ":" + mStr + ":" + rStr;
    }
    return m + ":" + rStr;
}

function normalizeArtUrl(raw) {
    var s = String(raw || "").trim();
    if (!s) return "";
    if (s.indexOf("file://") === 0 || s.indexOf("http://") === 0 || s.indexOf("https://") === 0 || s.indexOf("qrc:/") === 0) {
        return s;
    }
    if (s.charAt(0) === "/") return "file://" + s;
    return s;
}

function pickAccent(theme, key) {
    if (!theme) {
        if (key === "blue") return "#89b4fa";
        if (key === "peach") return "#fab387";
        if (key === "green") return "#a6e3a1";
        if (key === "red") return "#f38ba8";
        return "#cba6f7";
    }
    if (key === "blue") return theme.blue;
    if (key === "peach") return theme.peach;
    if (key === "green") return theme.green;
    if (key === "red") return theme.red;
    return theme.mauve;
}
