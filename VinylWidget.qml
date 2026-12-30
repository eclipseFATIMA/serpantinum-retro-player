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

    readonly property bool isPlaying: root.previewMode ? true : (mainObj ? mainObj.playing : false)
    readonly property bool hasPlayer: root.previewMode ? true : (mainObj ? mainObj.hasPlayer : false)
    readonly property string trackTitle: root.previewMode
        ? "Midnight City"
        : ((mainObj && mainObj.title !== "") ? mainObj.title : (plugin ? plugin.t("no_media", "Nothing Playing") : "Nothing Playing"))
    readonly property string trackArtist: root.previewMode
        ? "M83 · Hurry Up, We're Dreaming"
        : ((mainObj && mainObj.artist !== "") ? mainObj.artist : (plugin ? plugin.t("click_arm", "Click tonearm to play") : "Click tonearm to play"))
    readonly property string artUrl: root.previewMode ? "" : (mainObj ? mainObj.artUrl : "")
    readonly property real posSec: root.previewMode ? 108 : (mainObj ? mainObj.position : 0)
    readonly property real lenSec: root.previewMode ? 243 : (mainObj ? mainObj.length : 0)
    readonly property real prog: root.previewMode ? 0.44 : (mainObj ? mainObj.progress : 0)
    readonly property real degPerSec: mainObj ? mainObj.vinylDegPerSec : 38.0
    readonly property color accent: RH.pickAccent(root.themeObj, mainObj ? mainObj.accentKey : "mauve")

    readonly property bool wideMode: root.width >= root.height * 1.28 && (root.showTrackInfo || root.showControls)
    readonly property real pad: Math.max(10, Math.round(Math.min(root.width, root.height) * 0.055))
    readonly property real discSize: root.wideMode
        ? Math.max(84, Math.floor(Math.min((root.height - root.pad * 2) * 0.92, (root.width - root.pad * 2) * 0.46)))
        : Math.max(84, Math.floor(Math.min((root.width - root.pad * 2) * 0.78, (root.height - root.pad * 2) * 0.90)))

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

        // Scroll anywhere over turntable for volume or seek
        WheelHandler {
            enabled: !root.previewMode
            onWheel: function(ev) {
                if (root.mainObj) {
                    var shift = (ev.modifiers & Qt.ShiftModifier) !== 0;
                    root.mainObj.handleWheel(ev.angleDelta.y, shift);
                }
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

                                // Deep vinyl base
                                ctx.fillStyle = "#121319";
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.fill();

                                // Subtle outer bevel rim
                                ctx.strokeStyle = "rgba(255,255,255,0.10)";
                                ctx.lineWidth = 1.2;
                                ctx.beginPath();
                                ctx.arc(cx, cy, r - 1, 0, Math.PI * 2);
                                ctx.stroke();

                                // Fine concentric micro-grooves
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

                                // Lead-out inner groove ring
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

                            // Fallback retro record label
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

                            // Circular masked MPRIS album art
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
                                    color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                                }
                            }
                        }
                    }

                    // Static specular light reflection over spinning vinyl (stays fixed in space!)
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

                            // Dual opposite diagonal specular wedges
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

                    // Click platter to play/pause
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: if (!root.previewMode && root.mainObj) root.mainObj.playPause()
                    }
                }

                // Articulated Tonearm (pivots from top-right of platter stage, stays strictly inside platterStage)
                Item {
                    id: tonearmPivot
                    readonly property real armLen: Math.round(platterStage.discSize * 0.58)
                    width: Math.max(18, Math.round(platterStage.discSize * 0.15))
                    height: width
                    x: Math.min(platterStage.width - width, platterRim.x + platterRim.width - Math.round(width * 0.25))
                    y: Math.max(4, platterRim.y + Math.round(platterStage.discSize * 0.06))
                    z: 10

                    // Subtle vertical tonearm rest clip below pivot
                    Rectangle {
                        width: Math.max(6, Math.round(tonearmPivot.width * 0.36))
                        height: 4
                        radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.round(tonearmPivot.armLen * 0.62)
                        color: root.themeObj ? root.themeObj.surface2 : "#585b70"
                        opacity: 0.75
                    }

                    // Pivot base mount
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

                    // Rotating arm assembly centered on pivot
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

                        // Counterweight (behind pivot)
                        Rectangle {
                            width: Math.max(7, Math.round(tonearmPivot.width * 0.42))
                            height: Math.max(8, Math.round(tonearmPivot.width * 0.44))
                            radius: 3
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: -height - 2
                            color: root.themeObj ? root.themeObj.surface1 : "#45475a"
                        }

                        // Main metallic arm shaft
                        Rectangle {
                            id: armShaft
                            width: Math.max(3, Math.round(tonearmPivot.width * 0.16))
                            height: Math.round(tonearmPivot.armLen * 0.80)
                            radius: width / 2
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 0
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        }

                        // Angled headshell & stylus cartridge (tilts inward toward vinyl groove)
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

                                // Cartridge needle tip accent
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

                        // Generous clickable hit area along tonearm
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

            // RIGHT COLUMN: Track Info, Clickable Seek Bar, Transport Buttons (in wide mode)
            ColumnLayout {
                visible: root.wideMode
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                Item { Layout.fillHeight: true }

                // Track title & artist
                ColumnLayout {
                    visible: root.showTrackInfo
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            width: 7
                            height: 7
                            radius: 4
                            color: root.isPlaying ? root.accent : (root.themeObj ? root.themeObj.subtext0 : "#a6adc8")
                        }

                        PluginText {
                            text: root.isPlaying
                                ? (plugin ? plugin.t("st_playing", "NOW SPINNING") : "NOW SPINNING")
                                : (plugin ? plugin.t("st_paused", "PAUSED") : "PAUSED")
                            textFormat: Text.PlainText
                            font.pixelSize: 10
                            font.bold: true
                            color: root.isPlaying ? root.accent : (root.themeObj ? root.themeObj.subtext0 : "#a6adc8")
                        }
                    }

                    PluginText {
                        Layout.fillWidth: true
                        text: root.trackTitle
                        textFormat: Text.PlainText
                        font.pixelSize: 15
                        font.bold: true
                        color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        elide: Text.ElideRight
                    }

                    PluginText {
                        Layout.fillWidth: true
                        text: root.trackArtist
                        textFormat: Text.PlainText
                        font.pixelSize: 12
                        color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        elide: Text.ElideRight
                    }
                }

                // Interactive Progress Bar
                ColumnLayout {
                    visible: root.showTrackInfo
                    Layout.fillWidth: true
                    spacing: 4

                    Item {
                        Layout.fillWidth: true
                        height: 14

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

                    RowLayout {
                        Layout.fillWidth: true

                        PluginText {
                            text: RH.formatTime(root.posSec)
                            textFormat: Text.PlainText
                            font.pixelSize: 10
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        }

                        Item { Layout.fillWidth: true }

                        PluginText {
                            text: root.lenSec > 0 ? RH.formatTime(root.lenSec) : "--:--"
                            textFormat: Text.PlainText
                            font.pixelSize: 10
                            color: root.themeObj ? root.themeObj.subtext0 : "#a6adc8"
                        }
                    }
                }

                // Tactile Transport Buttons
                RowLayout {
                    visible: root.showControls
                    Layout.fillWidth: true
                    spacing: 7

                    // Previous
                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: root.themeObj ? root.themeObj.borderRadius : 10
                        color: prevMouse.containsMouse && !root.previewMode
                            ? (root.themeObj ? root.themeObj.surface2 : "#585b70")
                            : (root.themeObj ? root.themeObj.surface1 : "#45475a")

                        PluginIcon {
                            anchors.centerIn: parent
                            text: "󰒮"
                            font.pixelSize: 15
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!root.previewMode && root.mainObj) root.mainObj.prevTrack()
                        }
                    }

                    // Play / Pause
                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: root.themeObj ? root.themeObj.borderRadius : 10
                        color: root.isPlaying
                            ? root.accent
                            : (playMouse.containsMouse && !root.previewMode
                                ? (root.themeObj ? root.themeObj.surface2 : "#585b70")
                                : (root.themeObj ? root.themeObj.surface1 : "#45475a"))

                        PluginIcon {
                            anchors.centerIn: parent
                            text: root.isPlaying ? "󰏤" : "󰐊"
                            font.pixelSize: 16
                            color: root.isPlaying
                                ? (root.themeObj ? root.themeObj.base : "#1e1e2e")
                                : (root.themeObj ? root.themeObj.text : "#cdd6f4")
                        }

                        MouseArea {
                            id: playMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!root.previewMode && root.mainObj) root.mainObj.playPause()
                        }
                    }

                    // Next
                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: root.themeObj ? root.themeObj.borderRadius : 10
                        color: nextMouse.containsMouse && !root.previewMode
                            ? (root.themeObj ? root.themeObj.surface2 : "#585b70")
                            : (root.themeObj ? root.themeObj.surface1 : "#45475a")

                        PluginIcon {
                            anchors.centerIn: parent
                            text: "󰒭"
                            font.pixelSize: 15
                            color: root.themeObj ? root.themeObj.text : "#cdd6f4"
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.previewMode ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: if (!root.previewMode && root.mainObj) root.mainObj.nextTrack()
                        }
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
            height: 24
            radius: 12
            color: root.themeObj ? root.themeObj.surface1 : "#45475a"

            Row {
                id: fbRow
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
