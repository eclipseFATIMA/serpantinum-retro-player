import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.sdk
import qs.reusables
import "RetroHelpers.js" as RH

Widget {
    id: root

    // Serpantinum binds the widget editor's Opacity slider to `surfaceOpacity`
    // so only the background card fades while the vinyl turntable & controls stay 100% opaque.
    property real surfaceOpacity: 1.0

    property bool showTrackInfo: true
    property bool showControls: true

    minWidth: 180
    minHeight: 170
    maxWidth: 680
    maxHeight: 460
    minAspect: 0.75
    maxAspect: 3.0

    readonly property var mainObj: plugin ? plugin.main : null
    readonly property var themeObj: plugin ? plugin.theme : null
    readonly property bool canMedia: root.previewMode ? true : (mainObj ? mainObj.canMedia : false)

    readonly property bool isPlaying: root.previewMode ? true : (mainObj ? mainObj.playing : false)
    readonly property bool hasPlayer: root.previewMode ? true : (mainObj ? mainObj.hasPlayer : false)
    readonly property string trackTitle: {
        if (root.previewMode) return "Midnight City";
        if (!root.canMedia) return plugin ? plugin.t("no_media_perm", "Media access disabled") : "Media access disabled";
        if (mainObj && mainObj.title !== "") return mainObj.title;
        return plugin ? plugin.t("no_media", "Nothing playing") : "Nothing playing";
    }
    readonly property string trackArtist: {
        if (root.previewMode) return "M83 · Hurry Up, We're Dreaming";
        if (!root.canMedia) return plugin ? plugin.t("no_media_perm_desc", "Allow media permission") : "Allow media permission";
        if (mainObj && mainObj.artist !== "") return mainObj.artist;
        return plugin ? plugin.t("click_arm", "Click arm to play") : "Click arm to play";
    }
    readonly property string artUrl: root.previewMode ? "" : (mainObj ? mainObj.artUrl : "")
    readonly property real posSec: root.previewMode ? 108 : (mainObj ? mainObj.position : 0)
    readonly property real lenSec: root.previewMode ? 243 : (mainObj ? mainObj.length : 0)
    readonly property real prog: root.previewMode ? 0.44 : (mainObj ? mainObj.progress : 0)
    readonly property real degPerSec: mainObj ? mainObj.vinylDegPerSec : 38.0
    readonly property color accent: RH.pickAccent(root.themeObj, mainObj ? mainObj.accentKey : "mauve")

    readonly property bool wideMode: root.width >= root.height * 1.28 && (root.showTrackInfo || root.showControls)
    readonly property real uiScale: Math.max(0.85, Math.min(1.75, Math.min(root.width / 370.0, root.height / 230.0)))
    readonly property real pad: Math.max(10, Math.round(Math.min(root.width, root.height) * 0.055))
    readonly property real discSize: root.wideMode
        ? Math.max(84, Math.floor(Math.min((root.height - root.pad * 2) * 0.92, (root.width - root.pad * 2) * 0.46)))
        : Math.max(84, Math.floor(Math.min((root.width - root.pad * 2) * 0.78, (root.height - root.pad * 2) * 0.90)))

    readonly property int btnSize: Math.max(28, Math.min(54, Math.round(32 * root.uiScale)))
    readonly property int btnIconSize: Math.max(14, Math.min(26, Math.round(16 * root.uiScale)))

    // Tonearm rests vertically at 0° beside the platter when paused (never enters right column),
    // and swings LEFT (+14°..+30° clockwise in QML coords) onto the vinyl grooves while playing.
    readonly property real tonearmAngle: {
        if (!root.isPlaying) return 0.0;
        return 14.0 + Math.max(0, Math.min(1, root.prog)) * 16.0;
    }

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
        id: deckBody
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

        // Scroll anywhere over turntable for volume or seek (mouse & touchpad on Wayland)
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            enabled: !root.previewMode
            onWheel: function(ev) {
                wheelStepper.feed(ev.angleDelta.y);
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.pad
            spacing: Math.max(10, Math.round(root.pad * 1.1))

            // LEFT / CENTER: Turntable Platter + Spinning Vinyl + Articulated Tonearm
            Item {
                id: platterStage
                Layout.fillHeight: true
                Layout.fillWidth: !root.wideMode
                Layout.preferredWidth: root.wideMode ? Math.round(root.discSize + Math.max(24, root.discSize * 0.18)) : -1

                readonly property real discSize: root.discSize

                // Outer machined platter ring
                Rectangle {
                    id: platterRim
                    width: platterStage.discSize + 8
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: root.wideMode ? 0 : Math.max(0, Math.round((parent.width - width - Math.max(16, platterStage.discSize * 0.12)) / 2))
                    color: root.themeObj ? root.themeObj.surface1 : "#45475a"

                    // Subtle accent glow when playing
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width + 6
                        height: width
                        radius: width / 2
                        z: -1
                        color: root.accent
                        opacity: root.isPlaying ? 0.22 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 400 } }
                    }

                    // Spinning Vinyl Disc (GPU rotation, 0 Canvas redraws per frame!)
                    Item {
                        id: spinningDisc
                        width: platterStage.discSize
                        height: width
                        anchors.centerIn: parent

                        FrameAnimation {
                            running: root.visible && !root.previewMode && root.isPlaying
                            onTriggered: {
                                spinningDisc.rotation = (spinningDisc.rotation + Math.min(frameTime, 0.1) * root.degPerSec) % 360.0;
                            }
                        }

                        // Pre-rendered vinyl grooves & center ring (painted once on resize)
                        Canvas {
                            id: groovesCanvas
                            anchors.fill: parent
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onVisibleChanged: if (visible) requestPaint()

                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                if (width < 20) return;
                                var cx = width / 2;
                                var cy = height / 2;
                                var r = width / 2 - 1;

                                ctx.fillStyle = "#121319";
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.fill();

                                ctx.strokeStyle = "rgba(255,255,255,0.10)";
                                ctx.lineWidth = 1.2;
                                ctx.beginPath();
                                ctx.arc(cx, cy, r - 1, 0, Math.PI * 2);
                                ctx.stroke();

                                var innerR = r * 0.43;
                                var step = Math.max(2.6, (r - innerR) / 14);
                                for (var gr = innerR + 4; gr < r - 3; gr += step) {
                                    ctx.strokeStyle = (Math.round(gr) % 2 === 0)
                                        ? "rgba(255,255,255,0.065)"
                                        : "rgba(255,255,255,0.03)";
                                    ctx.lineWidth = 0.9;
                                    ctx.beginPath();
                                    ctx.arc(cx, cy, gr, 0, Math.PI * 2);
                                    ctx.stroke();
                                }

                                ctx.strokeStyle = "rgba(255,255,255,0.14)";
                                ctx.lineWidth = 1.2;
                                ctx.beginPath();
                                ctx.arc(cx, cy, innerR + 2, 0, Math.PI * 2);
                                ctx.stroke();
                            }
                        }

                        // Circular Center Label (MPRIS Album Art or Stylized Retro Label)
                        Item {
                            id: labelWrap
                            width: Math.round(spinningDisc.width * 0.43)
                            height: width
                            anchors.centerIn: parent

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: root.accent

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.round(parent.width * 0.78)
                                    height: width
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: 1
                                    border.color: Qt.rgba(0, 0, 0, 0.22)
                                }

                                PluginIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.topMargin: Math.round(parent.height * 0.14)
                                    text: "󰎈"
                                    font.pixelSize: Math.max(10, Math.round(parent.width * 0.24))
                                    color: root.themeObj ? root.themeObj.base : "#1e1e2e"
                                }
                            }

                            Rectangle {
                                id: artMask
                                anchors.fill: parent
                                radius: width / 2
                                visible: false
                                layer.enabled: artImg.status === Image.Ready
                            }

                            Item {
                                anchors.fill: parent
                                visible: artImg.status === Image.Ready
                                layer.enabled: artImg.status === Image.Ready
                                layer.effect: MultiEffect {
                                    maskEnabled: true
                                    maskSource: artMask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1.0
                                }

                                Image {
                                    id: artImg
                                    anchors.fill: parent
                                    source: root.artUrl
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                    sourceSize.width: 256
                                    sourceSize.height: 256
                                }
                            }

                            // Center metallic spindle hole & pin
                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.max(8, Math.round(labelWrap.width * 0.18))
                                height: width
                                radius: width / 2
                                color: "#14151c"

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.max(4, Math.round(parent.width * 0.55))
                                    height: width
                                    radius: width / 2
                                    color: "#e6e9f4"
                                }
                            }
                        }
                    }

                    // Static specular light reflection over spinning vinyl
                    Canvas {
                        id: sheenCanvas
                        width: platterStage.discSize
                        height: width
                        anchors.centerIn: parent
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onVisibleChanged: if (visible) requestPaint()

                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            if (width < 20) return;
                            var cx = width / 2;
                            var cy = height / 2;
                            var r = width / 2 - 2;
                            var ir = r * 0.44;

                            var angles = [[-0.95, -0.45], [2.18, 2.68]];
                            for (var i = 0; i < angles.length; i++) {
                                ctx.save();
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, angles[i][0], angles[i][1]);
                                ctx.arc(cx, cy, ir, angles[i][1], angles[i][0], true);
                                ctx.closePath();
                                ctx.fillStyle = "rgba(255,255,255,0.06)";
                                ctx.fill();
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

                // Articulated Tonearm (pivots from top-right of platter stage)
                Item {
                    id: tonearmPivot
                    readonly property real armLen: Math.round(platterStage.discSize * 0.58)
                    width: Math.max(18, Math.round(platterStage.discSize * 0.15))
                    height: width
                    x: Math.min(platterStage.width - width, platterRim.x + platterRim.width - Math.round(width * 0.25))
                    y: Math.max(4, platterRim.y + Math.round(platterStage.discSize * 0.06))
                    z: 10

                    Rectangle {
                        width: Math.max(6, Math.round(tonearmPivot.width * 0.36))
                        height: 4
                        radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.round(tonearmPivot.armLen * 0.62)
                        color: root.themeObj ? root.themeObj.surface2 : "#585b70"
                        opacity: 0.75
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: root.themeObj ? root.themeObj.surface2 : "#585b70"

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.round(parent.width * 0.52)
                            height: width
                            radius: width / 2
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        }
                    }

                    Item {
                        id: tonearmRotator
                        width: 2
                        height: 2
                        anchors.centerIn: parent
                        rotation: root.tonearmAngle

                        Behavior on rotation {
                            enabled: root.visible && !root.previewMode
                            NumberAnimation { duration: 480; easing.type: Easing.OutCubic }
                        }

                        Rectangle {
                            width: Math.max(7, Math.round(tonearmPivot.width * 0.42))
                            height: Math.max(8, Math.round(tonearmPivot.width * 0.44))
                            radius: 3
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: -height - 2
                            color: root.themeObj ? root.themeObj.surface1 : "#45475a"
                        }

                        Rectangle {
                            id: armShaft
                            width: Math.max(3, Math.round(tonearmPivot.width * 0.16))
                            height: Math.round(tonearmPivot.armLen * 0.80)
                            radius: width / 2
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 0
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        }

                        Item {
                            x: 1
                            y: armShaft.height - 2
                            rotation: 18

                            Rectangle {
                                width: Math.max(8, Math.round(tonearmPivot.width * 0.42))
                                height: Math.max(13, Math.round(tonearmPivot.armLen * 0.22))
                                radius: 3
                                x: -Math.round(width / 2)
                                y: 0
                                color: root.isPlaying ? root.accent : (root.themeObj ? root.themeObj.surface2 : "#585b70")

                                Rectangle {
                                    width: Math.max(2, Math.round(parent.width * 0.34))
                                    height: 4
                                    radius: 1
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 2
                                    color: root.themeObj ? root.themeObj.base : "#1e1e2e"
                                }
                            }
                        }

                        MouseArea {
                            x: -14
                            y: -10
                            width: 28
                            height: tonearmPivot.armLen + 20
                            cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!root.previewMode && root.mainObj) root.mainObj.playPause()
                        }
                    }
                }
            }

            // RIGHT COLUMN: Track Info, Clickable Seek Bar, SDK PluginIconButton Controls
            ColumnLayout {
                visible: root.wideMode
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                spacing: Math.max(6, Math.round(8 * root.uiScale))

                Item { Layout.fillHeight: true }

                ColumnLayout {
                    visible: root.showTrackInfo
                    Layout.fillWidth: true
                    spacing: Math.max(2, Math.round(3 * root.uiScale))

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * root.uiScale)

                        Rectangle {
                            width: Math.max(6, Math.round(7 * root.uiScale))
                            height: width
                            radius: width / 2
                            color: root.isPlaying ? root.accent : (root.themeObj ? root.themeObj.subtext0 : "#a6adc8")
                        }

                        PluginText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: root.isPlaying
                                ? (plugin ? plugin.t("st_playing", "Now spinning") : "Now spinning")
                                : (plugin ? plugin.t("st_paused", "Paused") : "Paused")
                            textFormat: Text.PlainText
                            font.pixelSize: Math.max(9, Math.round(10 * root.uiScale))
                            font.bold: true
                            color: root.isPlaying ? root.accent : (root.themeObj ? root.themeObj.subtext0 : "#a6adc8")
                            elide: Text.ElideRight
                        }
                    }

                    PluginText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: root.trackTitle
                        textFormat: Text.PlainText
                        font.pixelSize: Math.max(13, Math.round(15 * root.uiScale))
                        font.bold: true
                        color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        elide: Text.ElideRight
                    }

                    PluginText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: root.trackArtist
                        textFormat: Text.PlainText
                        font.pixelSize: Math.max(11, Math.round(12 * root.uiScale))
                        color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }

                // Interactive Progress Bar
                ColumnLayout {
                    visible: root.showTrackInfo
                    Layout.fillWidth: true
                    spacing: Math.max(3, Math.round(4 * root.uiScale))

                    Item {
                        Layout.fillWidth: true
                        height: Math.max(12, Math.round(14 * root.uiScale))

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

                    RowLayout {
                        Layout.fillWidth: true

                        PluginText {
                            text: RH.formatTime(root.posSec)
                            textFormat: Text.PlainText
                            font.pixelSize: Math.max(9, Math.round(10 * root.uiScale))
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        }

                        Item { Layout.fillWidth: true }

                        PluginText {
                            text: root.lenSec > 0 ? RH.formatTime(root.lenSec) : "--:--"
                            textFormat: Text.PlainText
                            font.pixelSize: Math.max(9, Math.round(10 * root.uiScale))
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        }
                    }
                }

                // SDK PluginIconButton transport controls
                RowLayout {
                    visible: root.showControls
                    Layout.fillWidth: true
                    spacing: Math.max(6, Math.round(7 * root.uiScale))

                    PluginIconButton {
                        Layout.fillWidth: true
                        size: root.btnSize
                        icon: "󰒮"
                        iconFontSize: root.btnIconSize
                        accentColor: root.themeObj ? root.themeObj.surface1 : "#45475a"
                        textColor: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        enabled: !root.previewMode && root.canMedia
                        onClicked: if (root.mainObj) root.mainObj.prevTrack()
                    }

                    PluginIconButton {
                        Layout.fillWidth: true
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
                        Layout.fillWidth: true
                        size: root.btnSize
                        icon: "󰒭"
                        iconFontSize: root.btnIconSize
                        accentColor: root.themeObj ? root.themeObj.surface1 : "#45475a"
                        textColor: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        enabled: !root.previewMode && root.canMedia
                        onClicked: if (root.mainObj) root.mainObj.nextTrack()
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }

        // Brief Volume / Seek feedback overlay pill
        Rectangle {
            visible: !root.previewMode && root.mainObj && root.mainObj.feedbackVisible
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 10
            z: 20
            implicitWidth: fbRow.implicitWidth + 16
            height: Math.max(22, Math.round(24 * root.uiScale))
            radius: Math.round(height / 2)
            color: root.themeObj ? root.themeObj.surface1 : "#45475a"

            Row {
                id: fbRow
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
