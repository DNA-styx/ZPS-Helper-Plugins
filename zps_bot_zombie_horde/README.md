# ZPS Bot Zombie Horde

Ramps the NavBot zombie bot count in waves on listed maps. Zombies are frozen briefly at round start, and survivor bots hold position at the start of each round.

On survival maps (names starting with `zps_`) the plugin also sets zombie lives to 999 and sets the round time at round start. When the time runs out, the survivors win.

On horde maps it also sets `zps_bot_volunteer_zombie_maxplayers` to `0`, so zombies volunteer whatever the player count. On other maps the volunteer plugin's own cfg restores its value.

## Requirements

- SourceMod
- NavBot
- NavBot Bot Quota plugin (`navbot_bot_quota.smx`)

## Install

1. Copy `zps_bot_zombie_horde.smx` to `addons/sourcemod/plugins/`
2. Copy `zps_bot_zombie_horde.phrases.txt` to `addons/sourcemod/translations/`
3. Copy `zps_bot_zombie_horde_maps.cfg` to `addons/sourcemod/configs/zps_bot_zombie_horde/`

## Map list

Only maps listed in `zps_bot_zombie_horde_maps.cfg` use horde mode. On those maps the plugin sets `sm_navbot_quota_mode normal` and changes `sm_navbot_quota` each round. On every map change the quota plugin's own config (`cfg/sourcemod/navbot_bot_quota.cfg`) restores its settings.

At round start, players see the map's horde setting in chat and centre screen for 5 seconds: "Max X zombie bots per survivor" when `zombies_per_player` is set, otherwise "One new zombie bot is added per survivor every X seconds".

```
"Maps"
{
	"zpo_biotec"	"1"		// use cvar defaults
	"zpo_tanker"
	{
		"freeze"			"0"	// seconds, 0 = no zombie freeze
		"zombies_per_player"	"3"	// 0 = fill to free slots
	}
	"zps_cinema"
	{
		"round_time"		"900"	// seconds, zps_ maps only, 0 = map default
	}
}
```

## ConVars

Set in `cfg/sourcemod/zps_bot_zombie_horde.cfg` (auto-generated on first load).

| ConVar | Default | Description |
|---|---|---|
| `zps_bot_zombie_horde_enabled` | `1` | Turn the plugin on/off. |
| `zps_bot_zombie_horde_wave_interval` | `60.0` | Seconds between zombie waves. |
| `zps_bot_zombie_horde_zombies_per_player` | `0` | Max zombies per real survivor; real zombie players count towards it, so bots can drop to 0. With no real survivors, 2 bots. `0` = fill free slots. |
| `zps_bot_zombie_horde_freeze_duration` | `30.0` | Seconds zombies stand still after round start. `0` = off. |
| `zps_bot_zombie_horde_unfreeze_warning_seconds` | `10.0` | Seconds before unfreeze to show a warning. |
| `zps_bot_zombie_horde_bot_hold_duration` | `60.0` | Seconds survivor bots stand still at map and round start. `0` = off. |
| `zps_bot_zombie_horde_round_time` | `600` | Round time in seconds on `zps_` maps, set at round start. `0` = map default. |
| `zps_bot_zombie_horde_skill_level` | `3` | `sm_navbot_skill_level` on horde maps. |
| `zps_bot_zombie_horde_default_skill_level` | `1` | `sm_navbot_skill_level` on other maps. |
| `zps_bot_zombie_horde_debug` | `0` | Log wave target changes. On `zps_` maps also logs zombie lives and round time. |

Upgrading from 0.17.x: remove `zps_bot_zombie_horde_default_quota_fixed` and `zps_bot_zombie_horde_default_quota_target` from `cfg/sourcemod/zps_bot_zombie_horde.cfg`.
