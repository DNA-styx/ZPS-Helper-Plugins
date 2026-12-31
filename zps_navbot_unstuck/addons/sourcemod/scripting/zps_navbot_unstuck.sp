#include <sourcemod>
#include <sdktools>
#include <navbot>

#pragma newdecls required
#pragma semicolon 1

#define PLUGIN_VERSION "0.3.2"

#define STAGE_NONE 0
#define STAGE_SIDESTEP 1
#define STAGE_CROUCH 2
#define STAGE_CROUCHJUMP 3

public Plugin myinfo =
{
	name = "ZPS NavBot Unstuck",
	author = "Claude.ai guided by DNA.styx",
	description = "Makes stuck survivor and zombie NavBots sidestep, crouch and jump to get past props.",
	version = PLUGIN_VERSION,
	url = "https://github.com/DNA-styx/ZPS-Helper-Plugins"
};

enum ZPSTeam
{
	ZPS_TEAM_UNASSIGNED = 0,
	ZPS_TEAM_SPECTATOR,
	ZPS_TEAM_SURVIVORS,
	ZPS_TEAM_ZOMBIES,

	MAX_ZPS_TEAMS
};

ConVar cvar_enabled = null;
ConVar cvar_sidestep_count = null;
ConVar cvar_crouch_count = null;
ConVar cvar_crouchjump_count = null;
ConVar cvar_sidestep_duration = null;
ConVar cvar_crouch_duration = null;
ConVar cvar_log_range = null;
ConVar cvar_debug = null;
char g_logfile[PLATFORM_MAX_PATH];

// Per bot state, reset when a new stuck sequence starts (count 1).
int g_stage[MAXPLAYERS + 1];
int g_side[MAXPLAYERS + 1];
int g_lastCount[MAXPLAYERS + 1];
int g_team[MAXPLAYERS + 1];
float g_lastEvent[MAXPLAYERS + 1];
float g_startPos[MAXPLAYERS + 1][3];
char g_map[64];

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	char gamefolder[16];
	GetGameFolderName(gamefolder, sizeof(gamefolder));

	if (strcmp(gamefolder, "zps") == 0)
	{
		return APLRes_Success;
	}

	strcopy(error, err_max, "This plugin is for Zombie Panic! Source only!");
	return APLRes_SilentFailure;
}

public void OnPluginStart()
{
	CreateConVar("sm_navbot_zps_unstuck_version", PLUGIN_VERSION, "Plugin version.", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	cvar_enabled = CreateConVar("sm_navbot_zps_unstuck_enabled", "1", "Enables/Disables the plugin.", _, true, 0.0, true, 1.0);
	cvar_sidestep_count = CreateConVar("sm_navbot_zps_unstuck_sidestep_count", "3", "Consecutive stuck events before the bot jumps and sidesteps. 0 disables this stage.", _, true, 0.0, true, 60.0);
	cvar_crouch_count = CreateConVar("sm_navbot_zps_unstuck_crouch_count", "6", "Consecutive stuck events before the bot crouches. 0 disables this stage.", _, true, 0.0, true, 60.0);
	cvar_crouchjump_count = CreateConVar("sm_navbot_zps_unstuck_crouchjump_count", "8", "Consecutive stuck events before the bot crouch jumps. 0 disables this stage.", _, true, 0.0, true, 60.0);
	cvar_sidestep_duration = CreateConVar("sm_navbot_zps_unstuck_sidestep_duration", "0.5", "How long in seconds each stuck event keeps the sidestep button held.", _, true, 0.1, true, 3.0);
	cvar_crouch_duration = CreateConVar("sm_navbot_zps_unstuck_crouch_duration", "1.5", "How long in seconds each stuck event keeps the crouch button held. Stuck events happen once per second.", _, true, 0.25, true, 5.0);
	cvar_log_range = CreateConVar("sm_navbot_zps_unstuck_log_range", "150.0", "Stage entry log lines include the nearest prop_barricade within this many units. 0 disables the barricade lookup.", _, true, 0.0, true, 1000.0);
	cvar_debug = CreateConVar("sm_navbot_zps_unstuck_debug", "0", "Logs the action taken for every stuck event. The first event of each stage is always logged.", _, true, 0.0, true, 1.0);

	BuildPath(Path_SM, g_logfile, sizeof(g_logfile), "logs/zps_navbot_unstuck.log");

	AutoExecConfig(true, "zps_navbot_unstuck");

	GetCurrentMap(g_map, sizeof(g_map));
	CreateTimer(1.0, Timer_CheckSequences, _, TIMER_REPEAT);
}

public void OnMapStart()
{
	GetCurrentMap(g_map, sizeof(g_map));

	for (int i = 0; i <= MAXPLAYERS; i++)
	{
		ResetState(i);
	}
}

public void OnClientDisconnect(int client)
{
	if (g_stage[client] != STAGE_NONE)
	{
		EndSequence(client, "left");
	}
}

/*
* Stuck events fire once per second and the count is consecutive events.
* NavBot's own unstuck routine runs before this forward, so any crouch jump it
* started is already pressed by the time this function adjusts the buttons.
* The highest enabled stage whose count has been reached is used.
*/
public void OnNavBotStuck(NavBot bot, int count)
{
	if (!cvar_enabled.BoolValue)
	{
		return;
	}

	if (!bot.IsAlive)
	{
		return;
	}

	int team = bot.TeamNum;

	if (team != view_as<int>(ZPS_TEAM_SURVIVORS) && team != view_as<int>(ZPS_TEAM_ZOMBIES))
	{
		return;
	}

	int client = bot.Index;

	if (count <= 1)
	{
		// New stuck sequence. Pick the sidestep direction once and keep it.
		if (g_stage[client] != STAGE_NONE)
		{
			EndSequence(client, "restarted");
		}

		g_stage[client] = STAGE_NONE;
		g_side[client] = GetRandomInt(0, 1);
	}

	int sidestepAt = cvar_sidestep_count.IntValue;
	int crouchAt = cvar_crouch_count.IntValue;
	int crouchJumpAt = cvar_crouchjump_count.IntValue;
	int stage = STAGE_NONE;

	if (crouchJumpAt > 0 && count >= crouchJumpAt)
	{
		stage = STAGE_CROUCHJUMP;
	}
	else if (crouchAt > 0 && count >= crouchAt)
	{
		stage = STAGE_CROUCH;
	}
	else if (sidestepAt > 0 && count >= sidestepAt)
	{
		stage = STAGE_SIDESTEP;
	}

	if (stage == STAGE_NONE)
	{
		return;
	}

	char teamname[16];
	char stagename[24];
	strcopy(teamname, sizeof(teamname), team == view_as<int>(ZPS_TEAM_SURVIVORS) ? "Survivor" : "Zombie");
	GetStageName(stage, stagename, sizeof(stagename));

	g_lastEvent[client] = GetGameTime();
	g_lastCount[client] = count;

	if (stage != g_stage[client])
	{
		if (g_stage[client] == STAGE_NONE)
		{
			g_team[client] = team;
			GetClientAbsOrigin(client, g_startPos[client]);
		}

		g_stage[client] = stage;
		char location[192];
		DescribeLocation(client, location, sizeof(location));
		LogToFile(g_logfile, "%s \"%L\" entered stage %i (%s) at stuck event %i %s map=%s", teamname, client, stage, stagename, count, location, g_map);
	}

	Address controller = bot.GetPlayerControllerInterface();

	if (controller == Address_Null)
	{
		return;
	}

	bool crouch = (stage == STAGE_CROUCH || stage == STAGE_CROUCHJUMP);
	bool jump = (stage == STAGE_SIDESTEP || stage == STAGE_CROUCHJUMP);
	bool sidestep = (stage == STAGE_SIDESTEP);

	if (crouch)
	{
		NavBotPlayerControllerInterface.PressButtonByID(controller, NAVBOT_BUTTON_CROUCH, cvar_crouch_duration.FloatValue);
	}

	if (jump)
	{
		// Negative duration taps the button.
		NavBotPlayerControllerInterface.PressButtonByID(controller, NAVBOT_BUTTON_JUMP, -1.0);
	}

	if (sidestep)
	{
		NavBotButtonID sideButton = (g_side[client] == 0) ? NAVBOT_BUTTON_MOVELEFT : NAVBOT_BUTTON_MOVERIGHT;
		NavBotPlayerControllerInterface.PressButtonByID(controller, sideButton, cvar_sidestep_duration.FloatValue);
	}

	if (cvar_debug.BoolValue)
	{
		char sidename[8];
		strcopy(sidename, sizeof(sidename), "no");

		if (sidestep)
		{
			strcopy(sidename, sizeof(sidename), g_side[client] == 0 ? "left" : "right");
		}

		LogToFile(g_logfile, "%s \"%L\" stuck event %i: stage=%i crouch=%s jump=%s sidestep=%s", teamname, client, count, stage, crouch ? "yes" : "no", jump ? "yes" : "no", sidename);
	}
}

void GetStageName(int stage, char[] buffer, int maxlen)
{
	switch (stage)
	{
		case STAGE_SIDESTEP: strcopy(buffer, maxlen, "jump and sidestep");
		case STAGE_CROUCH: strcopy(buffer, maxlen, "crouch");
		case STAGE_CROUCHJUMP: strcopy(buffer, maxlen, "crouch jump");
		default: strcopy(buffer, maxlen, "none");
	}
}

/*
* Builds the position, nav area and nearest barricade text for the stage entry log line.
* m_bAllowPickup is true for player placed barricades and false for map placed ones.
*/
void DescribeLocation(int client, char[] buffer, int maxlen)
{
	float pos[3];
	GetClientAbsOrigin(client, pos);

	int areaid = -1;
	Address area = NavBotNavMesh.GetNearestNavArea(pos, 256.0, false, true);

	if (area != Address_Null)
	{
		areaid = NavBotNavArea.GetID(area);
	}

	char barricade[96];
	strcopy(barricade, sizeof(barricade), "barricade=none");
	float range = cvar_log_range.FloatValue;

	if (range > 0.0)
	{
		int best = -1;
		float bestdist = range;
		int ent = -1;

		while ((ent = FindEntityByClassname(ent, "prop_barricade")) != -1)
		{
			float entpos[3];
			GetEntPropVector(ent, Prop_Send, "m_vecOrigin", entpos);
			float dist = GetVectorDistance(pos, entpos);

			if (dist <= bestdist)
			{
				bestdist = dist;
				best = ent;
			}
		}

		if (best != -1)
		{
			int pickup = -1;
			int health = -1;

			if (HasEntProp(best, Prop_Data, "m_bAllowPickup"))
			{
				pickup = GetEntProp(best, Prop_Data, "m_bAllowPickup");
			}

			if (HasEntProp(best, Prop_Data, "m_iHealth"))
			{
				health = GetEntProp(best, Prop_Data, "m_iHealth");
			}

			Format(barricade, sizeof(barricade), "barricade=%i playerplaced=%i hp=%i dist=%.0f", best, pickup, health, bestdist);
		}
	}

	Format(buffer, maxlen, "setpos %.0f %.0f %.0f area=%i %s", pos[0], pos[1], pos[2], areaid, barricade);
}

void ResetState(int client)
{
	g_stage[client] = STAGE_NONE;
	g_side[client] = 0;
	g_lastCount[client] = 0;
	g_team[client] = 0;
	g_lastEvent[client] = 0.0;
	g_startPos[client][0] = 0.0;
	g_startPos[client][1] = 0.0;
	g_startPos[client][2] = 0.0;
}

/*
* A sequence is only tracked once it has reached stage 1, so short stucks are not logged.
* It ends when NavBot no longer reports the bot as stuck, or the bot dies or leaves.
* moved is the distance from where the sequence started, so a bot that was freed shows a
* large value and a count reset in place shows a small one.
*/
public Action Timer_CheckSequences(Handle timer)
{
	float now = GetGameTime();

	for (int client = 1; client <= MaxClients; client++)
	{
		if (g_stage[client] == STAGE_NONE)
		{
			continue;
		}

		if (!IsClientInGame(client))
		{
			EndSequence(client, "left");
			continue;
		}

		if (!IsPlayerAlive(client))
		{
			EndSequence(client, "died");
			continue;
		}

		if ((now - g_lastEvent[client]) < 1.5)
		{
			continue;
		}

		NavBot bot = view_as<NavBot>(client);
		Address movement = bot.GetMovementInterface();

		if (movement == Address_Null)
		{
			continue;
		}

		if (!NavBotMovementInterface.IsStuck(movement))
		{
			EndSequence(client, "freed");
		}
	}

	return Plugin_Continue;
}

void EndSequence(int client, const char[] outcome)
{
	char teamname[16];
	char stagename[24];
	strcopy(teamname, sizeof(teamname), g_team[client] == view_as<int>(ZPS_TEAM_SURVIVORS) ? "Survivor" : "Zombie");
	GetStageName(g_stage[client], stagename, sizeof(stagename));

	float moved = -1.0;

	if (IsClientInGame(client))
	{
		float pos[3];
		GetClientAbsOrigin(client, pos);
		moved = GetVectorDistance(pos, g_startPos[client]);
		LogToFile(g_logfile, "%s \"%L\" stuck sequence ended: outcome=%s last_event=%i max_stage=%i (%s) moved=%.0f map=%s", teamname, client, outcome, g_lastCount[client], g_stage[client], stagename, moved, g_map);
	}
	else
	{
		LogToFile(g_logfile, "%s client %i stuck sequence ended: outcome=%s last_event=%i max_stage=%i (%s) moved=n/a map=%s", teamname, client, outcome, g_lastCount[client], g_stage[client], stagename, g_map);
	}

	g_stage[client] = STAGE_NONE;
}
