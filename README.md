# Xbox Controller Pairing UI (xone-noctalia) 
!!!LEGACY Noctalia shell does NOT work on top of Quickshell anymore. Noctalia 5.x is a complete rewrite on C++. Therefore this plugin will no longer be maintained. 

A [Noctalia](https://noctalia.dev) shell plugin to pair Xbox One / Series controllers to
Microsoft's proprietary Xbox Wireless Adapter (dongle). It also lets you see controllers connected by USB cable directly.

![Screenshot of the plugin with one Xbox Controller connected](https://i.imgur.com/CkIJeHe.png)


**WARNING**: This plugin is heavily generated with help of AI. Even thouogh I read and approved every single line of code, I feel like you have to know if something is not made entirely with my own hands.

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
1. Install [`xone`](https://github.com/medusalix/xone) since it will be used as the backend for noctalia widget.
2. Clone this repo somewhere
```sh
git clone https://github.com/DENEDI22/Xone-Noctalia-plugin.git
cd Xone-Noctalia-plugin
```
3. Link the plugin to your noctalia `.config` folder
```sh
# Run from inside the cloned repo (the plugin files live at its root):
ln -s "$PWD" ~/.config/noctalia/plugins/xone-noctalia
```
4. Then add it to `~/.config/noctalia/plugins.json` under `states`:

```json
"xone-noctalia": { "enabled": true }
```

Restart Noctalia (or enable plugin hot-reload via Settings → About → click the logo 8×),
then add the **Xbox Controller Pairing** widget to your bar.

## Usage

1. Plug in the Xbox Wireless Adapter — the widget appears.
2. Click it → **Pair new controller** → authenticate.
3. Hold the controller's pair button (and Guide) until it connects.

## License

MIT
