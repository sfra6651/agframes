local addonName, ns = ...

-- Default saved variable settings
local defaults = {
    playerX = -200,
    playerY = -200,
    targetX = 200,
    targetY = -200,
    locked = true,
    showPowerText = false,
    classColorHealth = true,
}

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, name)
    if name ~= addonName then return end

    -- Initialize saved variables with defaults
    if not AGFramesDB then
        AGFramesDB = {}
    end
    for k, v in pairs(defaults) do
        if AGFramesDB[k] == nil then
            AGFramesDB[k] = v
        end
    end
    ns.db = AGFramesDB

    loader:UnregisterAllEvents()
end)

-- Slash command
SLASH_AGFRAMES1 = "/agf"
SLASH_AGFRAMES2 = "/agframes"
SlashCmdList["AGFRAMES"] = function(msg)
    local cmd = strlower(strtrim(msg))
    if cmd == "lock" then
        ns.db.locked = true
        ns.LockFrames()
        print("|cff00ccffAGFrames:|r Frames locked.")
    elseif cmd == "unlock" then
        ns.db.locked = false
        ns.UnlockFrames()
        print("|cff00ccffAGFrames:|r Frames unlocked. Drag to reposition.")
    elseif cmd == "reset" then
        ns.db.playerX = defaults.playerX
        ns.db.playerY = defaults.playerY
        ns.db.targetX = defaults.targetX
        ns.db.targetY = defaults.targetY
        ns.ResetPositions()
        print("|cff00ccffAGFrames:|r Positions reset to default.")
    else
        print("|cff00ccffAGFrames|r commands:")
        print("  /agf lock   - Lock frame positions")
        print("  /agf unlock - Unlock frames for dragging")
        print("  /agf reset  - Reset positions to default")
    end
end
