import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.sdk
import qs.reusables
import "RetroHelpers.js" as RH

Widget {
    id: root

    // Serpantinum binds the widget editor's Opacity slider to `surfaceOpacity`
    // so only the background fades while the cassette deck & reels stay 100% opaque.
    property real surfaceOpacity: 1.0

    property bool showTrackInfo: true
    property bool showControls: true

    minWidth: 250
    minHeight: 165
    maxWidth: 680
    maxHeight: 420
    minAspect: 1.2
    maxAspect: 2.6

    readonly property var mainObj: plugin ? plugin.main : null
    readonly property var themeObj: plugin ? plugin.theme : null

    readonly property bool isPlaying: root.previewMode ? true : (mainObj ? mainObj.playing : false)
    readonly property string trackTitle: root.previewMode
        ? "Nightcall"
        : ((mainObj && mainObj.title !== "") ? mainObj.title : (plugin ? plugin.t("no_media", "Nothing Playing") : "Nothing Playing"))
    readonly property string trackArtist: root.previewMode
        ? "Kavinsky · OutRun"
        : ((mainObj && mainObj.artist !== "") ? mainObj.artist : (plugin ? plugin.t("tap_tape", "Tap tape to play") : "Tap tape to play"))
    readonly property string artUrl: root.previewMode ? "" : (mainObj ? mainObj.artUrl : "")
    readonly property real posSec: root.previewMode ? 114 : (mainObj ? mainObj.position : 0)
    readonly property real lenSec: root.previewMode ? 258 : (mainObj ? mainObj.length : 0)
    readonly property real prog: root.previewMode ? 0.44 : (mainObj ? mainObj.progress : 0)
    readonly property real degPerSec: mainObj ? mainObj.reelDegPerSec : 62.0
    readonly property color accent: RH.pickAccent(root.themeObj, mainObj ? mainObj.accentKey : "mauve")

    readonly property real pad: Math.max(11, Math.round(Math.min(root.width, root.height) * 0.06))

    onProgChanged: tapePackCanvas.requestPaint()
    onAccentChanged: tapePackCanvas.requestPaint()

    readonly property real effectiveBgAlpha: {
        if (!root.themeObj) return Math.max(0.0, Math.min(1.0, root.surfaceOpacity));
        var themeAlpha = root.themeObj.elementOpacity !== undefined ? root.themeObj.elementOpacity : 1.0;
        return Math.max(0.0, Math.min(1.0, themeAlpha * root.surfaceOpacity));
    }

    Rectangle {
        id: shellBody
        readonly property Item glassBackdropItem: root.surfaceOpacity > 0.01 ? widgetBlur : null
        anchors.fill: parent
        radius: root.themeObj ? root.themeObj.borderRadius : 16
        color: root.themeObj
            ? Qt.rgba(root.themeObj.surface0.r, root.themeObj.surface0.g, root.themeObj.surface0.b, root.effectiveBgAlpha)
            : Qt.rgba(0.12, 0.12, 0.18, root.effectiveBgAlpha)
        clip: true

        WallpaperBlur {
            id: widgetBlur
            z: -1
            anchors.fill: parent
            radius: parent.radius
            opacity: root.surfaceOpacity
            visible: root.surfaceOpacity > 0.01
        }

        // 4 subtle retro cassette shell corner screws
        Repeater {
            model: [
                { ax: 0, ay: 0 }, { ax: 1, ay: 0 },
                { ax: 0, ay: 1 }, { ax: 1, ay: 1 }
            ]
            Rectangle {
                required property var modelData
                width: 6
                height: 6
                radius: 3
                x: modelData.ax === 0 ? 7 : (parent.width - 13)
                y: modelData.ay === 0 ? 7 : (parent.height - 13)
                color: root.themeObj ? root.themeObj.surface2 : "#585b70"
                opacity: 0.65 * root.surfaceOpacity
            }
        }

        WheelHandler {
            enabled: !root.previewMode
            onWheel: function(ev) {
                if (root.mainObj) {
                    var shift = (ev.modifiers & Qt.ShiftModifier) !== 0;
                    root.mainObj.handleWheel(ev.angleDelta.y, shift);
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.pad
            spacing: 8

            // 1. Cassette Paper Label Header
            Rectangle {
                visible: root.showTrackInfo
                Layout.fillWidth: true
                implicitHeight: labelRow.implicitHeight + 14
                radius: Math.min(12, root.themeObj ? root.themeObj.borderRadius : 10)
                color: root.themeObj ? root.themeObj.surface1 : "#45475a"
                clip: true

                // Classic cassette top color stripe
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 3
                    color: root.accent
                }

                RowLayout {
                    id: labelRow
                    anchors.fill: parent
                    anchors.topMargin: 8
                    anchors.bottomMargin: 6
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    spacing: 9

                    // Album art thumbnail
                    Item {
                        width: 34
                        height: 34

                        Rectangle {
                            anchors.fill: parent
                            radius: 7
                            color: root.themeObj ? root.themeObj.surface2 : "#585b70"

                            PluginIcon {
                                anchors.centerIn: parent
                                text: "󰥠"
                                font.pixelSize: 16
                                color: root.accent
                            }
                        }

                        Rectangle {
                            id: thumbMask
                            anchors.fill: parent
                            radius: 7
                            visible: false
                            layer.enabled: thumbImg.status === Image.Ready
                        }

                        Item {
                            anchors.fill: parent
                            visible: thumbImg.status === Image.Ready
                            layer.enabled: thumbImg.status === Image.Ready
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: thumbMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                            }

                            Image {
                                id: thumbImg
                                anchors.fill: parent
                                source: root.artUrl
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                                sourceSize.width: 96
                                sourceSize.height: 96
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        PluginText {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            textFormat: Text.PlainText
                            font.pixelSize: 13
                            font.bold: true
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                            elide: Text.ElideRight
                        }

                        PluginText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            textFormat: Text.PlainText
                            font.pixelSize: 11
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                            elide: Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 1

                        PluginText {
                            Layout.alignment: Qt.AlignRight
                            text: "SIDE A"
                            textFormat: Text.PlainText
                            font.pixelSize: 9
                            font.bold: true
                            color: root.accent
                        }

                        PluginText {
                            Layout.alignment: Qt.AlignRight
                            text: RH.formatTime(root.posSec) + (root.lenSec > 0 ? (" / " + RH.formatTime(root.lenSec)) : "")
                            textFormat: Text.PlainText
                            font.pixelSize: 10
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        }
                    }
                }
            }

            // 2. Central Recessed Tape Window with Two Spinning Reels
            Rectangle {
                id: tapeWindow
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 58
                radius: Math.min(12, root.themeObj ? root.themeObj.borderRadius : 10)
                color: "#111219"
                clip: true

                readonly property real reelHubSize: Math.max(28, Math.min(48, Math.round(height * 0.62)))
                readonly property real leftCx: Math.round(width * 0.27)
                readonly property real rightCx: Math.round(width * 0.73)
                readonly property real cy: Math.round(height * 0.50)

                // Magnetic tape packs around both spools (left shrinks, right grows with progress!)
                Canvas {
                    id: tapePackCanvas
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onVisibleChanged: if (visible) requestPaint()

                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        if (width < 40 || height < 24) return;

                        var p = Math.max(0, Math.min(1, root.prog));
                        var hubR = tapeWindow.reelHubSize / 2;
                        var maxExtra = Math.min(height * 0.44 - hubR, width * 0.16);
                        if (maxExtra < 4) maxExtra = 4;

                        var leftR = hubR + 3 + (1.0 - p) * maxExtra;
                        var rightR = hubR + 3 + p * maxExtra;
                        var cy = tapeWindow.cy;

                        // Magnetic tape brown-charcoal ribbon packs
                        ctx.fillStyle = "#26232d";
                        ctx.beginPath();
                        ctx.arc(tapeWindow.leftCx, cy, leftR, 0, Math.PI * 2);
                        ctx.fill();
                        ctx.beginPath();
                        ctx.arc(tapeWindow.rightCx, cy, rightR, 0, Math.PI * 2);
                        ctx.fill();

                        // Subtle tape edge rings
                        ctx.strokeStyle = "rgba(255,255,255,0.10)";
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.arc(tapeWindow.leftCx, cy, leftR, 0, Math.PI * 2);
                        ctx.stroke();
                        ctx.beginPath();
                        ctx.arc(tapeWindow.rightCx, cy, rightR, 0, Math.PI * 2);
                        ctx.stroke();

                        // Center window measurement ticks
                        var midX = width / 2;
                        ctx.strokeStyle = "rgba(255,255,255,0.16)";
                        ctx.lineWidth = 1;
                        for (var t = -2; t <= 2; t++) {
                            var tx = midX + t * 9;
                            var th = (t === 0) ? 8 : 5;
                            ctx.beginPath();
                            ctx.moveTo(tx, cy - th / 2);
                            ctx.lineTo(tx, cy + th / 2);
                            ctx.stroke();
                        }

                        // Thin moving tape strip across bottom of window
                        ctx.strokeStyle = Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.45);
                        ctx.lineWidth = 1.5;
                        ctx.beginPath();
                        ctx.moveTo(tapeWindow.leftCx, cy + leftR - 1);
                        ctx.lineTo(tapeWindow.rightCx, cy + rightR - 1);
                        ctx.stroke();
                    }
                }

                // Single shared FrameAnimation spinning both toothed cassette hubs ONLY when playing
                FrameAnimation {
                    running: root.visible && !root.previewMode && root.isPlaying
                    onTriggered: {
                        var delta = Math.min(frameTime, 0.1) * root.degPerSec;
                        leftReel.rotation = (leftReel.rotation - delta) % 360.0;
                        rightReel.rotation = (rightReel.rotation - delta * 1.12) % 360.0;
                    }
                }

                // Left Toothed Spool Hub
                Canvas {
                    id: leftReel
                    width: tapeWindow.reelHubSize
                    height: width
                    x: tapeWindow.leftCx - width / 2
                    y: tapeWindow.cy - height / 2
                    onWidthChanged: requestPaint()
                    onVisibleChanged: if (visible) requestPaint()

                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        var cx = width / 2;
                        var cy = height / 2;
                        var r = width / 2 - 1;

                        // Outer hub ring
                        ctx.fillStyle = root.themeObj ? root.themeObj.text : "#cdd6f4";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, 0, Math.PI * 2);
                        ctx.fill();

                        // Inner cutout hole
                        ctx.fillStyle = "#111219";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r * 0.56, 0, Math.PI * 2);
                        ctx.fill();

                        // 6 drive teeth
                        ctx.fillStyle = root.themeObj ? root.themeObj.text : "#cdd6f4";
                        for (var i = 0; i < 6; i++) {
                            var a = (i * Math.PI * 2) / 6;
                            ctx.save();
                            ctx.translate(cx, cy);
                            ctx.rotate(a);
                            ctx.fillRect(-1.6, -r * 0.62, 3.2, r * 0.28);
                            ctx.restore();
                        }
                    }
                }

                // Right Toothed Spool Hub
                Canvas {
                    id: rightReel
                    width: tapeWindow.reelHubSize
                    height: width
                    x: tapeWindow.rightCx - width / 2
                    y: tapeWindow.cy - height / 2
                    onWidthChanged: requestPaint()
                    onVisibleChanged: if (visible) requestPaint()

                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        var cx = width / 2;
                        var cy = height / 2;
                        var r = width / 2 - 1;

                        ctx.fillStyle = root.themeObj ? root.themeObj.text : "#cdd6f4";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, 0, Math.PI * 2);
                        ctx.fill();

                        ctx.fillStyle = "#111219";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r * 0.56, 0, Math.PI * 2);
                        ctx.fill();

                        ctx.fillStyle = root.themeObj ? root.themeObj.text : "#cdd6f4";
                        for (var i = 0; i < 6; i++) {
                            var a = (i * Math.PI * 2) / 6;
                            ctx.save();
                            ctx.translate(cx, cy);
                            ctx.rotate(a);
                            ctx.fillRect(-1.6, -r * 0.62, 3.2, r * 0.28);
                            ctx.restore();
                        }
                    }
                }

                // Click tape window to toggle play/pause
                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: if (!root.previewMode && root.mainObj) root.mainObj.playPause()
                }
            }

            // 3. Interactive Progress Track + Mechanical Deck Buttons
            RowLayout {
                visible: root.showControls
                Layout.fillWidth: true
                spacing: 8

                // Compact deck transport buttons
                Row {
                    spacing: 5

                    Rectangle {
                        width: 30
                        height: 28
                        radius: root.themeObj ? root.themeObj.borderRadius : 8
                        color: cPrevMouse.containsMouse && !root.previewMode
                            ? (root.themeObj ? root.themeObj.surface2 : "#585b70")
                            : (root.themeObj ? root.themeObj.surface1 : "#45475a")

                        PluginIcon {
                            anchors.centerIn: parent
                            text: "󰒮"
                            font.pixelSize: 14
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        }

                        MouseArea {
                            id: cPrevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!root.previewMode && root.mainObj) root.mainObj.prevTrack()
                        }
                    }

                    Rectangle {
                        width: 36
                        height: 28
                        radius: root.themeObj ? root.themeObj.borderRadius : 8
                        color: root.isPlaying
                            ? root.accent
                            : (cPlayMouse.containsMouse && !root.previewMode
                                ? (root.themeObj ? root.themeObj.surface2 : "#585b70")
                                : (root.themeObj ? root.themeObj.surface1 : "#45475a"))

                        PluginIcon {
                            anchors.centerIn: parent
                            text: root.isPlaying ? "󰏤" : "󰐊"
                            font.pixelSize: 15
                            color: root.isPlaying
                                ? (root.themeObj ? root.themeObj.base : "#1e1e2e")
                                : (root.themeObj ? root.themeObj.text : "#cdd6f4")
                        }

                        MouseArea {
                            id: cPlayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!root.previewMode && root.mainObj) root.mainObj.playPause()
                        }
                    }

                    Rectangle {
                        width: 30
                        height: 28
                        radius: root.themeObj ? root.themeObj.borderRadius : 8
                        color: cNextMouse.containsMouse && !root.previewMode
                            ? (root.themeObj ? root.themeObj.surface2 : "#585b70")
                            : (root.themeObj ? root.themeObj.surface1 : "#45475a")

                        PluginIcon {
                            anchors.centerIn: parent
                            text: "󰒭"
                            font.pixelSize: 14
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        }

                        MouseArea {
                            id: cNextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!root.previewMode && root.mainObj) root.mainObj.nextTrack()
                        }
                    }
                }

                // Clickable seek bar
                Item {
                    Layout.fillWidth: true
                    height: 20

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 5
                        radius: 3
                        color: root.themeObj ? root.themeObj.surface1 : "#45475a"

                        Rectangle {
                            height: parent.height
                            width: Math.round(parent.width * Math.max(0, Math.min(1, root.prog)))
                            radius: 3
                            color: root.accent
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.previewMode && root.lenSec > 0
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: function(mouse) {
                            if (root.mainObj && width > 0) root.mainObj.seekRatio(mouse.x / width);
                        }
                    }
                }
            }
        }

        // Brief Volume / Seek feedback pill
        Rectangle {
            visible: !root.previewMode && root.mainObj && root.mainObj.feedbackVisible
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 10
            z: 20
            implicitWidth: cFbRow.implicitWidth + 16
            height: 24
            radius: 12
            color: root.themeObj ? root.themeObj.surface1 : "#45475a"

            Row {
                id: cFbRow
                anchors.centerIn: parent
                spacing: 5

                PluginIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.mainObj ? root.mainObj.feedbackIcon : ""
                    font.pixelSize: 12
                    color: root.accent
                }

                PluginText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.mainObj ? root.mainObj.feedbackText : ""
                    textFormat: Text.PlainText
                    font.pixelSize: 11
                    font.bold: true
                    color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                }
            }
        }
    }
}
