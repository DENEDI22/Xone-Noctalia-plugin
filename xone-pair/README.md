# Xbox Controller Pairing (xone-pair)

A [Noctalia](https://noctalia.dev) shell plugin to pair Xbox One / Series controllers to
Microsoft's proprietary **Xbox Wireless Adapter** (dongle) — something no Linux desktop
currently offers a GUI for — plus a bar indicator showing connected controllers.

It drives the [`xone`](https://github.com/medusalix/xone) kernel driver's sysfs interface.

## Features

- Bar widget with a gamepad icon and a live connected-controller count badge.
- Click to open a panel listing connected controllers and a **Pair new controller** button.
- One-click pairing with a 60-second countdown (the driver's auto-timeout).
- Toast notifications when a controller connects or disconnects.

## Requirements

- The **`xone`** driver installed (`xone_dongle` + `xone_gip` modules loaded) and the
  Xbox Wireless Adapter plugged in.
- A running **polkit authentication agent** (e.g. `hyprpolkitagent`, `lxqt-policykit`,
  `polkit-gnome`). Enabling pairing writes to root-owned sysfs via `pkexec`, which asks
  for your password. Reading status needs no privileges.
- Noctalia 3.6.0 or later.

## How it works

| Action | Mechanism |
|--------|-----------|
| Detect adapter / count / pairing flag | read `/sys/bus/usb/drivers/xone-dongle/*/{pairing,active_clients}` (world-readable) |
| Start pairing | `pkexec` → resume from autosuspend (`power/control`) then `echo 1 > .../pairing` |

Pairing mode auto-disables after 60 seconds (handled by the driver).

## Install

```sh
# From this repo:
ln -s "$PWD/xone-pair" ~/.config/noctalia/plugins/xone-pair
```

Then add it to `~/.config/noctalia/plugins.json` under `states`:

```json
"xone-pair": { "enabled": true }
```

Restart Noctalia (or enable plugin hot-reload via Settings → About → click the logo 8×),
then add the **Xbox Controller Pairing** widget to your bar.

## Usage

1. Plug in the Xbox Wireless Adapter — the widget appears.
2. Click it → **Pair new controller** → authenticate.
3. Hold the controller's pair button (and Guide) until it connects.

## License

MIT
