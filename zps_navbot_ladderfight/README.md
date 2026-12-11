# ZPS NavBot Ladder Fight

NavBots that get stuck on a ladder attack an enemy (other team) above or below them on the same ladder, then go back to climbing once the enemy is gone. Both teams.

## Requirements

- SourceMod
- NavBot

## Install

1. Copy `zps_navbot_ladderfight.smx` to `addons/sourcemod/plugins/`

## ConVars

Config file: `cfg/sourcemod/zps_navbot_ladderfight.cfg` (created on first load).

| ConVar | Default | Description |
|---|---|---|
| `sm_zps_ladderfight_enabled` | `1` | Turn the plugin on/off. |
| `sm_zps_ladderfight_range` | `150.0` | Max height difference (units) to the enemy. |
| `sm_zps_ladderfight_width` | `64.0` | Max horizontal distance (units) to the enemy. |
| `sm_zps_ladderfight_maxtime` | `5.0` | Max seconds a single fight lasts. |

## Log

Fight start and end lines go to `addons/sourcemod/logs/zps_navbot_ladderfight.log`.
