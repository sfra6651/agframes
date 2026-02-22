local addonName, ns = ...
local L = ns.LAYOUT

-- ============================================================
-- Utility
-- ============================================================

local function ClassColor(unit)
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        local c = RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b end
    end
    -- NPC / fallback: color by reaction
    local reaction = UnitReaction(unit, "player")
    if reaction then
        if reaction >= 5 then return 0.0, 0.8, 0.0 end -- friendly
        if reaction == 4 then return 1.0, 1.0, 0.0 end -- neutral
        return 0.8, 0.0, 0.0 -- hostile
    end
    return 0.0, 0.8, 0.0
end

local function ShortNumber(n)
    if n >= 1e6 then
        return string.format("%.1fm", n / 1e6)
    elseif n >= 1e3 then
        return string.format("%.1fk", n / 1e3)
    end
    return tostring(n)
end

-- ============================================================
-- Hide default Blizzard frames
-- ============================================================

local function HideBlizzardFrames()
    local hidden = CreateFrame("Frame")
    hidden:Hide()

    local frames = { PlayerFrame, TargetFrame, PetFrame }
    for _, f in ipairs(frames) do
        if f then
            f:UnregisterAllEvents()
            f:SetParent(hidden)
            f:Hide()
        end
    end

    -- Target-of-target is a child of TargetFrame, handled above
end

-- ============================================================
-- Frame creation
-- ============================================================

local allFrames = {}

local function MakeDraggable(frame, unitKey)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if not ns.db.locked then
            self:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        -- Save position relative to UIParent center
        local cx, cy = UIParent:GetCenter()
        local fx, fy = self:GetCenter()
        if unitKey then
            ns.db[unitKey .. "X"] = fx - cx
            ns.db[unitKey .. "Y"] = fy - cy
        end
    end)
end

local function CreateBorder(frame)
    local bd = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    bd:SetPoint("TOPLEFT", -1, 1)
    bd:SetPoint("BOTTOMRIGHT", 1, -1)
    bd:SetFrameLevel(frame:GetFrameLevel() - 1)
    bd:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    bd:SetBackdropBorderColor(L.BORDER_R, L.BORDER_G, L.BORDER_B, L.BORDER_A)
    frame.Border = bd
end

local function CreateUnitFrame(unit, width, height)
    local name = "AGFrames_" .. unit .. "Frame"
    local f = CreateFrame("Button", name, UIParent, "SecureUnitButtonTemplate")
    f:SetSize(width, height)
    f:SetAttribute("unit", unit)
    f:SetAttribute("type1", "target") -- left click targets
    f:SetAttribute("type2", "togglemenu") -- right click opens menu
    RegisterUnitWatch(f)

    f.unit = unit

    -- Background
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetColorTexture(L.BG_R, L.BG_G, L.BG_B, L.BG_A)

    -- Health bar
    local powerH = math.floor(height * L.POWER_HEIGHT_RATIO)
    local healthH = height - powerH - (L.PADDING * 3)

    f.Health = CreateFrame("StatusBar", nil, f)
    f.Health:SetStatusBarTexture(L.BAR_TEXTURE)
    f.Health:SetPoint("TOPLEFT", f, "TOPLEFT", L.PADDING, -L.PADDING)
    f.Health:SetPoint("TOPRIGHT", f, "TOPRIGHT", -L.PADDING, -L.PADDING)
    f.Health:SetHeight(healthH)
    f.Health:SetMinMaxValues(0, 1)
    f.Health:SetStatusBarColor(0, 0.8, 0)

    -- Health background (deficit)
    f.Health.bg = f.Health:CreateTexture(nil, "BACKGROUND")
    f.Health.bg:SetAllPoints()
    f.Health.bg:SetColorTexture(0.15, 0.15, 0.15, 1)

    -- Power bar
    f.Power = CreateFrame("StatusBar", nil, f)
    f.Power:SetStatusBarTexture(L.BAR_TEXTURE)
    f.Power:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", L.PADDING, L.PADDING)
    f.Power:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -L.PADDING, L.PADDING)
    f.Power:SetHeight(powerH)
    f.Power:SetMinMaxValues(0, 1)

    f.Power.bg = f.Power:CreateTexture(nil, "BACKGROUND")
    f.Power.bg:SetAllPoints()
    f.Power.bg:SetColorTexture(0.1, 0.1, 0.1, 1)

    -- Name text (left side of health bar)
    f.Name = f.Health:CreateFontString(nil, "OVERLAY")
    f.Name:SetFont(L.FONT, L.FONT_SIZE, L.FONT_FLAGS)
    f.Name:SetPoint("LEFT", f.Health, "LEFT", 4, 0)
    f.Name:SetJustifyH("LEFT")

    -- Health text (right side of health bar)
    f.HealthText = f.Health:CreateFontString(nil, "OVERLAY")
    f.HealthText:SetFont(L.FONT, L.FONT_SIZE_SM, L.FONT_FLAGS)
    f.HealthText:SetPoint("RIGHT", f.Health, "RIGHT", -4, 0)
    f.HealthText:SetJustifyH("RIGHT")

    -- Level text (to the left of name for target)
    if unit == "target" then
        f.Level = f.Health:CreateFontString(nil, "OVERLAY")
        f.Level:SetFont(L.FONT, L.FONT_SIZE_SM, L.FONT_FLAGS)
        f.Level:SetPoint("RIGHT", f.Name, "LEFT", -2, 0)
    end

    -- Truncate name so it doesn't overlap health text
    f.Name:SetPoint("RIGHT", f.HealthText, "LEFT", -4, 0)

    CreateBorder(f)

    -- Register events
    f:SetScript("OnEvent", ns.OnEvent)
    f:RegisterEvent("UNIT_HEALTH")
    f:RegisterEvent("UNIT_MAXHEALTH")
    f:RegisterEvent("UNIT_POWER_UPDATE")
    f:RegisterEvent("UNIT_MAXPOWER")
    f:RegisterEvent("UNIT_POWER_FREQUENT")
    f:RegisterEvent("UNIT_NAME_UPDATE")
    f:RegisterEvent("UNIT_DISPLAYPOWER")
    f:RegisterEvent("PLAYER_TARGET_CHANGED")
    f:RegisterEvent("UNIT_PET")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("UNIT_LEVEL")

    allFrames[#allFrames + 1] = f
    return f
end

-- ============================================================
-- Update functions
-- ============================================================

local function UpdateHealth(frame)
    local unit = frame.unit
    if not UnitExists(unit) then return end
    local hp = UnitHealth(unit)
    local hpMax = UnitHealthMax(unit)
    frame.Health:SetMinMaxValues(0, hpMax)
    frame.Health:SetValue(hp)

    if ns.db.classColorHealth then
        frame.Health:SetStatusBarColor(ClassColor(unit))
    else
        frame.Health:SetStatusBarColor(0, 0.8, 0)
    end

    if hpMax > 0 then
        local pct = math.floor((hp / hpMax) * 100)
        frame.HealthText:SetText(ShortNumber(hp) .. "  " .. pct .. "%")
    else
        frame.HealthText:SetText("")
    end
end

local function UpdatePower(frame)
    local unit = frame.unit
    if not UnitExists(unit) then return end
    local pp = UnitPower(unit)
    local ppMax = UnitPowerMax(unit)
    frame.Power:SetMinMaxValues(0, ppMax)
    frame.Power:SetValue(pp)

    local pType, pToken, r, g, b = UnitPowerType(unit)
    if PowerBarColor and PowerBarColor[pToken] then
        local c = PowerBarColor[pToken]
        frame.Power:SetStatusBarColor(c.r, c.g, c.b)
    elseif r then
        frame.Power:SetStatusBarColor(r, g, b)
    else
        frame.Power:SetStatusBarColor(0.0, 0.5, 1.0)
    end
end

local function UpdateName(frame)
    local unit = frame.unit
    if not UnitExists(unit) then
        frame.Name:SetText("")
        return
    end
    local name = UnitName(unit) or ""
    frame.Name:SetText(name)

    -- White for player names, light yellow for NPCs
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        local c = RAID_CLASS_COLORS[class]
        if c then
            frame.Name:SetTextColor(c.r, c.g, c.b)
        else
            frame.Name:SetTextColor(1, 1, 1)
        end
    else
        frame.Name:SetTextColor(1, 1, 1)
    end
end

local function UpdateLevel(frame)
    if not frame.Level then return end
    local unit = frame.unit
    if not UnitExists(unit) then
        frame.Level:SetText("")
        return
    end
    local level = UnitLevel(unit)
    if level and level > 0 then
        local color = GetCreatureDifficultyColor(level)
        frame.Level:SetText(level)
        frame.Level:SetTextColor(color.r, color.g, color.b)
    elseif level == -1 then
        frame.Level:SetText("??")
        frame.Level:SetTextColor(1, 0, 0)
    else
        frame.Level:SetText("")
    end
end

local function UpdateAll(frame)
    if not UnitExists(frame.unit) then return end
    UpdateHealth(frame)
    UpdatePower(frame)
    UpdateName(frame)
    UpdateLevel(frame)
end

-- ============================================================
-- Event handler
-- ============================================================

function ns.OnEvent(self, event, arg1, ...)
    if event == "PLAYER_ENTERING_WORLD" then
        UpdateAll(self)
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        if arg1 == self.unit then UpdateHealth(self) end
    elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_POWER_FREQUENT" then
        if arg1 == self.unit then UpdatePower(self) end
    elseif event == "UNIT_DISPLAYPOWER" then
        if arg1 == self.unit then UpdatePower(self) end
    elseif event == "UNIT_NAME_UPDATE" then
        if arg1 == self.unit then UpdateName(self) end
    elseif event == "UNIT_LEVEL" then
        if arg1 == self.unit then UpdateLevel(self) end
    elseif event == "PLAYER_TARGET_CHANGED" then
        if self.unit == "target" or self.unit == "targettarget" then
            UpdateAll(self)
        end
    elseif event == "UNIT_PET" then
        if self.unit == "pet" and arg1 == "player" then
            UpdateAll(self)
        end
    end
end

-- ============================================================
-- Target-of-target polling (no reliable event)
-- ============================================================

local totElapsed = 0
local function TargetTargetOnUpdate(self, dt)
    totElapsed = totElapsed + dt
    if totElapsed >= 0.25 then
        totElapsed = 0
        UpdateAll(self)
    end
end

-- ============================================================
-- Frame locking / unlocking / position reset
-- ============================================================

function ns.LockFrames()
    for _, f in ipairs(allFrames) do
        f:EnableMouse(true)
        if f.Border then
            f.Border:SetBackdropBorderColor(L.BORDER_R, L.BORDER_G, L.BORDER_B, L.BORDER_A)
        end
    end
end

function ns.UnlockFrames()
    for _, f in ipairs(allFrames) do
        f:EnableMouse(true)
        if f.Border then
            f.Border:SetBackdropBorderColor(0, 0.8, 1, 1) -- cyan highlight when unlocked
        end
    end
end

function ns.ResetPositions()
    if ns.frames then
        local db = ns.db
        ns.frames.player:ClearAllPoints()
        ns.frames.player:SetPoint("CENTER", UIParent, "CENTER", db.playerX, db.playerY)
        ns.frames.target:ClearAllPoints()
        ns.frames.target:SetPoint("CENTER", UIParent, "CENTER", db.targetX, db.targetY)
        ns.frames.tot:ClearAllPoints()
        ns.frames.tot:SetPoint("TOPLEFT", ns.frames.target, "BOTTOMRIGHT", -40, -4)
        ns.frames.pet:ClearAllPoints()
        ns.frames.pet:SetPoint("TOPLEFT", ns.frames.player, "BOTTOMLEFT", 0, -4)
    end
end

-- ============================================================
-- Initialization
-- ============================================================

local init = CreateFrame("Frame")
init:RegisterEvent("PLAYER_LOGIN")
init:SetScript("OnEvent", function()
    HideBlizzardFrames()

    local db = ns.db

    -- Player frame
    local player = CreateUnitFrame("player", L.PLAYER_WIDTH, L.PLAYER_HEIGHT)
    player:SetPoint("CENTER", UIParent, "CENTER", db.playerX, db.playerY)
    MakeDraggable(player, "player")

    -- Target frame
    local target = CreateUnitFrame("target", L.TARGET_WIDTH, L.TARGET_HEIGHT)
    target:SetPoint("CENTER", UIParent, "CENTER", db.targetX, db.targetY)
    MakeDraggable(target, "target")

    -- Target-of-target (anchored to target)
    local tot = CreateUnitFrame("targettarget", L.TOT_WIDTH, L.TOT_HEIGHT)
    tot:SetPoint("TOPLEFT", target, "BOTTOMRIGHT", -40, -4)
    tot:SetScript("OnUpdate", TargetTargetOnUpdate)
    MakeDraggable(tot, nil)

    -- Pet (anchored to player)
    local pet = CreateUnitFrame("pet", L.PET_WIDTH, L.PET_HEIGHT)
    pet:SetPoint("TOPLEFT", player, "BOTTOMLEFT", 0, -4)
    MakeDraggable(pet, nil)

    ns.frames = {
        player = player,
        target = target,
        tot    = tot,
        pet    = pet,
    }

    -- Force initial update for player
    UpdateAll(player)

    if db.locked then
        ns.LockFrames()
    else
        ns.UnlockFrames()
    end
end)
