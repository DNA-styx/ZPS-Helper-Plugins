#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>

#define PLUGIN_VERSION "0.1.0"

#define CHECK_INTERVAL 1.0   // Seconds between player checks
#define TAG_HEIGHT     80.0  // Offset above player origin (feet)

int  g_iBeacon[MAXPLAYERS + 1] = { INVALID_ENT_REFERENCE, ... };
char g_sTagName[MAXPLAYERS + 1][MAX_NAME_LENGTH];

ConVar g_cvEnabled;

public Plugin myinfo =
{
    name = "[ZPS] Player Nametag",
    author = "Claude.ai guided by DNA.styx",
    description = "Shows each living player's name above their head using info_beacon.",
    version = PLUGIN_VERSION,
    url = "https://github.com/DNA-styx/ZPS-Helper-Plugins"
};

public void OnPluginStart()
{
    CreateConVar("zps_player_nametag_version", PLUGIN_VERSION, "ZPS Player Nametag version", FCVAR_NOTIFY|FCVAR_DONTRECORD);
    g_cvEnabled = CreateConVar("zps_player_nametag_enabled", "1", "Enable player nametags (0/1)", _, true, 0.0, true, 1.0);
    g_cvEnabled.AddChangeHook(OnEnabledChanged);
}

public void OnMapStart()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        g_iBeacon[i] = INVALID_ENT_REFERENCE;
        g_sTagName[i][0] = '\0';
    }

    CreateTimer(CHECK_INTERVAL, Timer_Check, _, TIMER_REPEAT|TIMER_FLAG_NO_MAPCHANGE);
}

public void OnPluginEnd()
{
    for (int i = 1; i <= MaxClients; i++)
        RemoveTag(i);
}

public void OnClientDisconnect(int client)
{
    RemoveTag(client);
}

void OnEnabledChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
    if (!convar.BoolValue)
    {
        for (int i = 1; i <= MaxClients; i++)
            RemoveTag(i);
    }
}

public Action Timer_Check(Handle timer)
{
    if (!g_cvEnabled.BoolValue)
        return Plugin_Continue;

    for (int i = 1; i <= MaxClients; i++)
    {
        bool hasTag = (EntRefToEntIndex(g_iBeacon[i]) != INVALID_ENT_REFERENCE);

        if (!IsClientInGame(i) || !IsPlayerAlive(i))
        {
            if (hasTag)
                RemoveTag(i);
            continue;
        }

        if (!hasTag)
        {
            CreateTag(i);
            continue;
        }

        // Update label if the player changed name
        char name[MAX_NAME_LENGTH];
        GetClientName(i, name, sizeof(name));
        if (!StrEqual(name, g_sTagName[i]))
            UpdateLabel(i, name);
    }

    return Plugin_Continue;
}

void CreateTag(int client)
{
    char name[MAX_NAME_LENGTH];
    GetClientName(client, name, sizeof(name));

    int beacon = CreateEntityByName("info_beacon");
    if (beacon == -1)
    {
        LogError("zps_player_nametag: CreateEntityByName(info_beacon) failed");
        return;
    }

    DispatchKeyValue(beacon, "startactive", "1");
    DispatchKeyValue(beacon, "hinttype", "3");        // Waypoint
    DispatchKeyValue(beacon, "displayteam", "0");     // Everyone
    DispatchKeyValue(beacon, "distance", "0");        // Any distance
    DispatchKeyValue(beacon, "survivorlabel", name);
    DispatchKeyValue(beacon, "zombielabel", name);

    float pos[3];
    GetClientAbsOrigin(client, pos);
    pos[2] += TAG_HEIGHT;
    TeleportEntity(beacon, pos, NULL_VECTOR, NULL_VECTOR);

    if (!DispatchSpawn(beacon))
    {
        LogError("zps_player_nametag: DispatchSpawn(info_beacon) failed");
        AcceptEntityInput(beacon, "Kill");
        return;
    }

    SetVariantString("!activator");
    AcceptEntityInput(beacon, "SetParent", client, beacon);
    AcceptEntityInput(beacon, "TurnOn");

    g_iBeacon[client] = EntIndexToEntRef(beacon);
    strcopy(g_sTagName[client], sizeof(g_sTagName[]), name);
}

void UpdateLabel(int client, const char[] name)
{
    int beacon = EntRefToEntIndex(g_iBeacon[client]);
    if (beacon == INVALID_ENT_REFERENCE)
        return;

    SetVariantString(name);
    AcceptEntityInput(beacon, "InputSetSurvivorLabel");
    SetVariantString(name);
    AcceptEntityInput(beacon, "InputSetZombieLabel");

    strcopy(g_sTagName[client], sizeof(g_sTagName[]), name);
}

void RemoveTag(int client)
{
    int beacon = EntRefToEntIndex(g_iBeacon[client]);
    if (beacon != INVALID_ENT_REFERENCE && IsValidEntity(beacon))
    {
        AcceptEntityInput(beacon, "TurnOff");
        AcceptEntityInput(beacon, "Kill");
    }
    g_iBeacon[client] = INVALID_ENT_REFERENCE;
    g_sTagName[client][0] = '\0';
}
