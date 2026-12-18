# ZPS Player Nametag

Shows each living player's name above their head.

## What it does

- Attaches an `info_beacon` to every living player, parented to the player
- The beacon label shows the player's name to both teams
- Removes the tag on death or disconnect; a new one is added after respawn
- Updates the label if a player changes name

## ConVars

| ConVar | Default | Description |
|---|---|---|
| `zps_player_nametag_enabled` | `1` | Enable player nametags (0/1) |

## Notes

- The beacon icon (Waypoint) is shown with the name; no keyvalue to hide it is documented.
- Tags are visible through walls at any distance.

## Installation

Place `zps_player_nametag.smx` in `addons/sourcemod/plugins/`.
