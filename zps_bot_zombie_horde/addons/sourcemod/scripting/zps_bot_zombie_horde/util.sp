// A map entry is either "map" "1" or a block of keys overriding the cvars.
bool LoadMapSettings()
{
    g_fMapFreezeDuration = -1.0;
    g_iMapZombiesPerPlayer = -1;
    g_iMapRoundTime = -1;

    char mapName[64];
    GetCurrentMap(mapName, sizeof(mapName));
    GetMapDisplayName(mapName, mapName, sizeof(mapName));

    char path[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, path, sizeof(path), "configs/zps_bot_zombie_horde/zps_bot_zombie_horde_maps.cfg");

    if (!FileExists(path))
    {
        return false;
    }

    KeyValues kv = new KeyValues("Maps");
    bool enabled = false;

    if (kv.ImportFromFile(path) && kv.JumpToKey(mapName))
    {
        if (kv.GotoFirstSubKey(false))
        {
            kv.GoBack();
            enabled = true;
            g_fMapFreezeDuration = kv.GetFloat("freeze", -1.0);
            g_iMapZombiesPerPlayer = kv.GetNum("zombies_per_player", -1);
            g_iMapRoundTime = kv.GetNum("round_time", -1);
        }
        else
        {
            enabled = kv.GetNum(NULL_STRING, 0) != 0;
        }
    }

    delete kv;
    return enabled;
}

// Survival maps are named zps_*.
bool IsSurvivalMap()
{
    char mapName[64];
    GetCurrentMap(mapName, sizeof(mapName));
    GetMapDisplayName(mapName, mapName, sizeof(mapName));

    return StrContains(mapName, "zps_", false) == 0;
}

// Debug only. Property names are the ones ZPSUTIL (xerox8521) uses.
void LogSurvivalState(const char[] where)
{
    if (!g_bSurvivalMap || !g_cvDebug.BoolValue)
    {
        return;
    }

    float now = GetGameTime();
    float roundTime = GameRules_GetPropFloat("m_flRoundTime");

    LogMessage("[Bot Zombie Horde] %s. Zombie lives: %d. Round time end: %.1f, now: %.1f, remaining: %.1f.",
        where, GameRules_GetProp("m_iZombieLives"), roundTime, now, roundTime - now);
}

// Survival maps: lots of zombie lives and a set round time (properties from ZPSUTIL by xerox8521).
void ApplySurvivalSettings()
{
    if (!g_bSurvivalMap)
    {
        return;
    }

    TopUpZombieLives();

    int roundTime = GetSurvivalRoundTime();

    if (roundTime > 0)
    {
        GameRules_SetPropFloat("m_flRoundTime", GetGameTime() + float(roundTime));
    }

    LogSurvivalState("Survival settings applied");
}

int GetSurvivalRoundTime()
{
    return (g_iMapRoundTime >= 0) ? g_iMapRoundTime : g_cvRoundTime.IntValue;
}

void TopUpZombieLives()
{
    if (g_bSurvivalMap)
    {
        GameRules_SetProp("m_iZombieLives", SURVIVAL_ZOMBIE_LIVES);
    }
}

// Shows the time to survive and schedules the 5 and 1 minute warnings.
void ShowSurvivalTime()
{
    if (!g_bSurvivalMap)
    {
        return;
    }

    float remaining = GameRules_GetPropFloat("m_flRoundTime") - GetGameTime();

    if (remaining <= 0.0 || remaining > 86400.0)
    {
        return;
    }

    MessagePlayers("Horde Survive", RoundToNearest(remaining / 60.0), true);

    if (remaining > 300.0)
    {
        g_hTimeWarn5Timer = CreateTimer(remaining - 300.0, Timer_TimeWarn5, _, TIMER_FLAG_NO_MAPCHANGE);
    }

    if (remaining > 60.0)
    {
        g_hTimeWarn1Timer = CreateTimer(remaining - 60.0, Timer_TimeWarn1, _, TIMER_FLAG_NO_MAPCHANGE);
    }
}

Action Timer_TimeWarn5(Handle timer)
{
    g_hTimeWarn5Timer = null;
    MessagePlayers("Horde Five Minutes Left", -1, true);
    LogSurvivalState("5 minute warning");
    return Plugin_Stop;
}

Action Timer_TimeWarn1(Handle timer)
{
    g_hTimeWarn1Timer = null;
    MessagePlayers("Horde One Minute Left", -1, true);
    LogSurvivalState("1 minute warning");
    return Plugin_Stop;
}

float GetFreezeDuration()
{
    return (g_fMapFreezeDuration >= 0.0) ? g_fMapFreezeDuration : g_cvFreezeDuration.FloatValue;
}

int GetZombiesPerPlayer()
{
    return (g_iMapZombiesPerPlayer >= 0) ? g_iMapZombiesPerPlayer : g_cvZombiesPerPlayer.IntValue;
}

void ApplyNavBotSkillLevel()
{
    int level = g_bMapEnabled ? g_cvHordeSkillLevel.IntValue : g_cvDefaultSkillLevel.IntValue;
    g_cvNavBotSkillLevel.SetInt(level);
}

int CountHumanSurvivors()
{
    int count = 0;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || IsFakeClient(client))
        {
            continue;
        }

        if (GetClientTeam(client) == TEAM_SURVIVOR)
        {
            count++;
        }
    }

    return count;
}

int CountHumanZombies()
{
    int count = 0;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || IsFakeClient(client))
        {
            continue;
        }

        if (GetClientTeam(client) == TEAM_ZOMBIE)
        {
            count++;
        }
    }

    return count;
}

// Centre text to alive real players on both teams; also chat when chat is true.
void MessagePlayers(const char[] phrase, int value = -1, bool chat = false)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || IsFakeClient(client))
        {
            continue;
        }

        int team = GetClientTeam(client);
        if ((team != TEAM_SURVIVOR && team != TEAM_ZOMBIE) || !IsPlayerAlive(client))
        {
            continue;
        }

        if (value == -1)
        {
            PrintCenterText(client, "%T", phrase, client);
            if (chat)
            {
                PrintToChat(client, "%T", phrase, client);
            }
        }
        else
        {
            PrintCenterText(client, "%T", phrase, client, value);
            if (chat)
            {
                PrintToChat(client, "%T", phrase, client, value);
            }
        }
    }
}

void ShowHordeSettings()
{
    int perPlayer = GetZombiesPerPlayer();

    if (perPlayer > 0)
    {
        MessagePlayers("Horde Settings Max", perPlayer, true);
    }
    else
    {
        MessagePlayers("Horde Settings Wave", RoundToNearest(g_cvWaveInterval.FloatValue), true);
    }
}
