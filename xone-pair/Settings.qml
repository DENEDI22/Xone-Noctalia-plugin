import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Widgets

ColumnLayout {
  id: root

  property var pluginApi: null

  readonly property var _defaults: pluginApi?.manifest?.metadata?.defaultSettings ?? ({})
  property int valuePollIntervalMs: pluginApi?.pluginSettings?.pollIntervalMs ?? _defaults.pollIntervalMs ?? 2000
  property bool valueShowWhenNoDongle: pluginApi?.pluginSettings?.showWhenNoDongle ?? _defaults.showWhenNoDongle ?? false
  property bool valueNotifyOnChange: pluginApi?.pluginSettings?.notifyOnChange ?? _defaults.notifyOnChange ?? true

  function tr(key, params) {
    return pluginApi?.tr(key, params) ?? key;
  }

  spacing: Style.marginM

  ColumnLayout {
    Layout.fillWidth: true
    spacing: Style.marginS

    NLabel {
      label: root.tr("settings.pollInterval.label")
      description: root.tr("settings.pollInterval.description")
    }

    NSlider {
      id: intervalSlider
      Layout.fillWidth: true
      from: 1000
      to: 10000
      stepSize: 500
      value: root.valuePollIntervalMs
      onValueChanged: {
        root.valuePollIntervalMs = value;
        root.saveSettings();
      }
    }

    NText {
      text: root.tr("settings.pollIntervalCurrent", { "value": Math.round(intervalSlider.value) })
      color: Color.mOnSurfaceVariant
      pointSize: Style.fontSizeS
    }
  }

  NToggle {
    Layout.fillWidth: true
    label: root.tr("settings.showWhenNoDongle.label")
    description: root.tr("settings.showWhenNoDongle.description")
    checked: root.valueShowWhenNoDongle
    onToggled: function (checked) {
      root.valueShowWhenNoDongle = checked;
      root.saveSettings();
    }
  }

  NToggle {
    Layout.fillWidth: true
    label: root.tr("settings.notifyOnChange.label")
    description: root.tr("settings.notifyOnChange.description")
    checked: root.valueNotifyOnChange
    onToggled: function (checked) {
      root.valueNotifyOnChange = checked;
      root.saveSettings();
    }
  }

  NText {
    Layout.fillWidth: true
    text: root.tr("settings.polkitNote")
    color: Color.mOnSurfaceVariant
    pointSize: Style.fontSizeXS
    wrapMode: Text.WordWrap
  }

  function saveSettings() {
    if (!pluginApi)
      return;
    pluginApi.pluginSettings.pollIntervalMs = root.valuePollIntervalMs;
    pluginApi.pluginSettings.showWhenNoDongle = root.valueShowWhenNoDongle;
    pluginApi.pluginSettings.notifyOnChange = root.valueNotifyOnChange;
    pluginApi.saveSettings();
  }
}
