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
    readonly property bool canMedia: root.previewMode ? true : (mainObj ? mainObj.canMedia : false)

    readonly property bool isPlaying: root.previewMode ? true : (mainObj ? mainObj.playing : false)
    readonly property string trackTitle: {
        if (root.previewMode) return "Nightcall";
        if (!root.canMedia) return plugin ? plugin.t("no_media_perm", "Media access disabled") : "Media access disabled";
        if (mainObj && mainObj.title !== "") return mainObj.title;
        return plugin ? plugin.t("no_media", "Nothing playing") : "Nothing playing";
    }
    readonly property string trackArtist: {
        if (root.previewMode) return "Kavinsky · OutRun";
        if (!root.canMedia) return plugin ? plugin.t("no_media_perm_desc", "Allow media permission") : "Allow media permission";
        if (mainObj && mainObj.artist !== "") return mainObj.artist;
        return plugin ? plugin.t("tap_tape", "Tap tape to play") : "Tap tape to play";
    }
    readonly property string artUrl: root.previewMode ? "" : (mainObj ? mainObj.artUrl : "")
    readonly property real posSec: root.previewMode ? 114 : (mainObj ? mainObj.position : 0)
    readonly property real lenSec: root.previewMode ? 258 : (mainObj ? mainObj.length : 0)
    readonly property real prog: root.previewMode ? 0.44 : (mainObj ? mainObj.progress : 0)
    readonly property real degPerSec: mainObj ? mainObj.reelDegPerSec : 62.0
    readonly property color accent: RH.pickAccent(root.themeObj, mainObj ? mainObj.accentKey : "mauve")

    readonly property real uiScale: Math.max(0.85, Math.min(1.75, Math.min(root.width / 370.0, root.height / 230.0)))
    readonly property real pad: Math.max(11, Math.round(Math.min(root.width, root.height) * 0.06))
    readonly property int btnSize: Math.max(26, Math.min(48, Math.round(30 * root.uiScale)))
    readonly property int btnIconSize: Math.max(13, Math.min(24, Math.round(15 * root.uiScale)))

    onProgChanged: tapePackCanvas.requestPaint()
    onAccentChanged: tapePackCanvas.requestPaint()

    readonly property real effectiveBgAlpha: {
        if (!root.themeObj) return Math.max(0.0, Math.min(1.0, root.surfaceOpacity));
        var themeAlpha = root.themeObj.elementOpacity !== undefined ? root.themeObj.elementOpacity : 1.0;
        return Math.max(0.0, Math.min(1.0, themeAlpha * root.surfaceOpacity));
    }

    WheelStepper {
        id: wheelStepper
        onStepped: function(delta) {
            if (!root.previewMode && root.mainObj) root.mainObj.handleWheelStep(delta);
        }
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
                width: Math.max(5, Math.round(6 * root.uiScale))
                height: width
                radius: width / 2
                x: modelData.ax === 0 ? 7 : (parent.width - width - 7)
                y: modelData.ay === 0 ? 7 : (parent.height - height - 7)
                color: root.themeObj ? root.themeObj.surface2 : "#585b70"
                opacity: 0.65 * root.surfaceOpacity
            }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            enabled: !root.previewMode
            onWheel: function(ev) {
                wheelStepper.feed(ev.angleDelta.y);
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.pad
            spacing: Math.max(6, Math.round(8 * root.uiScale))

            // 1. Cassette Paper Label Header
            Rectangle {
                visible: root.showTrackInfo
                Layout.fillWidth: true
                implicitHeight: labelRow.implicitHeight + Math.round(14 * root.uiScale)
                radius: Math.min(12, root.themeObj ? root.themeObj.borderRadius : 10)
                color: root.themeObj ? root.themeObj.surface1 : "#45475a"
                clip: true

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.max(3, Math.round(3 * root.uiScale))
                    color: root.accent
                }

                RowLayout {
                    id: labelRow
                    anchors.fill: parent
                    anchors.topMargin: Math.round(8 * root.uiScale)
                    anchors.bottomMargin: Math.round(6 * root.uiScale)
                    anchors.leftMargin: Math.round(9 * root.uiScale)
                    anchors.rightMargin: Math.round(9 * root.uiScale)
                    spacing: Math.round(9 * root.uiScale)

                    Item {
                        width: Math.max(30, Math.round(34 * root.uiScale))
                        height: width

                        Rectangle {
                            anchors.fill: parent
                            radius: Math.round(7 * root.uiScale)
                            color: root.themeObj ? root.themeObj.surface2 : "#585b70"

                            PluginIcon {
                                anchors.centerIn: parent
                                text: "󰥠"
                                font.pixelSize: Math.max(14, Math.round(16 * root.uiScale))
                                color: root.accent
                            }
                        }

                        Rectangle {
                            id: thumbMask
                            anchors.fill: parent
                            radius: Math.round(7 * root.uiScale)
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
                                sourceSize.width: 128
                                sourceSize.height: 128
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 1

                        PluginText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: root.trackTitle
                            textFormat: Text.PlainText
                            font.pixelSize: Math.max(12, Math.round(13 * root.uiScale))
                            font.bold: true
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                            elide: Text.ElideRight
                        }

                        PluginText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: root.trackArtist
                            textFormat: Text.PlainText
                            font.pixelSize: Math.max(10, Math.round(11 * root.uiScale))
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                            elide: Text.ElideRight
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 1

                        PluginText {
                            Layout.alignment: Qt.AlignRight
                            text: plugin ? plugin.t("side_a", "Side A") : "Side A"
                            textFormat: Text.PlainText
                            font.pixelSize: Math.max(9, Math.round(10 * root.uiScale))
                            font.bold: true
                            color: root.accent
                        }

                        PluginText {
                            Layout.alignment: Qt.AlignRight
                            text: RH.formatTime(root.posSec) + (root.lenSec > 0 ? (" / " + RH.formatTime(root.lenSec)) : "")
                            textFormat: Text.PlainText
                            font.pixelSize: Math.max(9, Math.round(10 * root.uiScale))
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        }
                    }
                }
            }

            // 2. Central Recessed Tape Window with Two Spinning Reels (consistent light hubs on dark window)
            Rectangle {
                id: tapeWindow
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 58
                radius: Math.min(12, root.themeObj ? root.themeObj.borderRadius : 10)
                color: "#111219"
                clip: true

                readonly property real reelHubSize: Math.max(28, Math.min(68, Math.round(height * 0.62)))
                readonly property real leftCx: Math.round(width * 0.27)
                readonly property real rightCx: Math.round(width * 0.73)
                readonly property real cy: Math.round(height * 0.50)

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

                        ctx.fillStyle = "#26232d";
                        ctx.beginPath();
                        ctx.arc(tapeWindow.leftCx, cy, leftR, 0, Math.PI * 2);
                        ctx.fill();
                        ctx.beginPath();
                        ctx.arc(tapeWindow.rightCx, cy, rightR, 0, Math.PI * 2);
                        ctx.fill();

                        ctx.strokeStyle = "rgba(255,255,255,0.12)";
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.arc(tapeWindow.leftCx, cy, leftR, 0, Math.PI * 2);
                        ctx.stroke();
                        ctx.beginPath();
                        ctx.arc(tapeWindow.rightCx, cy, rightR, 0, Math.PI * 2);
                        ctx.stroke();

                        var midX = width / 2;
                        ctx.strokeStyle = "rgba(255,255,255,0.18)";
                        ctx.lineWidth = 1;
                        for (var t = -2; t <= 2; t++) {
                            var tx = midX + t * Math.max(7, Math.round(9 * root.uiScale));
                            var th = (t === 0) ? Math.round(9 * root.uiScale) : Math.round(5 * root.uiScale);
                            ctx.beginPath();
                            ctx.moveTo(tx, cy - th / 2);
                            ctx.lineTo(tx, cy + th / 2);
                            ctx.stroke();
                        }

                        ctx.strokeStyle = Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.45);
                        ctx.lineWidth = 1.5;
                        ctx.beginPath();
                        ctx.moveTo(tapeWindow.leftCx, cy + leftR - 1);
                        ctx.lineTo(tapeWindow.rightCx, cy + rightR - 1);
                        ctx.stroke();
                    }
                }

                FrameAnimation {
                    running: root.visible && !root.previewMode && root.isPlaying
                    onTriggered: {
                        var delta = Math.min(frameTime, 0.1) * root.degPerSec;
                        leftReel.rotation = (leftReel.rotation - delta) % 360.0;
                        rightReel.rotation = (rightReel.rotation - delta * 1.12) % 360.0;
                    }
                }

                // Left Toothed Spool Hub (fixed high-contrast light metallic color on dark #111219 window)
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

                        ctx.fillStyle = "#e6e9f4";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, 0, Math.PI * 2);
                        ctx.fill();

                        ctx.fillStyle = "#111219";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r * 0.56, 0, Math.PI * 2);
                        ctx.fill();

                        ctx.fillStyle = "#e6e9f4";
                        var toothW = Math.max(2.6, r * 0.16);
                        for (var i = 0; i < 6; i++) {
                            var a = (i * Math.PI * 2) / 6;
                            ctx.save();
                            ctx.translate(cx, cy);
                            ctx.rotate(a);
                            ctx.fillRect(-toothW / 2, -r * 0.62, toothW, r * 0.28);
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

                        ctx.fillStyle = "#e6e9f4";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, 0, Math.PI * 2);
                        ctx.fill();

                        ctx.fillStyle = "#111219";
                        ctx.beginPath();
                        ctx.arc(cx, cy, r * 0.56, 0, Math.PI * 2);
                        ctx.fill();

                        ctx.fillStyle = "#e6e9f4";
                        var toothW = Math.max(2.6, r * 0.16);
                        for (var i = 0; i < 6; i++) {
                            var a = (i * Math.PI * 2) / 6;
                            ctx.save();
                            ctx.translate(cx, cy);
                            ctx.rotate(a);
                            ctx.fillRect(-toothW / 2, -r * 0.62, toothW, r * 0.28);
                            ctx.restore();
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: if (!root.previewMode && root.mainObj) root.mainObj.playPause()
                }
            }

            // 3. SDK PluginIconButton transport + clickable seek bar
            RowLayout {
                visible: root.showControls
                Layout.fillWidth: true
                spacing: Math.max(6, Math.round(8 * root.uiScale))

                Row {
                    spacing: Math.max(4, Math.round(5 * root.uiScale))

                    PluginIconButton {
                        size: root.btnSize
                        icon: "󰒮"
                        iconFontSize: root.btnIconSize
                        accentColor: root.themeObj ? root.themeObj.surface1 : "#45475a"
                        textColor: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        enabled: !root.previewMode && root.canMedia
                        onClicked: if (root.mainObj) root.mainObj.prevTrack()
                    }

                    PluginIconButton {
                        size: root.btnSize
                        icon: root.isPlaying ? "󰏤" : "󰐊"
                        iconFontSize: root.btnIconSize + 1
                        accentColor: root.isPlaying ? root.accent : (root.themeObj ? root.themeObj.surface1 : "#45475a")
                        textColor: root.isPlaying
                            ? (root.themeObj ? root.themeObj.base : "#1e1e2e")
                            : (root.themeObj ? root.themeObj.text : "#cdd6f4")
                        enabled: !root.previewMode && root.canMedia
                        onClicked: if (root.mainObj) root.mainObj.playPause()
                    }

                    PluginIconButton {
                        size: root.btnSize
                        icon: "󰒭"
                        iconFontSize: root.btnIconSize
                        accentColor: root.themeObj ? root.themeObj.surface1 : "#45475a"
                        textColor: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        enabled: !root.previewMode && root.canMedia
                        onClicked: if (root.mainObj) root.mainObj.nextTrack()
                    }
                }

                Item {
                    Layout.fillWidth: true
                    height: Math.max(18, Math.round(20 * root.uiScale))

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: Math.max(4, Math.round(5 * root.uiScale))
                        radius: Math.round(height / 2)
                        color: root.themeObj ? root.themeObj.surface1 : "#45475a"

                        Rectangle {
                            height: parent.height
                            width: Math.round(parent.width * Math.max(0, Math.min(1, root.prog)))
                            radius: parent.radius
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
            height: Math.max(22, Math.round(24 * root.uiScale))
            radius: Math.round(height / 2)
            color: root.themeObj ? root.themeObj.surface1 : "#45475a"

            Row {
                id: cFbRow
                anchors.centerIn: parent
                spacing: 5

                PluginIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.mainObj ? root.mainObj.feedbackIcon : ""
                    font.pixelSize: Math.max(11, Math.round(12 * root.uiScale))
                    color: root.accent
                }

                PluginText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.mainObj ? root.mainObj.feedbackText : ""
                    textFormat: Text.PlainText
                    font.pixelSize: Math.max(10, Math.round(11 * root.uiScale))
                    font.bold: true
                    color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                }
            }
        }
    }
}
