/**
 * ZPS Infinite Flashlight v1.4
 * Keeps survivor flashlights switched on at all times, with a battery that
 * never runs out.
 */

#include <sourcemod>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION   "1.4"
#define CHECK_INTERVAL   1.0
#define TEAM_SURVIVOR    2
#define EF_DIMLIGHT      4      // Source SDK flashlight effect bit (unconfirmed for ZPS)
#define TOGGLE_COOLDOWN  3.0    // seconds to wait after toggling before checking again

float g_flMaxBattery[MAXPLAYERS + 1];
float g_flNextToggle[MAXPLAYERS + 1];
bool  g_bManualOff[MAXPLAYERS + 1];   // player switched it off themselves
bool  g_bOurCommand;                   // true while the plugin issues enhancevision

public Plugin myinfo =
{
    name        = "ZPS Infinite Flashlight",
    author      = "Claude.ai guided by DNA.styx",
    description = "Survivor flashlight always on with infinite battery",
    version     = PLUGIN_VERSION,
    url         = "https://github.com/DNA-styx/ZPS-Helper-Plugins"
};

public void OnPluginStart()
{
    CreateConVar("zps_infinite_flashlight_version", PLUGIN_VERSION,
        "Plugin version.", FCVAR_NOTIFY | FCVAR_DONTRECORD);

    AddCommandListener(Listener_EnhanceVision, "enhancevision");

    CreateTimer(CHECK_INTERVAL, Timer_TopUp, _, TIMER_REPEAT);
}

public void OnClientPutInServer(int client)
{
    g_flMaxBattery[client] = 0.0;
    g_flNextToggle[client] = 0.0;
    g_bManualOff[client]   = false;
}

public void OnClientDisconnect(int client)
{
    g_flMaxBattery[client] = 0.0;
    g_flNextToggle[client] = 0.0;
    g_bManualOff[client]   = false;
}

public Action Timer_TopUp(Handle timer)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client))
            continue;

        // Clear the manual-off choice when the player dies, so it resets each life.
        if (!IsPlayerAlive(client))
        {
            g_bManualOff[client] = false;
            continue;
        }

        if (GetClientTeam(client) != TEAM_SURVIVOR)
            continue;

        // Force flashlight on. enhancevision toggles it (confirmed in zps_navbot_actions).
        float now = GetGameTime();
        bool  isOn = (GetEntProp(client, Prop_Send, "m_fEffects") & EF_DIMLIGHT) != 0;

        if (!isOn && !g_bManualOff[client] && now >= g_flNextToggle[client])
        {
            g_bOurCommand = true;
            FakeClientCommand(client, "enhancevision");
            g_bOurCommand = false;
            g_flNextToggle[client] = now + TOGGLE_COOLDOWN;
        }

        float battery = GetEntPropFloat(client, Prop_Send, "m_flFlashBattery");

        // Learn the full value: highest reading seen for this client.
        if (battery > g_flMaxBattery[client])
        {
            g_flMaxBattery[client] = battery;
            continue;
        }

        if (battery < g_flMaxBattery[client])
            SetEntPropFloat(client, Prop_Send, "m_flFlashBattery", g_flMaxBattery[client]);
    }

    return Plugin_Continue;
}

// Player pressed their flashlight key. Light currently on = they are turning it off.
public Action Listener_EnhanceVision(int client, const char[] command, int argc)
{
    if (g_bOurCommand || client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Continue;

    if (GetClientTeam(client) != TEAM_SURVIVOR)
        return Plugin_Continue;

    g_bManualOff[client] = (GetEntProp(client, Prop_Send, "m_fEffects") & EF_DIMLIGHT) != 0;

    return Plugin_Continue;
}
