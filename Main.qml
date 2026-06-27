import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Services.UI

// Headless state holder for the xone-noctalia plugin.
// Exposed to BarWidget/Panel/Settings via pluginApi.mainInstance.
//
// Status (dongle presence, connected count, pairing flag) is read from
// world-readable sysfs, so polling needs no privileges. Only *enabling*
// pairing writes to sysfs and is therefore run through pkexec.
Item {
  id: root

  property var pluginApi: null

  // --- Settings (with manifest defaults as fallback) ---
  readonly property var _defaults: pluginApi?.manifest?.metadata?.defaultSettings ?? ({})
  readonly property int pollIntervalMs: Math.max(500, pluginApi?.pluginSettings?.pollIntervalMs ?? _defaults.pollIntervalMs ?? 2000)
  readonly property bool showWhenNoDongle: pluginApi?.pluginSettings?.showWhenNoDongle ?? _defaults.showWhenNoDongle ?? false
  readonly property bool notifyOnChange: pluginApi?.pluginSettings?.notifyOnChange ?? _defaults.notifyOnChange ?? true

  // --- Live state ---
  property bool donglePresent: false
  property int controllerCount: 0
  // Array of { id, name, battery, status } for each connected controller.
  property var controllers: []
  property bool pairing: false           // reflects the sysfs `pairing` flag
  property int pairingSecondsLeft: 0     // local countdown after we enable pairing
  property bool pairLaunching: false     // pkexec dialog is up / command in flight

  // Pairing mode auto-times-out in the driver after this many seconds.
  readonly property int pairingTimeoutSec: 60

  // Internal: previous count for connect/disconnect detection (-1 = not seen yet)
  property int _prevCount: -1

  function tr(key, params) {
    return pluginApi?.tr(key, params) ?? key;
  }

  // Single shell snapshot of all state, emitted with parseable markers.
  // Unmatched glob stays literal, so the [ -e ] guard yields no DONGLE line.
  readonly property string pollScript:
    "for d in /sys/bus/usb/drivers/xone-dongle/*/; do " +
    "  [ -e \"$d/pairing\" ] || continue; " +
    "  echo \"DONGLE:1\"; " +
    "  echo \"PAIRING:$(cat \"$d/pairing\" 2>/dev/null)\"; " +
    "done; " +
    // Each connected device is a GIP client (gip<n>.<m>); its power_supply
    // sibling exposes the real model name and the coarse battery level.
    "for g in /sys/bus/xone-gip/devices/gip*.*; do " +
    "  [ -d \"$g\" ] || continue; " +
    "  n=$(basename \"$g\"); ps=/sys/class/power_supply/$n; " +
    // The gip client's grandparent is the USB interface; its driver
    // (xone-dongle vs xone-wired) tells us the transport.
    "  iface=$(dirname \"$(dirname \"$(readlink -f \"$g\")\")\"); " +
    "  drv=$(basename \"$(readlink -f \"$iface/driver\" 2>/dev/null)\" 2>/dev/null); " +
    "  echo \"CTRL:$n|$(cat \"$ps/model_name\" 2>/dev/null)|$(cat \"$ps/capacity_level\" 2>/dev/null)|$(cat \"$ps/status\" 2>/dev/null)|$drv\"; " +
    "done"

  // Resume from autosuspend (PR #45) then enable pairing, as root via pkexec.
  readonly property string pairScript:
    "for d in /sys/bus/usb/drivers/xone-dongle/*/; do " +
    "  [ -e \"$d/pairing\" ] || continue; " +
    "  echo on > \"$d/power/control\" 2>/dev/null; " +
    "  echo 1 > \"$d/pairing\"; " +
    "done"

  function startPairing() {
    if (root.pairing || root.pairLaunching || !root.donglePresent)
      return;
    root.pairLaunching = true;
    pairProc.running = true;
  }

  function _parsePoll(text) {
    var present = false;
    var pairingFlag = false;
    var controllers = [];

    var lines = (text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim();
      if (line === "DONGLE:1") {
        present = true;
      } else if (line.indexOf("PAIRING:") === 0) {
        pairingFlag = line.substring(8).trim() === "1";
      } else if (line.indexOf("CTRL:") === 0) {
        // Format of controller info: id|model_name|capacity_level|status|driver
        var parts = line.substring(5).split("|");
        var drv = (parts[4] || "").trim();
        controllers.push({
                           "id": (parts[0] || "").trim(),
                           "name": (parts[1] || "").trim(),
                           "battery": (parts[2] || "").trim() || "Unknown",
                           "status": (parts[3] || "").trim(),
                           "transport": drv === "xone-wired" ? "wired" : (drv === "xone-dongle" ? "dongle" : "")
                         });
      }
    }

    var count = controllers.length;
    root.donglePresent = present;
    root.controllers = controllers;
    root.controllerCount = count;
    root.pairing = present && pairingFlag;

    // Reconcile local countdown with the real flag.
    if (!root.pairing) {
      countdownTimer.stop();
      root.pairingSecondsLeft = 0;
    } else if (!countdownTimer.running && root.pairingSecondsLeft === 0) {
      // Pairing was enabled outside our flow; show timer without exact start.
      root.pairingSecondsLeft = root.pairingTimeoutSec;
      countdownTimer.start();
    }

    // Connect/disconnect notifications.
    if (root._prevCount >= 0 && count !== root._prevCount && root.notifyOnChange) {
      if (count > root._prevCount) {
        ToastService.showNotice(root.tr("toast.connectedTitle"),
                                root.tr("toast.connectedBody", { "count": count }));
      } else {
        ToastService.showNotice(root.tr("toast.disconnectedTitle"),
                                root.tr("toast.disconnectedBody", { "count": count }));
      }
    }
    root._prevCount = count;
  }

  // --- Polling ---
  Process {
    id: pollProc
    running: false
    command: ["sh", "-c", root.pollScript]
    stdout: StdioCollector { id: pollOut }
    onExited: function (code) {
      root._parsePoll(pollOut.text);
    }
  }

  Timer {
    interval: root.pollIntervalMs
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (!pollProc.running)
        pollProc.running = true;
    }
  }

  // --- Pairing (elevated) ---
  Process {
    id: pairProc
    running: false
    command: ["pkexec", "sh", "-c", root.pairScript]
    onExited: function (code) {
      root.pairLaunching = false;
      if (code === 0) {
        root.pairing = true;
        root.pairingSecondsLeft = root.pairingTimeoutSec;
        countdownTimer.restart();
        ToastService.showNotice(root.tr("toast.pairingStarted"),
                                root.tr("toast.pairingBody"));
        // Refresh state promptly rather than waiting for the next tick.
        if (!pollProc.running)
          pollProc.running = true;
      } else {
        ToastService.showError(root.tr("toast.pairFailedTitle"),
                               root.tr("toast.pairFailedBody"));
      }
    }
  }

  Timer {
    id: countdownTimer
    interval: 1000
    repeat: true
    running: false
    onTriggered: {
      if (root.pairingSecondsLeft > 0)
        root.pairingSecondsLeft -= 1;
      if (root.pairingSecondsLeft <= 0)
        countdownTimer.stop();
    }
  }

  Component.onCompleted: {
    if (pluginApi)
      Logger.i("XonePair", "Plugin initialized");
  }
}
