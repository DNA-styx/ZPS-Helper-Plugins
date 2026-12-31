/**
 * ZPS Bot Zombie Horde
 * Author: Claude.ai guided by DNA.styx
 * Ramps NavBot zombie population over time via sm_navbot_quota on configured maps.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <navbot>

#define PLUGIN_VERSION      "0.28.0"

#define TEAM_SURVIVOR       2
#define TEAM_ZOMBIE         3

#define ROUND_START_DELAY   12.0
#define FREEZE_POLL_INTERVAL 1.0
#define SURVIVAL_ZOMBIE_LIVES 999
#define SETTINGS_MESSAGE_TIME 5.0

ConVar g_cvVersion;
ConVar g_cvEnabled;
ConVar g_cvDebug;
ConVar g_cvHordeSkillLevel;
ConVar g_cvDefaultSkillLevel;
ConVar g_cvWaveInterval;
ConVar g_cvFreezeDuration;
ConVar g_cvUnfreezeWarningSeconds;
ConVar g_cvBotHoldDuration;
ConVar g_cvZombiesPerPlayer;
ConVar g_cvRoundTime;
ConVar g_cvNavBotSkillLevel;

Handle g_hRoundTimer;
Handle g_hWaveTimer;
Handle g_hWaveDelayTimer;
Handle g_hFreezeTimer;
Handle g_hFreezeWarningTimer;
Handle g_hPrepareTimer;
Handle g_hBotHoldTimer;
Handle g_hTimeWarn5Timer;
Handle g_hTimeWarn1Timer;
bool   g_bMapEnabled;
bool   g_bSurvivalMap;
bool   g_bRoundStarted;
bool   g_bFrozenThisRound[MAXPLAYERS + 1];
float  g_fFreezeEndTime;
bool   g_bHeld[MAXPLAYERS + 1];
float  g_fBotHoldEndTime;

// Per-map overrides from the map config; -1 = use the cvar.
float  g_fMapFreezeDuration = -1.0;
int    g_iMapZombiesPerPlayer = -1;
int    g_iMapRoundTime = -1;

#include "zps_bot_zombie_horde/util.sp"
#include "zps_bot_zombie_horde/quota.sp"
#include "zps_bot_zombie_horde/freeze.sp"
#include "zps_bot_zombie_horde/roundstart.sp"

public Plugin myinfo =
{
    name        = "ZPS Bot Zombie Horde",
    author      = "Claude.ai guided by DNA.styx",
    description = "Ramps NavBot zombie population over time on configured maps",
    version     = PLUGIN_VERSION,
    url         = "https://github.com/DNA-styx/ZPS-Helper-Plugins"
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    if (late)
    {
        if (!LibraryExists("navbot"))
        {
            strcopy(error, err_max, "NavBot extension not running!");
            return APLRes_SilentFailure;
        }
    }

    return APLRes_Success;
}

public void OnPluginStart()
{
    g_cvVersion = CreateConVar(
        "zps_bot_zombie_horde_version", PLUGIN_VERSION,
        "Plugin version.",
        FCVAR_NOTIFY | FCVAR_DONTRECORD
    );

    g_cvEnabled = CreateConVar(
        "zps_bot_zombie_horde_enabled", "1",
        "Enable the bot horde behavior. 0 = disabled, 1 = enabled.",
        FCVAR_PROTECTED, true, 0.0, true, 1.0
    );

    g_cvDebug = CreateConVar(
        "zps_bot_zombie_horde_debug", "0",
        "Log wave target changes. 0 = off, 1 = on.",
        FCVAR_PROTECTED, true, 0.0, true, 1.0
    );

    g_cvHordeSkillLevel = CreateConVar(
        "zps_bot_zombie_horde_skill_level", "3",
        "sm_navbot_skill_level value to set on horde-enabled maps.",
        FCVAR_PROTECTED
    );

    g_cvDefaultSkillLevel = CreateConVar(
        "zps_bot_zombie_horde_default_skill_level", "1",
        "sm_navbot_skill_level value to set on non-horde maps.",
        FCVAR_PROTECTED
    );

    g_cvWaveInterval = CreateConVar(
        "zps_bot_zombie_horde_wave_interval", "60.0",
        "Seconds between zombie waves.",
        FCVAR_PROTECTED, true, 1.0
    );

    g_cvFreezeDuration = CreateConVar(
        "zps_bot_zombie_horde_freeze_duration", "30.0",
        "Seconds zombies stand still after round start. 0 = no freeze.",
        FCVAR_PROTECTED, true, 0.0
    );

    g_cvUnfreezeWarningSeconds = CreateConVar(
        "zps_bot_zombie_horde_unfreeze_warning_seconds", "10.0",
        "Seconds before unfreeze to show a warning message.",
        FCVAR_PROTECTED, true, 0.0
    );

    g_cvBotHoldDuration = CreateConVar(
        "zps_bot_zombie_horde_bot_hold_duration", "60.0",
        "Seconds survivor bots stand still from map start and each round start. 0 = off.",
        FCVAR_PROTECTED, true, 0.0
    );

    g_cvZombiesPerPlayer = CreateConVar(
        "zps_bot_zombie_horde_zombies_per_player", "0",
        "Most zombie bots per real survivor. 0 = fill to free slots.",
        FCVAR_PROTECTED, true, 0.0
    );

    g_cvRoundTime = CreateConVar(
        "zps_bot_zombie_horde_round_time", "600",
        "Round time in seconds on zps_ survival maps, set at round start. 0 = map default.",
        FCVAR_PROTECTED, true, 0.0
    );

    AutoExecConfig(true, "zps_bot_zombie_horde");
    g_cvVersion.SetString(PLUGIN_VERSION);

    LoadTranslations("zps_bot_zombie_horde.phrases");

    g_cvNavBotSkillLevel = FindConVar("sm_navbot_skill_level");

    HookEvent("clientsound", Event_ClientSound);
    HookEvent("player_team", Event_PlayerTeam);
}

public void OnMapStart()
{
    // NO_MAPCHANGE timers are already freed here: null them, never delete.
    g_hRoundTimer = null;
    g_hWaveTimer = null;
    g_hWaveDelayTimer = null;
    g_hFreezeTimer = null;
    g_hFreezeWarningTimer = null;
    g_hPrepareTimer = null;
    g_hBotHoldTimer = null;
    g_hTimeWarn5Timer = null;
    g_hTimeWarn1Timer = null;

    // Game time restarts each map; a stale end time would freeze players.
    g_fFreezeEndTime = 0.0;
    g_bRoundStarted = false;

    // The quota plugin's own cfg restores its settings on every map change.
    g_bMapEnabled = LoadMapSettings();
    g_bSurvivalMap = IsSurvivalMap();
    ApplyNavBotSkillLevel();

    StartBotHold();
}

// Runs after AutoExecConfig, so the volunteer plugin's cfg can't undo it.
// On other maps that cfg restores its own value on the map change.
public void OnConfigsExecuted()
{
    if (!g_bMapEnabled || !g_cvEnabled.BoolValue)
    {
        return;
    }

    ConVar cvVolunteerMax = FindConVar("zps_bot_volunteer_zombie_maxplayers");
    if (cvVolunteerMax != null)
    {
        cvVolunteerMax.SetInt(0);
    }
}

public void OnClientPutInServer(int client)
{
    if (IsFakeClient(client))
    {
        SDKHook(client, SDKHook_SpawnPost, OnBotSpawnPost);
        return;
    }

    ClampQuotaToCap();
}

// Same-map use only. Never call from OnMapStart.
void ClearHordeTimers()
{
    delete g_hRoundTimer;
    delete g_hWaveTimer;
    delete g_hWaveDelayTimer;
    delete g_hFreezeTimer;
    delete g_hFreezeWarningTimer;
    delete g_hPrepareTimer;
    delete g_hTimeWarn5Timer;
    delete g_hTimeWarn1Timer;
}

void Event_ClientSound(Event event, const char[] name, bool dontBroadcast)
{
    if (!g_bMapEnabled || !g_cvEnabled.BoolValue)
    {
        return;
    }

    char sound[64];
    event.GetString("sound", sound, sizeof(sound));

    // Covers Round_End.Human, Round_End.Zombie and Round_End.Stalemate.
    if (StrContains(sound, "Round_End", false) != -1)
    {
        // Fires once per client; only the first one sees the round as live.
        if (g_bRoundStarted)
        {
            LogSurvivalState(sound);
        }

        g_bRoundStarted = false;
        return;
    }

    if (StrContains(sound, "Round_Starting", false) == -1)
    {
        return;
    }

    // Fires once per client; clear the previous round's timers before restarting.
    g_bRoundStarted = false;
    ClearHordeTimers();
    StartBotHold();
    g_hRoundTimer = CreateTimer(ROUND_START_DELAY, Timer_HordeRoundStart, _, TIMER_FLAG_NO_MAPCHANGE);
}

void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
    if (!g_bMapEnabled || !g_cvEnabled.BoolValue || !g_bRoundStarted)
    {
        return;
    }

    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client <= 0 || !IsClientInGame(client) || IsFakeClient(client))
    {
        return;
    }

    int team = event.GetInt("team");

    // Joined or killed: re-apply the cap once the team change has applied.
    if (team == TEAM_ZOMBIE)
    {
        RequestFrame(Frame_ClampQuota);
        return;
    }

    if (team != TEAM_SURVIVOR)
    {
        return;
    }

    KillSurvivorBots();
}

void Frame_ClampQuota()
{
    ClampQuotaToCap();
}

void OnBotSpawnPost(int client)
{
    if (!g_bMapEnabled || !g_cvEnabled.BoolValue || !g_bRoundStarted)
    {
        return;
    }

    // One frame later, so the spawn's team has applied.
    RequestFrame(Frame_CheckLateBot, GetClientUserId(client));
}

void Frame_CheckLateBot(int userid)
{
    int client = GetClientOfUserId(userid);
    if (client <= 0 || !IsClientInGame(client))
    {
        return;
    }

    KillLateSurvivorBot(client);
}
