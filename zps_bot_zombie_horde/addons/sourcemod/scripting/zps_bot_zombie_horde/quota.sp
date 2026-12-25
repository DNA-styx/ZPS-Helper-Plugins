bool ApplyQuota(const char[] mode, int quota)
{
    ConVar cvMode = FindConVar("sm_navbot_quota_mode");
    ConVar cvQuota = FindConVar("sm_navbot_quota");

    if (cvMode == null || cvQuota == null)
    {
        LogError("[Bot Zombie Horde] sm_navbot_quota_mode/sm_navbot_quota not found, skipping.");
        return false;
    }

    cvMode.SetString(mode);
    cvQuota.SetInt(quota);
    return true;
}

Action Timer_HordeWave(Handle timer)
{
    if (!g_bMapEnabled || !g_cvEnabled.BoolValue)
    {
        g_hWaveTimer = null;
        return Plugin_Stop;
    }

    ConVar cvQuota = FindConVar("sm_navbot_quota");
    if (cvQuota == null)
    {
        LogError("[Bot Zombie Horde] sm_navbot_quota not found, stopping wave timer.");
        g_hWaveTimer = null;
        return Plugin_Stop;
    }

    LogSurvivalState("Wave");
    TopUpZombieLives();

    int humanSurvivorCount = CountHumanSurvivors();
    int oldTarget = cvQuota.IntValue;
    int cap = GetZombieCap();

    int newTarget = oldTarget + humanSurvivorCount;
    if (newTarget > cap)
    {
        newTarget = cap;
    }

    if (newTarget != oldTarget)
    {
        cvQuota.SetInt(newTarget);

        if (newTarget > oldTarget)
        {
            MessagePlayers("Horde Wave", newTarget);
        }

        if (g_cvDebug.BoolValue)
        {
            LogMessage("[Bot Zombie Horde] Wave. Survivors: %d. Cap: %d. Quota: %d -> %d.",
                humanSurvivorCount, cap, oldTarget, newTarget);
        }
    }

    // Keep running at the cap so the target follows players joining and leaving.
    return Plugin_Continue;
}

// Counts players, spectators and SourceTV. The quota plugin always keeps 2 slots free.
int GetBotCap()
{
    int others = 0;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientConnected(client))
        {
            continue;
        }

        if (IsClientInGame(client) && NavBotManager.IsNavBot(client))
        {
            continue;
        }

        others++;
    }

    int cap = MaxClients - 2 - others;
    return (cap < 0) ? 0 : cap;
}

// Free-slot cap, further limited by zombies per real survivor when set.
// Real zombie players count towards that limit.
int GetZombieCap()
{
    int cap = GetBotCap();
    int perPlayer = GetZombiesPerPlayer();

    if (perPlayer <= 0)
    {
        return cap;
    }

    int survivors = CountHumanSurvivors();
    int playerCap;

    if (survivors == 0)
    {
        // Quota 0 would kick the spared survivor bot and end the round.
        playerCap = 2;
    }
    else
    {
        playerCap = perPlayer * survivors - CountHumanZombies();
        if (playerCap < 0)
        {
            playerCap = 0;
        }
    }

    return (playerCap < cap) ? playerCap : cap;
}

void ClampQuotaToCap()
{
    if (!g_bMapEnabled || !g_cvEnabled.BoolValue)
    {
        return;
    }

    ConVar cvMode = FindConVar("sm_navbot_quota_mode");
    ConVar cvQuota = FindConVar("sm_navbot_quota");

    if (cvMode == null || cvQuota == null)
    {
        return;
    }

    // Only normal mode counts bots alone; leave fill/match untouched.
    char mode[16];
    cvMode.GetString(mode, sizeof(mode));
    if (!StrEqual(mode, "normal", false))
    {
        return;
    }

    int cap = GetZombieCap();
    if (cvQuota.IntValue > cap)
    {
        if (g_cvDebug.BoolValue)
        {
            LogMessage("[Bot Zombie Horde] Quota lowered %d -> %d.",
                cvQuota.IntValue, cap);
        }

        cvQuota.SetInt(cap);
    }
}

// Kicks NavBots above the quota straight away instead of waiting for the quota plugin.
// The spared survivor bot is kept.
void KickExtraBots()
{
    ConVar cvQuota = FindConVar("sm_navbot_quota");
    if (cvQuota == null)
    {
        return;
    }

    int bots[MAXPLAYERS + 1];
    int botCount = 0;
    int kept = 0;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || !NavBotManager.IsNavBot(client))
        {
            continue;
        }

        if (GetClientTeam(client) == TEAM_SURVIVOR && IsPlayerAlive(client))
        {
            kept++;
            continue;
        }

        bots[botCount] = client;
        botCount++;
    }

    int extra = kept + botCount - cvQuota.IntValue;

    for (int i = 0; i < extra && i < botCount; i++)
    {
        KickClient(bots[i], "Horde round start");
    }

    if (extra > 0 && g_cvDebug.BoolValue)
    {
        LogMessage("[Bot Zombie Horde] Kicked %d extra bot(s).", (extra < botCount) ? extra : botCount);
    }
}
