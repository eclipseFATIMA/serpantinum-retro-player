import QtQuick
import qs.sdk
import "RetroHelpers.js" as RH

PluginMain {
    id: root

    readonly property bool canMedia: !!(plugin && plugin.permissions && plugin.permissions.has("media") && plugin.media)
    readonly property bool canAudio: !!(plugin && plugin.permissions && plugin.permissions.has("audio") && plugin.audio)

    readonly property string scrollAction: plugin ? String(plugin.setting("scrollAction", "volume") || "volume") : "volume"
    readonly property string rpmSpeed: plugin ? String(plugin.setting("rpmSpeed", "33") || "33") : "33"
    readonly property string accentKey: plugin ? String(plugin.setting("accentColor", "mauve") || "mauve") : "mauve"

    // Degrees per second for smooth realistic turntable rotation
    readonly property real vinylDegPerSec: rpmSpeed === "45" ? 56.0 : 38.0
    readonly property real reelDegPerSec: rpmSpeed === "45" ? 88.0 : 62.0

    // Live MPRIS state
    readonly property bool hasPlayer: canMedia && !!plugin.media.active
    readonly property bool playing: canMedia ? !!plugin.media.playing : false
    readonly property string title: canMedia ? String(plugin.media.title || "") : ""
    readonly property string artist: canMedia ? String(plugin.media.artist || "") : ""
    readonly property string album: canMedia ? String(plugin.media.album || "") : ""
    readonly property string artUrl: canMedia ? RH.normalizeArtUrl(plugin.media.artUrl) : ""
    readonly property real position: canMedia ? Math.max(0, Number(plugin.media.position || 0)) : 0
    readonly property real length: canMedia ? Math.max(0, Number(plugin.media.length || 0)) : 0
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0

    // Live Audio state
    readonly property real volume: canAudio ? Number(plugin.audio.volume || 0) : 0
    readonly property bool muted: canAudio ? !!plugin.audio.muted : false

    // Brief feedback badge state when user scrolls volume or seeks
    property string feedbackIcon: ""
    property string feedbackText: ""
    property bool feedbackVisible: false

    Timer {
        id: feedbackTimer
        interval: 1300
        repeat: false
        onTriggered: root.feedbackVisible = false
    }

    function _showFeedback(icon, text) {
        feedbackIcon = icon;
        feedbackText = text;
        feedbackVisible = true;
        feedbackTimer.restart();
    }

    function playPause() {
        if (canMedia) plugin.media.playPause();
    }

    function nextTrack() {
        if (canMedia) plugin.media.next();
    }

    function prevTrack() {
        if (canMedia) plugin.media.previous();
    }

    function seekRatio(ratio) {
        if (!canMedia || length <= 0) return;
        var target = Math.max(0, Math.min(length, Number(ratio) * length));
        plugin.media.seek(target);
        _showFeedback("󰔛", RH.formatTime(target));
    }

    function seekBy(deltaSec) {
        if (!canMedia || length <= 0) return;
        var target = Math.max(0, Math.min(length, position + Number(deltaSec)));
        plugin.media.seek(target);
        _showFeedback("󰔛", RH.formatTime(target));
    }

    function adjustVolume(delta) {
        if (!canAudio) return;
        var next = Math.max(0, Math.min(1.0, Math.round((volume + Number(delta)) * 20) / 20));
        plugin.audio.setVolume(next);
        _showFeedback(next <= 0.001 ? "󰖁" : "󰕾", Math.round(next * 100) + "%");
    }

    function handleWheel(angleDeltaY, shiftHeld) {
        if (!angleDeltaY) return;
        var up = angleDeltaY > 0;
        var mode = scrollAction;
        if (shiftHeld) mode = (mode === "volume") ? "seek" : "volume";

        if (mode === "seek" && canMedia && length > 0) {
            seekBy(up ? 5 : -5);
        } else if (canAudio) {
            adjustVolume(up ? 0.05 : -0.05);
        } else if (canMedia && length > 0) {
            seekBy(up ? 5 : -5);
        }
    }

    Ipc {
        function playPause(): string {
            root.playPause();
            return "ok";
        }
        function next(): string {
            root.nextTrack();
            return "ok";
        }
        function prev(): string {
            root.prevTrack();
            return "ok";
        }
        function status(): string {
            return JSON.stringify({
                hasPlayer: root.hasPlayer,
                playing: root.playing,
                title: root.title,
                artist: root.artist,
                position: Math.round(root.position),
                length: Math.round(root.length),
                volume: Math.round(root.volume * 100)
            });
        }
    }
}
