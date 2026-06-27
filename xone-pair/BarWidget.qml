import QtQuick
import Quickshell
import qs.Commons
import qs.Services.UI
import qs.Widgets

// Bar indicator: gamepad icon in a capsule, with a connected-count badge.
// Modeled on the Catwalk plugin's BarWidget.
Item {
  id: root

  property var pluginApi: null
  property ShellScreen screen
  property string widgetId: ""
  property string section: ""
  property int sectionWidgetIndex: -1
  property int sectionWidgetsCount: 0

  // Per-screen bar geometry
  readonly property string screenName: screen?.name ?? ""
  readonly property string barPosition: Settings.getBarPositionForScreen(screenName)
  readonly property bool barIsVertical: barPosition === "left" || barPosition === "right"
  readonly property real capsuleHeight: Style.getCapsuleHeightForScreen(screenName)

  // --- Plugin state ---
  readonly property var main: pluginApi?.mainInstance ?? null
  readonly property bool donglePresent: main?.donglePresent ?? false
  readonly property int controllerCount: main?.controllerCount ?? 0
  readonly property bool pairing: main?.pairing ?? false
  readonly property int pairingSecondsLeft: main?.pairingSecondsLeft ?? 0
  readonly property bool showWhenNoDongle: main?.showWhenNoDongle ?? false

  readonly property bool shouldShow: donglePresent || showWhenNoDongle

  // Collapse fully when hidden so the bar reclaims the space.
  visible: shouldShow
  implicitWidth: shouldShow ? contentWidth : 0
  implicitHeight: capsuleHeight

  readonly property real contentWidth: barIsVertical ? capsuleHeight : Math.round(capsuleHeight + Style.marginXS * 2)

  property color iconColor: {
    if (!donglePresent)
      return Color.mOnSurfaceVariant;
    if (pairing)
      return Color.mPrimary;
    if (controllerCount > 0)
      return Color.mPrimary;
    return Color.mOnSurfaceVariant;
  }

  property string tooltipText: {
    if (!pluginApi)
      return "";
    if (!donglePresent)
      return main?.tr("tooltip.noDongle") ?? "Adapter not detected";
    if (pairing)
      return main?.tr("tooltip.pairing", { "seconds": pairingSecondsLeft }) ?? "Pairing…";
    if (controllerCount > 0)
      return main?.tr("tooltip.connected", { "count": controllerCount }) ?? (controllerCount + " connected");
    return main?.tr("tooltip.none") ?? "No controllers connected";
  }

  function openPanel() {
    if (pluginApi)
      pluginApi.openPanel(root.screen);
  }

  Rectangle {
    id: visualCapsule
    x: Style.pixelAlignCenter(parent.width, width)
    y: Style.pixelAlignCenter(parent.height, height)
    width: root.contentWidth
    height: root.capsuleHeight
    radius: Math.min(Style.iRadiusL, width / 2)
    color: mouseArea.containsMouse ? Color.mHover : Style.capsuleColor
    border.color: Style.capsuleBorderColor
    border.width: Style.capsuleBorderWidth

    // Blink while pairing to draw attention.
    SequentialAnimation on opacity {
      running: root.pairing
      loops: Animation.Infinite
      alwaysRunToEnd: true
      NumberAnimation { to: 0.45; duration: 600; easing.type: Easing.InOutQuad }
      NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
    }
    // Reset opacity when not pairing.
    onPairingChanged: if (!root.pairing) opacity = 1.0
    property bool pairing: root.pairing

    Behavior on color {
      ColorAnimation { duration: Style.animationNormal; easing.type: Easing.InOutQuad }
    }

    NIcon {
      anchors.centerIn: parent
      icon: "device-gamepad-2"
      color: root.iconColor
      pointSize: Style.fontSizeL
    }

    // Connected-count badge
    Rectangle {
      visible: root.controllerCount > 0 && !root.pairing
      width: Math.max(badge.implicitWidth + Style.marginXXS * 2, height)
      height: Style.fontSizeXS + Style.marginXXS
      radius: height / 2
      color: Color.mPrimary
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.rightMargin: -Style.marginXXS
      anchors.topMargin: -Style.marginXXS

      NText {
        id: badge
        anchors.centerIn: parent
        text: root.controllerCount
        color: Color.mOnPrimary
        pointSize: Style.fontSizeXS
        font.weight: Font.Bold
      }
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    onEntered: {
      if (root.tooltipText)
        TooltipService.show(root, root.tooltipText, BarService.getTooltipDirection());
    }
    onExited: TooltipService.hide()
    onClicked: {
      TooltipService.hide();
      root.openPanel();
    }
  }
}
