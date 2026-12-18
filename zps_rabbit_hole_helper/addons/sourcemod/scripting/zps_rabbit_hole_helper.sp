/**
 * zps_rabbit_hole_helper.sp
 *
 * Gameplay helpers for the zpo_rabbit_hole_ab map.
 *
 * Version: 0.4.5
 * Author: Claude.ai guided by DNA.styx
 *
 * Status:
 *
 * Issues:
 */

#include <sourcemod>
#include <sdktools>

#pragma newdecls required
#pragma semicolon 1

#define PLUGIN_VERSION "0.4.5"

#define TEAM_SURVIVOR              2

// Route 2a rail tank: moved back and forth when only one real survivor is
// alive, from the start button press until the end button press.
#define TANK_HAMMERID              113999
#define TANK_START_BUTTON_HAMMERID 140606
#define TANK_END_BUTTON_HAMMERID   110528
#define TANK_CHECK_INTERVAL        0.1
#define TANK_TRACK_MIN_X           3310.0
#define TANK_TRACK_MAX_X           4114.0
#define TANK_SPEED                 70.0
#define TANK_END_PAUSE_TIME        1.0

public Plugin myinfo =
{
	name = "ZPS Rabbit Hole Helper",
	author = "Claude.ai guided by DNA.styx",
	description = "Gameplay helpers for zpo_rabbit_hole_ab.",
	version = PLUGIN_VERSION,
	url = ""
};

bool g_LateLoad;
bool g_MapEnabled;
bool g_Active;
bool g_Drive;
int g_TankRef = INVALID_ENT_REFERENCE;
float g_Direction = 1.0;
float g_TankY;
float g_TankZ;
float g_TankX;
float g_PauseUntil;

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	g_LateLoad = late;
	return APLRes_Success;
}

public void OnPluginStart()
{
	if (g_LateLoad)
	{
		OnMapStart();
	}
}

// Only runs on zpo_rabbit_hole_ab.
public void OnMapStart()
{
	char map[PLATFORM_MAX_PATH];
	GetCurrentMap(map, sizeof(map));

	g_MapEnabled = (StrContains(map, "zpo_rabbit_hole_ab", false) != -1);
	g_TankRef = INVALID_ENT_REFERENCE;
	g_Active = false;
	g_Drive = false;

	if (!g_MapEnabled)
	{
		return;
	}

	CreateTimer(TANK_CHECK_INTERVAL, Timer_Check, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

public void OnMapEnd()
{
	g_MapEnabled = false;
	g_Drive = false;
}

static int FindEntityOfHammerID(const char[] classname, int hammerid)
{
	int entity = -1;

	while ((entity = FindEntityByClassname(entity, classname)) != -1)
	{
		if (GetEntProp(entity, Prop_Data, "m_iHammerID") == hammerid)
		{
			return entity;
		}
	}

	return INVALID_ENT_REFERENCE;
}

// Alive survivors that are not bots.
static int CountAliveHumanSurvivors()
{
	int count = 0;

	for (int client = 1; client <= MaxClients; client++)
	{
		if (IsClientInGame(client) && !IsFakeClient(client) && IsPlayerAlive(client) && GetClientTeam(client) == TEAM_SURVIVOR)
		{
			count++;
		}
	}

	return count;
}

static void HookButton(int hammerid, EntityOutput callback, const char[] desc)
{
	int button = FindEntityOfHammerID("func_button", hammerid);

	if (button == INVALID_ENT_REFERENCE)
	{
		LogError("zps_rabbit_hole_helper: Failed to find %s! Hammer ID: %i", desc, hammerid);
		return;
	}

	HookSingleEntityOutput(button, "OnPressed", callback, true);
}

// Finds the tank and hooks the buttons each round, and decides whether the
// tank should be driven.
public Action Timer_Check(Handle timer)
{
	int tank = EntRefToEntIndex(g_TankRef);

	if (tank == INVALID_ENT_REFERENCE)
	{
		g_Drive = false;
		tank = FindEntityOfHammerID("func_physbox", TANK_HAMMERID);

		if (tank == INVALID_ENT_REFERENCE)
		{
			return Plugin_Continue;
		}

		float origin[3];
		GetEntPropVector(tank, Prop_Data, "m_vecAbsOrigin", origin);

		g_TankRef = EntIndexToEntRef(tank);
		g_TankY = origin[1];
		g_TankZ = origin[2];
		g_Active = false;

		HookButton(TANK_START_BUTTON_HAMMERID, OnStartButtonPressed, "route 2a start button");
		HookButton(TANK_END_BUTTON_HAMMERID, OnEndButtonPressed, "route 2a end button");
	}

	bool drive = g_Active && CountAliveHumanSurvivors() == 1;

	if (drive && !g_Drive)
	{
		float origin[3];
		GetEntPropVector(tank, Prop_Data, "m_vecAbsOrigin", origin);
		g_TankX = origin[0];
		g_PauseUntil = 0.0;
		AcceptEntityInput(tank, "DisableMotion");
	}
	else if (!drive && g_Drive)
	{
		AcceptEntityInput(tank, "EnableMotion");
	}

	g_Drive = drive;

	return Plugin_Continue;
}

// Steps the tank along the track each frame, pausing at each end.
public void OnGameFrame()
{
	if (!g_MapEnabled || !g_Drive)
	{
		return;
	}

	int tank = EntRefToEntIndex(g_TankRef);

	if (tank == INVALID_ENT_REFERENCE)
	{
		g_Drive = false;
		return;
	}

	float velocity[3];
	float now = GetGameTime();

	if (now >= g_PauseUntil)
	{
		g_TankX += TANK_SPEED * g_Direction * GetTickInterval();

		if (g_TankX >= TANK_TRACK_MAX_X || g_TankX <= TANK_TRACK_MIN_X)
		{
			g_TankX = (g_TankX >= TANK_TRACK_MAX_X) ? TANK_TRACK_MAX_X : TANK_TRACK_MIN_X;
			g_Direction = -g_Direction;
			g_PauseUntil = now + TANK_END_PAUSE_TIME;
		}
		else
		{
			velocity[0] = TANK_SPEED * g_Direction;
		}
	}

	float origin[3];
	origin[0] = g_TankX;
	origin[1] = g_TankY;
	origin[2] = g_TankZ;

	TeleportEntity(tank, origin, NULL_VECTOR, velocity);
}

public void OnStartButtonPressed(const char[] output, int caller, int activator, float delay)
{
	g_Active = true;
}

public void OnEndButtonPressed(const char[] output, int caller, int activator, float delay)
{
	g_Active = false;
}
