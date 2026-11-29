-- @ADDON@: Fingers of Frost icon. While the proc is up, its icon sits on your screen (with the
-- charges left and the seconds left when the game tells us), and a short ping plays when it
-- lands. Works without a target. Moves and resizes with "Unlock UI" like the range icon.
local _, ns = ...

local FOF = "Fingers of Frost"
local FALLBACK_ICON = "Interface\\Icons\\Ability_Mage_WintersGrasp"
local f, icon, count, timer, glow
local acc, had = 0, false
local lastUnlocked

local function Secret(v) return issecretvalue and issecretvalue(v) or false end

-- The proc as aura data, or nil. Three ways, as the game hides more in combat:
-- 1. by name (often refused in combat), 2. by spell ID (the ID the addon saw out of combat,
-- or the known Fingers of Frost proc IDs), 3. the aura list (names hidden in combat).
local KNOWN_IDS = { 44544, 74396, 400670, 400647, 83074 }
local function ByName()
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", ns.Loc(FOF), "HELPFUL")
    if ok and a then return a end
  end
end
local function ByID()
  local fn = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
  if not fn then return nil end
  local ids = {}
  if ns.db.fofSpellId then ids[1] = ns.db.fofSpellId end
  for _, id in ipairs(KNOWN_IDS) do if id ~= ns.db.fofSpellId then ids[#ids + 1] = id end end
  for _, id in ipairs(ids) do
    local ok, a = pcall(fn, id)
    if ok and a then return a, id end
  end
end
local function ByList()
  local found
  ns.ForEachAura("player", "HELPFUL", function(n, id)
    if n == FOF then
      found = {}
      if type(id) == "number" and not Secret(id) and id > 0 then ns.db.fofSpellId = id end
      return true
    end
  end)
  return found
end
-- 4. In combat the game can hide the buff completely; then the proc glow on Ice Lance (the
-- game lights it up for Fingers of Frost) is the sign: from the glow events, or by asking.
local glowing -- true/false from the events, nil when we don't know
local function LanceId()
  local id
  pcall(function()
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(ns.Loc("Ice Lance"))
    id = info and info.spellID
    if not id and GetSpellInfo then id = select(7, GetSpellInfo(ns.Loc("Ice Lance"))) end
  end)
  if id and Secret(id) then return nil end
  return id
end
local function LanceGlow()
  local id = LanceId()
  if not id then return nil end
  local ov = rawget(_G, "C_SpellActivationOverlay")
  local fn = (ov and ov.IsSpellOverlayed) or rawget(_G, "IsSpellOverlayed")
  if fn then
    local ok, r = pcall(fn, id)
    if ok and r ~= nil then
      if Secret(r) then return r, true end
      return r and true or false
    end
  end
  return glowing
end
ns.FoFGlow = LanceGlow

-- 5. The game's own aura messages: UNIT_AURA tells what was added and removed, and the
-- combat log tells when an aura lands on you; either may still say it in combat.
local fromEvents -- { instance = id, expires = time } while the proc is up, as the messages say
local evStats = { unitAura = 0, added = 0, readable = 0, cleu = 0, cleuFoF = 0 }
local recentIds = {}
local function IsFoFId(id)
  if type(id) ~= "number" or Secret(id) then return false end
  if id == ns.db.fofSpellId then return true end
  for _, k in ipairs(KNOWN_IDS) do if k == id then return true end end
  return false
end
local function OnUnitAura(info)
  evStats.unitAura = evStats.unitAura + 1
  if type(info) ~= "table" then return end
  for _, a in ipairs(info.addedAuras or {}) do
    evStats.added = evStats.added + 1
    local id = a.spellId
    if type(id) == "number" and not Secret(id) then
      evStats.readable = evStats.readable + 1
      -- Remember the latest ones, with the name when the game gives it, for /fofdebug.
      local n = a.name
      if n == nil or Secret(n) then n = "?" end
      table.insert(recentIds, 1, id .. "=" .. tostring(n))
      if #recentIds > 8 then table.remove(recentIds) end
      if IsFoFId(id) then
        local inst = a.auraInstanceID
        fromEvents = { instance = (not Secret(inst)) and inst or nil, expires = GetTime() + 15 }
      end
    end
  end
  if fromEvents and fromEvents.instance then
    for _, inst in ipairs(info.removedAuraInstanceIDs or {}) do
      if not Secret(inst) and inst == fromEvents.instance then fromEvents = nil break end
    end
  end
end
local function OnCombatLog()
  evStats.cleu = evStats.cleu + 1
  local ok, _, sub, _, _, _, _, _, destGUID, _, _, _, spellId = pcall(CombatLogGetCurrentEventInfo)
  if not ok or Secret(destGUID) or destGUID ~= UnitGUID("player") or not IsFoFId(spellId) then return end
  evStats.cleuFoF = evStats.cleuFoF + 1
  if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH" or sub == "SPELL_AURA_APPLIED_DOSE" then
    fromEvents = { expires = GetTime() + 15 }
  elseif sub == "SPELL_AURA_REMOVED" then
    fromEvents = nil
  end
end
local function FromEvents()
  if fromEvents and GetTime() < fromEvents.expires then return {} end
  fromEvents = nil
end

local function Aura()
  local a = ByName()
  if a then
    local id = a.spellId
    if type(id) == "number" and not Secret(id) and id > 0 then ns.db.fofSpellId = id end
    return a
  end
  a = ByID() or ByList()
  if a then return a end
  -- Out of combat the lookups above are the truth; the messages only fill in during a fight.
  if UnitAffectingCombat and UnitAffectingCombat("player") then return FromEvents() end
  fromEvents = nil
end
ns.FoFAura = Aura

local function Ping()
  if ns.db.fofSoundOff then return end
  local kit = rawget(_G, "SOUNDKIT")
  pcall(PlaySound, (kit and kit.ALARM_CLOCK_WARNING_3) or 12867)
end

local function Show(a, preview)
  local tex = a and not Secret(a.icon) and a.icon or FALLBACK_ICON
  icon:SetTexture(tex)
  local n = a and a.applications
  if n and not Secret(n) and n > 1 then count:SetText(tostring(n)) else count:SetText(preview and "2" or "") end
  local exp = a and a.expirationTime
  if exp and not Secret(exp) and exp > 0 then
    local left = exp - GetTime()
    timer:SetText(left > 0 and string.format("%d", math.ceil(left)) or "")
  else
    timer:SetText("")
  end
  f:Show()
end

local function Update()
  local unlocked = ns.db.shatterUnlocked and true or false
  if unlocked ~= lastUnlocked then
    lastUnlocked = unlocked
    f:EnableMouse(unlocked); f:EnableMouseWheel(unlocked)
  end
  if ns.db.fofOff then f:Hide(); had = false; return end
  local a = Aura()
  f:SetAlpha(1)
  if not a then
    local g, secret = LanceGlow()
    if secret then
      -- The game hides the answer; let it set the icon's alpha itself.
      if f.SetAlphaFromBoolean then
        Show(nil)
        f:SetAlphaFromBoolean(g, 1, 0)
        return
      end
    elseif g then
      a = {}
    end
  end
  if a then
    if not had then Ping(); glow.t = 0 end
    had = true
    Show(a)
  else
    had = false
    if unlocked then Show(nil, true) else f:Hide() end
  end
end
ns.FoFUpdate = function() if f then Update() end end

local function Create()
  f = CreateFrame("Frame", "@ADDON@FoFFrame", UIParent)
  f:SetSize(52, 52)
  local p = ns.db.fofPos
  if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER", UIParent, "CENTER", 0, 140) end
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    ns.db.fofPos = { point, relPoint, x, y }
  end)
  f:SetScale(ns.db.fofScale or 1)
  f:SetScript("OnMouseWheel", function(self, delta)
    if not ns.db.shatterUnlocked then return end
    local s = math.max(0.5, math.min(2.5, self:GetScale() + delta * 0.1))
    self:SetScale(s)
    ns.db.fofScale = s
  end)
  f:EnableMouse(false); f:EnableMouseWheel(false)

  local border = f:CreateTexture(nil, "BACKGROUND")
  border:SetPoint("TOPLEFT", -3, 3); border:SetPoint("BOTTOMRIGHT", 3, -3)
  border:SetColorTexture(0.35, 0.8, 1, 1)
  icon = f:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  count = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
  count:SetPoint("BOTTOMRIGHT", -2, 2)
  timer = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  timer:SetPoint("TOP", f, "BOTTOM", 0, -3)
  timer:SetTextColor(0.7, 0.9, 1)
  -- A quick bright flash when the proc lands.
  glow = f:CreateTexture(nil, "OVERLAY")
  glow:SetPoint("TOPLEFT", -10, 10); glow:SetPoint("BOTTOMRIGHT", 10, -10)
  glow:SetColorTexture(0.6, 0.9, 1, 0)
  glow.t = 1
  f:Hide()

  local ev = CreateFrame("Frame")
  pcall(ev.RegisterEvent, ev, "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
  pcall(ev.RegisterEvent, ev, "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
  pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")
  pcall(ev.RegisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
  ev:SetScript("OnEvent", function(_, event, spellID, info)
    if event == "UNIT_AURA" then pcall(OnUnitAura, info) return end
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then pcall(OnCombatLog) return end
    if Secret(spellID) then return end
    if spellID and spellID == LanceId() then glowing = (event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW") end
  end)

  local ticker = CreateFrame("Frame")
  ticker:SetScript("OnUpdate", function(_, elapsed)
    if glow.t < 0.6 then
      glow.t = glow.t + elapsed
      glow:SetColorTexture(0.6, 0.9, 1, math.max(0, 0.6 - glow.t))
    end
    acc = acc + elapsed
    if acc < 0.1 then return end
    acc = 0
    local ok, err = pcall(Update)
    if not ok and not ns.fofErrorShown then
      ns.fofErrorShown = true
      ns.Print("fof: " .. tostring(err))
    end
  end)
end

ns.RegisterModule(Create)

ns.RegisterCommand("fof", true, function()
  ns.db.fofOff = not ns.db.fofOff
  ns.Print(ns.db.fofOff and ns.T("FOF_OFF") or ns.T("FOF_ON"))
end)
ns.RegisterCommand("fofsound", false, function()
  ns.db.fofSoundOff = not ns.db.fofSoundOff
  ns.Print(ns.db.fofSoundOff and ns.T("FOF_SOUND_OFF") or ns.T("FOF_SOUND_ON"))
end)

-- What the game tells us, for working out why the icon doesn't show (run it with the proc up).
ns.RegisterCommand("fofdebug", false, function()
  local function Desc(a)
    if not a then return "nil" end
    local function v(x) if x == nil then return "nil" end if Secret(x) then return "secret" end return tostring(x) end
    return "name " .. v(a.name) .. " id " .. v(a.spellId) .. " stacks " .. v(a.applications)
  end
  local inCombat = UnitAffectingCombat and UnitAffectingCombat("player")
  local a2, id2 = ByID()
  ns.Print("fofdebug: combat " .. tostring(inCombat) .. ", saved id " .. tostring(ns.db.fofSpellId))
  ns.Print("  by name: " .. Desc(ByName()))
  ns.Print("  by id: " .. Desc(a2) .. (id2 and (" (asked " .. id2 .. ")") or "") ..
    ", function " .. tostring(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID ~= nil))
  local names = {}
  for i = 1, 40 do
    local ok, a = pcall(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex or function() end, "player", i, "HELPFUL")
    if not ok or not a then break end
    local n = a.name
    names[#names + 1] = (Secret(n) and "secret" or tostring(n)) .. ":" .. (Secret(a.spellId) and "secret" or tostring(a.spellId))
  end
  local g, sec = LanceGlow()
  ns.Print("  Ice Lance " .. tostring(LanceId()) .. " glows: " .. (sec and "secret" or tostring(g)) ..
    ", glow events said " .. tostring(glowing) .. ", alpha by game " .. tostring(f and f.SetAlphaFromBoolean ~= nil))
  ns.Print(string.format("  messages: UNIT_AURA %d (added %d, readable id %d), combat log %d (Fingers of Frost %d), up now %s",
    evStats.unitAura, evStats.added, evStats.readable, evStats.cleu, evStats.cleuFoF, tostring(FromEvents() ~= nil)))
  ns.Print("  latest added: " .. (#recentIds > 0 and table.concat(recentIds, ", ") or "none"))
  ns.Print("  list: " .. (#names > 0 and table.concat(names, ", ") or "empty"))
end)
