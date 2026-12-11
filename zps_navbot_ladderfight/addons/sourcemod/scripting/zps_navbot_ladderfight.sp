/**
 * zps_navbot_ladderfight.sp
 *
 * Makes NavBots that are stuck on a ladder fight an enemy above or below
 * them on the same ladder, then hands control back to NavBot once the
 * enemy is gone. Both teams.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <navbot>

#define PLUGIN_VERSION "0.1.0"

#define TEAM_SURVIVORS 2
#define TEAM_ZOMBIES 3

public Plugin myinfo =
{
	name = "ZPS NavBot Ladder Fight",
	author = "Claude.ai guided by DNA.styx",
	description = "NavBots stuck on a ladder attack enemies on the same ladder",
	version = PLUGIN_VERSION,
	url = "https://github.com/DNA-styx/navbot-plugins"
};

ConVar g_cvEnabled;
ConVar g_cvRange;
ConVar g_cvWidth;
ConVar g_cvMaxTime;

char g_LogPath[PLATFORM_MAX_PATH];

int g_TargetUserId[MAXPLAYERS + 1];
float g_FightStart[MAXPLAYERS + 1];

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (late && !LibraryExists("navbot"))
	{
		strcopy(error, err_max, "NavBot extension not running!");
		return APLRes_SilentFailure;
	}

	return APLRes_Success;
}

public void OnPluginStart()
{
	CreateConVar("sm_zps_ladderfight_version", PLUGIN_VERSION, "Plugin version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvEnabled = CreateConVar("sm_zps_ladderfight_enabled", "1", "Enable ladder fighting for stuck NavBots.", _, true, 0.0, true, 1.0);
	g_cvRange = CreateConVar("sm_zps_ladderfight_range", "150.0", "Max height difference to an enemy on the ladder.", _, true, 32.0, true, 512.0);
	g_cvWidth = CreateConVar("sm_zps_ladderfight_width", "64.0", "Max horizontal distance to an enemy on the ladder.", _, true, 16.0, true, 256.0);
	g_cvMaxTime = CreateConVar("sm_zps_ladderfight_maxtime", "5.0", "Max seconds a single ladder fight lasts.", _, true, 1.0, true, 30.0);
	AutoExecConfig(true, "zps_navbot_ladderfight");

	BuildPath(Path_SM, g_LogPath, sizeof(g_LogPath), "logs/zps_navbot_ladderfight.log");

	CreateTimer(0.1, Timer_Fight, _, TIMER_REPEAT);
}

public void OnMapStart()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		ClearFight(client);
	}
}

public void OnClientDisconnect(int client)
{
	ClearFight(client);
}

public void OnNavBotStuck(NavBot bot, int count)
{
	if (!g_cvEnabled.BoolValue)
	{
		return;
	}

	int client = bot.Index;

	if (g_TargetUserId[client] != 0 || !IsPlayerAlive(client) || GetEntityMoveType(client) != MOVETYPE_LADDER)
	{
		return;
	}

	int enemy = FindLadderEnemy(client);

	if (enemy == -1)
	{
		return;
	}

	g_TargetUserId[client] = GetClientUserId(enemy);
	g_FightStart[client] = GetGameTime();

	float pos[3];
	GetClientAbsOrigin(client, pos);
	LogToFileEx(g_LogPath, "Start: %L vs %L at setpos %.1f %.1f %.1f (stuck count %d)", client, enemy, pos[0], pos[1], pos[2], count);
}

public Action Timer_Fight(Handle timer)
{
	for (int client = 1; client <= MaxClients; client++)
	{
		if (g_TargetUserId[client] == 0)
		{
			continue;
		}

		if (!IsClientInGame(client) || !IsPlayerAlive(client))
		{
			ClearFight(client);
			continue;
		}

		NavBot bot = NavBotManager.GetNavBotByIndex(client);

		if (bot.IsNull)
		{
			ClearFight(client);
			continue;
		}

		int enemy = GetClientOfUserId(g_TargetUserId[client]);

		if (enemy == 0)
		{
			EndFight(client, "enemy left");
			continue;
		}

		if (!IsPlayerAlive(enemy))
		{
			EndFight(client, "enemy dead");
			continue;
		}

		if (GetEntityMoveType(client) != MOVETYPE_LADDER)
		{
			EndFight(client, "off ladder");
			continue;
		}

		if (!IsLadderEnemyValid(client, enemy))
		{
			EndFight(client, "enemy out of range or sight");
			continue;
		}

		if (GetGameTime() - g_FightStart[client] > g_cvMaxTime.FloatValue)
		{
			EndFight(client, "time limit");
			continue;
		}

		NavBotPlayerControllerInterface.AimAtEntity(bot.GetPlayerControllerInterface(), enemy, LOOK_CRITICAL, 0.2, "Ladder fight");
		NavBotCombatInterface.FireWeaponAt(bot.GetCombatInterface(), enemy, false);
		NavBotMovementInterface.ClearStuckStatus(bot.GetMovementInterface(), "Ladder fight");
	}

	return Plugin_Continue;
}

static int FindLadderEnemy(int client)
{
	int best = -1;
	float bestDist = 0.0;
	float pos[3], other[3];
	GetClientAbsOrigin(client, pos);

	for (int enemy = 1; enemy <= MaxClients; enemy++)
	{
		if (enemy == client || !IsClientInGame(enemy) || !IsPlayerAlive(enemy))
		{
			continue;
		}

		if (!IsLadderEnemyValid(client, enemy))
		{
			continue;
		}

		GetClientAbsOrigin(enemy, other);
		float dist = GetVectorDistance(pos, other);

		if (best == -1 || dist < bestDist)
		{
			best = enemy;
			bestDist = dist;
		}
	}

	return best;
}

static bool IsLadderEnemyValid(int client, int enemy)
{
	int myTeam = GetClientTeam(client);
	int theirTeam = GetClientTeam(enemy);

	if (myTeam != TEAM_SURVIVORS && myTeam != TEAM_ZOMBIES)
	{
		return false;
	}

	if (theirTeam != TEAM_SURVIVORS && theirTeam != TEAM_ZOMBIES)
	{
		return false;
	}

	if (myTeam == theirTeam)
	{
		return false;
	}

	float pos[3], other[3];
	GetClientAbsOrigin(client, pos);
	GetClientAbsOrigin(enemy, other);

	if (FloatAbs(other[2] - pos[2]) > g_cvRange.FloatValue)
	{
		return false;
	}

	float dx = other[0] - pos[0];
	float dy = other[1] - pos[1];
	float width = g_cvWidth.FloatValue;

	if ((dx * dx) + (dy * dy) > width * width)
	{
		return false;
	}

	float eye[3], target[3];
	GetClientEyePosition(client, eye);
	GetClientEyePosition(enemy, target);

	TR_TraceRayFilter(eye, target, MASK_SHOT, RayType_EndPoint, TraceFilter_IgnorePlayers, client);

	return !TR_DidHit();
}

public bool TraceFilter_IgnorePlayers(int entity, int contentsMask, any data)
{
	return entity > MaxClients;
}

static void EndFight(int client, const char[] reason)
{
	LogToFileEx(g_LogPath, "End: %L (%s) after %.1fs", client, reason, GetGameTime() - g_FightStart[client]);
	ClearFight(client);
}

static void ClearFight(int client)
{
	g_TargetUserId[client] = 0;
	g_FightStart[client] = 0.0;
}
