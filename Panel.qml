import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Widgets

// Popup panel: dongle status, connected controllers, and the pairing flow.
// Modeled on the Catwalk plugin's Panel (SmartPanel contract).
Item {
  id: root
  property var pluginApi: null

  // SmartPanel contract
  readonly property var geometryPlaceholder: panelContainer
  readonly property bool allowAttach: true
  property real contentPreferredWidth: 360 * Style.uiScaleRatio
  property real contentPreferredHeight: 380 * Style.uiScaleRatio

  anchors.fill: parent

  readonly property var main: pluginApi?.mainInstance ?? null
  readonly property bool donglePresent: main?.donglePresent ?? false
  readonly property int controllerCount: main?.controllerCount ?? 0
  readonly property var controllers: main?.controllers ?? []
  readonly property bool pairing: main?.pairing ?? false
  readonly property int pairingSecondsLeft: main?.pairingSecondsLeft ?? 0
  readonly property bool pairLaunching: main?.pairLaunching ?? false

  function tr(key, params) {
    return main?.tr(key, params) ?? key;
  }

  function batteryIcon(level, status) {
    if (status === "Charging")
      return "battery-charging";
    switch (level) {
    case "Full":
      return "battery-4";
    case "High":
      return "battery-4";
    case "Normal":
      return "battery-3";
    case "Low":
      return "battery-2";
    case "Critical":
      return "battery-1";
    default:
      return "battery-off";
    }
  }

  function batteryColor(level) {
    return (level === "Low" || level === "Critical") ? Color.mError : Color.mPrimary;
  }

  function batteryLabel(level, status) {
    if (status === "Charging")
      return root.tr("panel.batteryCharging");
    var lvl = level || "Unknown";
    var t = root.tr("panel.battery." + lvl);
    return (t.indexOf("!!") === 0) ? lvl : t;
  }

  Item {
    id: panelContainer
    anchors.fill: parent

    Rectangle {
      anchors.fill: parent
      anchors.margins: Style.marginL
      color: Color.mSurface
      radius: Style.radiusL
      border.color: Color.mOutline
      border.width: Style.borderS

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.marginL
        spacing: Style.marginM

        // --- Header ---
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.marginS

          NIcon {
            icon: "device-gamepad-2"
            color: root.donglePresent ? Color.mPrimary : Color.mOnSurfaceVariant
            pointSize: Style.fontSizeXL
          }
          NText {
            Layout.fillWidth: true
            text: root.tr("panel.title")
            pointSize: Style.fontSizeL
            font.weight: Font.Bold
            color: Color.mOnSurface
          }
        }

        // --- Dongle status line ---
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.marginXS

          NIcon {
            icon: root.donglePresent ? "circle-check" : "alert-circle"
            color: root.donglePresent ? Color.mPrimary : Color.mError
            pointSize: Style.fontSizeM
          }
          NText {
            Layout.fillWidth: true
            text: root.donglePresent ? root.tr("panel.donglePresent") : root.tr("panel.dongleMissing")
            pointSize: Style.fontSizeS
            color: Color.mOnSurfaceVariant
            wrapMode: Text.WordWrap
          }
        }

        NDivider { Layout.fillWidth: true }

        // --- Connected controllers ---
        NText {
          visible: root.donglePresent && root.controllerCount === 0 && !root.pairing
          Layout.fillWidth: true
          text: root.tr("panel.noControllers")
          pointSize: Style.fontSizeS
          color: Color.mOnSurfaceVariant
          horizontalAlignment: Text.AlignHCenter
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: Style.marginXS
          visible: root.controllers.length > 0

          Repeater {
            model: root.controllers
            delegate: NBox {
              id: ctrlRow
              required property var modelData
              required property int index
              readonly property bool wired: modelData.transport === "wired"

              Layout.fillWidth: true
              implicitHeight: rowLayout.implicitHeight + Style.marginM * 2

              RowLayout {
                id: rowLayout
                anchors.fill: parent
                anchors.margins: Style.marginM
                spacing: Style.marginS

                NIcon {
                  icon: "device-gamepad-2"
                  color: Color.mPrimary
                  pointSize: Style.fontSizeL
                }
                NText {
                  Layout.fillWidth: true
                  text: ctrlRow.modelData.name || root.tr("panel.controller", { "index": ctrlRow.index + 1 })
                  pointSize: Style.fontSizeM
                  color: Color.mOnSurface
                  elide: Text.ElideRight
                }
                NIcon {
                  icon: ctrlRow.wired ? "usb" : root.batteryIcon(ctrlRow.modelData.battery, ctrlRow.modelData.status)
                  color: ctrlRow.wired ? Color.mPrimary : root.batteryColor(ctrlRow.modelData.battery)
                  pointSize: Style.fontSizeL
                }
                NText {
                  text: ctrlRow.wired ? root.tr("panel.usb") : root.batteryLabel(ctrlRow.modelData.battery, ctrlRow.modelData.status)
                  pointSize: Style.fontSizeS
                  color: Color.mOnSurfaceVariant
                }
              }
            }
          }
        }

        Item { Layout.fillHeight: true }

        // --- Pairing area ---
        ColumnLayout {
          Layout.fillWidth: true
          spacing: Style.marginS
          visible: root.pairing

          NBusyIndicator {
            Layout.alignment: Qt.AlignHCenter
            running: root.pairing
          }
          NText {
            Layout.fillWidth: true
            text: root.tr("panel.pairing")
            pointSize: Style.fontSizeM
            color: Color.mOnSurface
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
          }
          NText {
            Layout.fillWidth: true
            text: root.tr("panel.pairingCountdown", { "seconds": root.pairingSecondsLeft })
            pointSize: Style.fontSizeL
            font.weight: Font.Bold
            color: Color.mPrimary
            horizontalAlignment: Text.AlignHCenter
          }
          NText {
            Layout.fillWidth: true
            text: root.tr("panel.cancelHint")
            pointSize: Style.fontSizeXS
            color: Color.mOnSurfaceVariant
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
          }
        }

        NButton {
          Layout.fillWidth: true
          visible: !root.pairing
          enabled: root.donglePresent && !root.pairLaunching
          text: root.tr("panel.pair")
          icon: "plus"
          onClicked: root.main?.startPairing()
        }

        NText {
          visible: !root.donglePresent && !root.pairing
          Layout.fillWidth: true
          text: root.tr("panel.pairDisabledHint")
          pointSize: Style.fontSizeXS
          color: Color.mOnSurfaceVariant
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.WordWrap
        }
      }
    }
  }
}
