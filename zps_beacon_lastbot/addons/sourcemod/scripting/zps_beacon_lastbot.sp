#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>

#define PLUGIN_VERSION "3.0.0"

#define TEAM_SURVIVORS 2
#define ROUND_START_DELAY 10.0

#define BEACON_RADIUS 375.0
#define SPRITE_BEAM "sprites/laser.vmt"
#define SPRITE_HALO "sprites/halo01.vmt"
#define SOUND_BLIP "buttons/blip1.wav"

int g_iOuterColor[4] = {128, 128, 128, 255};
int g_iInnerColor[4] = {255, 75, 75, 255};

bool g_bLastAliveActive = false;
bool g_bMonitoring = false;
int g_iBeaconUserId = -1;
int g_iBeamSprite = -1;
int g_iHaloSprite = -1;

Handle g_hBeaconTimer = null;

public Plugin myinfo =
{
    name = "[ZPS] Beacon Last Bot",
    author = "Claude.ai guided by DNA.styx",
    description = "Beacons the last Survivor bot.",
    version = PLUGIN_VERSION,
    url = "https://github.com/DNA-styx/ZPS-Helper-Plugins"
};

public void OnPluginStart()
{
    CreateConVar("zps_beacon_lastbot_version", PLUGIN_VERSION, "ZPS Beacon Last Bot plugin version", FCVAR_NOTIFY|FCVAR_DONTRECORD);

    g_bMonitoring = true;

    HookEvent("clientsound", Event_ClientSound, EventHookMode_Post);

    CreateTimer(15.0, Timer_CheckLastPlayer, _, TIMER_REPEAT);
}

public void OnMapStart()
{
    g_iBeamSprite = PrecacheModel(SPRITE_BEAM);
    g_iHaloSprite = PrecacheModel(SPRITE_HALO);
    PrecacheSound(SOUND_BLIP, true);

    g_bLastAliveActive = false;
    g_bMonitoring = false;
}

public void OnMapEnd()
{
    g_hBeaconTimer = null;
    g_iBeaconUserId = -1;
}

public void Event_ClientSound(Event event, const char[] name, bool dontBroadcast)
{
    char sSound[64];
    event.GetString("sound", sSound, sizeof(sSound));

    if (StrContains(sSound, "Round_Starting", false) != -1)
    {
        StopBeacon();

        g_bLastAliveActive = false;
        g_bMonitoring = false;

        CreateTimer(ROUND_START_DELAY, Timer_EnableMonitoring, _, TIMER_FLAG_NO_MAPCHANGE);
    }
}

public Action Timer_EnableMonitoring(Handle timer)
{
    g_bMonitoring = true;
    return Plugin_Stop;
}

public Action Timer_CheckLastPlayer(Handle timer)
{
    if (!g_bMonitoring)
        return Plugin_Continue;

    int aliveCount = 0;
    int aliveClient = -1;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && IsPlayerAlive(i) && GetClientTeam(i) == TEAM_SURVIVORS)
        {
            aliveCount++;
            aliveClient = i;
        }
    }

    bool shouldBeActive = (aliveCount == 1 && aliveClient != -1 && IsFakeClient(aliveClient));

    if (shouldBeActive && !g_bLastAliveActive)
    {
        g_bLastAliveActive = true;

        PrintToChatAll("\x05[NAV]\x01 Last bot beaconed");

        StartBeacon(GetClientUserId(aliveClient));
    }
    else if (!shouldBeActive && g_bLastAliveActive)
    {
        g_bLastAliveActive = false;
        StopBeacon();
    }

    return Plugin_Continue;
}

void StartBeacon(int userid)
{
    StopBeacon();

    g_iBeaconUserId = userid;
    g_hBeaconTimer = CreateTimer(1.0, Timer_Beacon, _, TIMER_REPEAT|TIMER_FLAG_NO_MAPCHANGE);
}

void StopBeacon()
{
    if (g_hBeaconTimer != null)
    {
        KillTimer(g_hBeaconTimer);
        g_hBeaconTimer = null;
    }

    g_iBeaconUserId = -1;
}

public Action Timer_Beacon(Handle timer)
{
    int client = GetClientOfUserId(g_iBeaconUserId);

    if (client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVORS)
    {
        g_hBeaconTimer = null;
        g_iBeaconUserId = -1;
        return Plugin_Stop;
    }

    float vec[3];
    GetClientAbsOrigin(client, vec);
    vec[2] += 10.0;

    if (g_iBeamSprite > -1 && g_iHaloSprite > -1)
    {
        TE_SetupBeamRingPoint(vec, 10.0, BEACON_RADIUS, g_iBeamSprite, g_iHaloSprite, 0, 15, 0.5, 5.0, 0.0, g_iOuterColor, 10, 0);
        TE_SendToAll();

        TE_SetupBeamRingPoint(vec, 10.0, BEACON_RADIUS, g_iBeamSprite, g_iHaloSprite, 0, 10, 0.6, 10.0, 0.5, g_iInnerColor, 10, 0);
        TE_SendToAll();
    }

    GetClientEyePosition(client, vec);
    EmitAmbientSound(SOUND_BLIP, vec, client, SNDLEVEL_RAIDSIREN);

    return Plugin_Continue;
}
