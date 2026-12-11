# ZPS Infinite Flashlight - Server Admin Guide

Version: 1.4
Source: https://github.com/DNA-styx/ZPS-Helper-Plugins

## What it does

- **Always-on flashlight** - Living survivors have their flashlight switched
  on automatically. A player can still switch it off with their flashlight
  key; it then stays off until they switch it on again or respawn.
- **Infinite battery** - The flashlight battery is topped back up to full
  every second, so it never runs out.

Applies to all survivors, including bots. Zombies are not affected.

## Installation

1. Compile `zps_infinite_flashlight.sp` to `.smx`.
2. Place `.smx` in `addons/sourcemod/plugins/`.
3. Load via server restart or `sm plugins load zps_infinite_flashlight`.

## CVars

| CVar | Default | Description |
|---|---|---|
| `zps_infinite_flashlight_version` | 1.4 | Plugin version (read only) |

## Technical notes

- Battery netprop: `m_flFlashBattery` (Prop_Send, float), the same property
  used by ZPSUTIL `GetFlashBattery` / `SetFlashBattery`.
- The full-battery value is not hardcoded. The plugin records the highest
  value seen per player (battery is full at spawn) and restores to that.
- Flashlight on/off state is read from the Source SDK `EF_DIMLIGHT` bit in
  `m_fEffects`. This is not yet confirmed for ZPS.
- The flashlight is switched on with `enhancevision`, the same command used
  by `zps_navbot_actions`.

## Known limitations

- If the plugin loads while a player's battery is partly drained, that lower
  level is treated as full until the player respawns.
- If `EF_DIMLIGHT` does not reflect the ZPS flashlight state, the light will
  toggle on and off every 3 seconds.
