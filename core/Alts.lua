-- @ADDON@: your characters in one place.
--  * Alt overview (/@SLASH@ alts): level, gold, professions, rested XP and where each character
--    logged out. Every character that runs the addon files itself in @ADDON@Global.chars.
--  * Profession cooldowns (Mooncloth, transmutes, Salt Shaker...) for every character, with a
--    message when one is ready, on whichever character you play.
--  * Repair warning when you enter a dungeon or raid with worn-out gear.
local _, ns = ...

local function G()
  @ADDON@Global = @ADDON@Global or {}
  @ADDON@Global.chars = @ADDON@Global.chars or {}
  return @ADDON@Global.chars
end

local function Readable(v) return not (issecretvalue and issecretvalue(v)) end

local function MyKey()
  local name = UnitName and UnitName("player")
  local realm = GetRealmName and GetRealmName() or "?"
  if not (name and Readable(name)) then return nil end
  return name .. "-" .. (Readable(realm) and realm or "?"), name, realm
end

local function Now() return time and time() or 0 end
local KnownCDName, Ready

local function Me()
  local key, name, realm = MyKey()
  if not key then return nil end
  local chars = G()
  -- Filed before the realm name was known (very early in a login): move it over.
  if realm and realm ~= "?" and chars[name .. "-?"] then
    chars[key] = chars[key] or chars[name .. "-?"]
    chars[name .. "-?"] = nil
  end
  chars[key] = chars[key] or {}
  local c = chars[key]
  c.name, c.realm = name, realm
  return c, key
end

-- ---- Snapshot of this character -------------------------------------------------------

local function Snapshot()
  local c = Me()
  if not c then return end
  local _, class = UnitClass("player")
  c.class = class
  c.level = UnitLevel and UnitLevel("player") or c.level
  local money = GetMoney and GetMoney()
  if type(money) == "number" and Readable(money) then c.money = money end
  local rested, maxXP = GetXPExhaustion and GetXPExhaustion(), UnitXPMax and UnitXPMax("player")
  c.rested = (type(rested) == "number" and Readable(rested) and type(maxXP) == "number" and maxXP > 0)
    and math.floor(rested / maxXP * 100 + 0.5) or 0
  local zone = GetRealZoneText and GetRealZoneText()
  if type(zone) == "string" and Readable(zone) and zone ~= "" then c.zone = zone end
  c.seen = Now()
  c.resting = IsResting and IsResting() or false
  local profs = {}
  for _, list in ipairs({ ns.PROFS or {}, ns.SECONDARY or {} }) do
    for _, p in ipairs(list) do
      local ok, r, m = pcall(ns.GetProfSkill, p)
      if ok and r then table.insert(profs, { p, r, m }) end
    end
  end
  c.profs = profs
end
ns.AltSnapshot = Snapshot

-- ---- Profession cooldowns -------------------------------------------------------------
-- Spells with a long cooldown (by ID, so every client language works). The profession window
-- also reports the cooldown of any recipe that has one, so WoW Forever's own ones are caught
-- the first time you open it.
local CD_SPELLS = {
  18560,                                  -- Mooncloth
  17187, 11479, 11480, 25146,             -- Transmute: Arcanite, Iron to Gold, Mithril to Truesilver, Elemental Fire
  17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, -- elemental transmutes
}
local CD_ITEMS = { 15846 } -- Salt Shaker (Refined Deeprock Salt)
-- English names, for when the game can't tell us the name yet.
local CD_NAMES = {
  [18560] = "Mooncloth", [17187] = "Transmute: Arcanite", [11479] = "Transmute: Iron to Gold",
  [11480] = "Transmute: Mithril to Truesilver", [25146] = "Transmute: Elemental Fire",
}

local function SpellName(id)
  if C_Spell and C_Spell.GetSpellName then
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and type(n) == "string" and Readable(n) then return n end
  end
  if GetSpellInfo then
    local ok, n = pcall(GetSpellInfo, id)
    if ok and type(n) == "string" and Readable(n) then return n end
  end
  return CD_NAMES[id] or "Transmute"
end

local function Known(id)
  for _, f in ipairs({ IsPlayerSpell, IsSpellKnown }) do
    if f then local ok, k = pcall(f, id); if ok and k then return true end end
  end
  return false
end

local function SpellCD(id)
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, info = pcall(C_Spell.GetSpellCooldown, id)
    if ok and type(info) == "table" and Readable(info.startTime) and Readable(info.duration) then
      return info.startTime, info.duration
    end
  end
  if GetSpellCooldown then
    local ok, s, d = pcall(GetSpellCooldown, id)
    if ok and Readable(s) and Readable(d) then return s, d end
  end
end

local function ItemCD(id)
  local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
  if not f then return end
  local ok, s, d = pcall(f, id)
  if ok and Readable(s) and Readable(d) then return s, d end
end

-- Seconds left from a (start, duration) pair of GetTime() values; only real cooldowns (> 10 min).
local function Left(s, d)
  if type(s) ~= "number" or type(d) ~= "number" or d < 600 or s <= 0 then return nil end
  local left = s + d - (GetTime and GetTime() or 0)
  return left > 0 and left or nil
end

local function SetCD(c, key, name, left)
  c.cds = c.cds or {}
  local e = c.cds[key] or {}
  e.name = name or e.name or key
  e.ready = Now() + math.floor(left)
  e.told = nil
  c.cds[key] = e
end

local function ScanCooldowns()
  local c = Me()
  if not c then return end
  c.cds = c.cds or {}
  for _, id in ipairs(CD_SPELLS) do
    if Known(id) then
      local key = "s" .. id
      local left = Left(SpellCD(id))
      if left then SetCD(c, key, SpellName(id), left)
      elseif not c.cds[key] then c.cds[key] = { name = SpellName(id) or key, ready = 0, told = true } end
    end
  end
  for _, id in ipairs(CD_ITEMS) do
    local left = Left(ItemCD(id))
    if left then
      local ok, name = pcall(ns.ItemInfo, id)
      SetCD(c, "i" .. id, ok and name or nil, left)
    end
  end
end

local CD_SET = {}
for _, id in ipairs(CD_SPELLS) do CD_SET[id] = true end

-- The key of a watched cooldown spell by its name in the client's language.
function KnownCDName(name)
  for _, id in ipairs(CD_SPELLS) do
    if SpellName(id) == name then return "s" .. id end
  end
end

-- A cooldown recipe you know that is ready now (so it's listed even before its first use).
function Ready(c, key, name)
  c.cds = c.cds or {}
  local e = c.cds[key]
  if not e then c.cds[key] = { name = name or key, ready = 0, told = true }
  elseif e.ready > Now() then e.ready = 0; e.told = true end
end

-- The open profession window: every recipe with a cooldown.
local function ScanTradeSkill()
  local c = Me()
  if not c then return end
  if GetNumTradeSkills and GetTradeSkillCooldown and GetTradeSkillInfo then
    local okN, n = pcall(GetNumTradeSkills)
    for i = 1, (okN and n or 0) do
      local ok, name, kind = pcall(GetTradeSkillInfo, i)
      if ok and name and kind ~= "header" and Readable(name) then
        local okC, left = pcall(GetTradeSkillCooldown, i)
        if okC and type(left) == "number" and Readable(left) and left > 600 then
          local key = "t" .. name
          for k, e in pairs(c.cds or {}) do if e.name == name then key = k end end -- same as a spell we watch
          SetCD(c, key, name, left)
        elseif KnownCDName(name) then
          Ready(c, KnownCDName(name), name) -- a cooldown recipe that's ready now
        end
      end
    end
  end
  -- Newer profession window (C_TradeSkillUI): every recipe with a cooldown.
  local T = C_TradeSkillUI
  if T and T.GetAllRecipeIDs and T.GetRecipeCooldown then
    local okA, ids = pcall(T.GetAllRecipeIDs)
    for _, id in ipairs(okA and type(ids) == "table" and ids or {}) do
      local okC, left = pcall(T.GetRecipeCooldown, id)
      if CD_SET[id] and not (okC and type(left) == "number" and left > 600) then
        Ready(c, "s" .. id, SpellName(id))
      end
      if okC and type(left) == "number" and Readable(left) and left > 600 then
        local okI, info = pcall(T.GetRecipeInfo, id)
        local name = okI and type(info) == "table" and info.name or SpellName(id)
        if name and Readable(name) then
          local key = "s" .. id
          for k, e in pairs(c.cds or {}) do if e.name == name then key = k end end
          SetCD(c, key, name, left)
        end
      end
    end
  end
end

ns.ScanTradeSkill = ScanTradeSkill

-- A popup in the middle of the screen: "Mooncloth is ready on Faith." with an OK button.
-- Our own frame (no Blizzard dialog), held back while you're in combat.
local popup, queue = nil, {}
local function ShowNext()
  if popup and popup:IsShown() then return end
  if InCombatLockdown and InCombatLockdown() then return end
  local msg = table.remove(queue, 1)
  if not msg then return end
  if not popup then
    popup = CreateFrame("Frame", "@ADDON@CooldownPopup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    popup:SetSize(340, 96)
    popup:SetPoint("TOP", UIParent, "TOP", 0, -180)
    popup:SetFrameStrata("DIALOG")
    popup:EnableMouse(true)
    popup:SetMovable(true)
    popup:RegisterForDrag("LeftButton")
    popup:SetScript("OnDragStart", popup.StartMoving)
    popup:SetScript("OnDragStop", popup.StopMovingOrSizing)
    if popup.SetBackdrop then
      popup:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    local icon = popup:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("TOPLEFT", 16, -16)
    icon:SetTexture("Interface\\Icons\\INV_Fabric_Moonrag_01")
    popup.icon = icon
    local text = popup:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
    text:SetPoint("RIGHT", -16, 0)
    text:SetJustifyH("LEFT")
    popup.text = text
    local ok = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
    ok:SetSize(90, 22)
    ok:SetPoint("BOTTOM", 0, 14)
    ok:SetText(OKAY or "OK")
    ok:SetScript("OnClick", function() popup:Hide(); ShowNext() end)
  end
  popup.text:SetText(msg.text)
  popup.icon:SetTexture(msg.icon or "Interface\\Icons\\INV_Fabric_Moonrag_01")
  popup:Show()
  PlaySound(SOUNDKIT and SOUNDKIT.READY_CHECK or 8960)
end
ns.ShowCooldownPopup = ShowNext

-- "Mooncloth is ready on Faith." once per cooldown, on any character: chat, and a popup.
local function TellReady()
  if ns.db and ns.db.cdOff then return end
  local now = Now()
  for _, c in pairs(G()) do
    for key, e in pairs(c.cds or {}) do
      if not e.told and e.ready > 0 and e.ready <= now then
        e.told = true
        local msg = ns.T("CD_READY", e.name or "?", c.name or "?")
        ns.Print(msg)
        if not (ns.db and ns.db.cdPopupOff) then
          local icon
          local id = tonumber(key:match("^s(%d+)$"))
          if id and C_Spell and C_Spell.GetSpellTexture then
            local ok, t = pcall(C_Spell.GetSpellTexture, id)
            if ok and Readable(t) then icon = t end
          end
          table.insert(queue, { text = msg, icon = icon })
        end
      end
    end
  end
  ShowNext()
end
ns.TellCooldownsReady = TellReady

-- ---- Repair warning --------------------------------------------------------------------

local lastInstanceWarn
local function LowestDurability()
  local low
  for slot = 1, 18 do
    local ok, cur, max = pcall(GetInventoryItemDurability, slot)
    if ok and type(cur) == "number" and type(max) == "number" and max > 0 and Readable(cur) then
      local p = cur / max * 100
      if not low or p < low then low = p end
    end
  end
  return low
end
ns.LowestDurability = LowestDurability

local function CheckRepair()
  if ns.db and ns.db.repairWarnOff then return end
  local ok, inside, kind = pcall(IsInInstance)
  if not (ok and inside and (kind == "party" or kind == "raid")) then lastInstanceWarn = nil; return end
  local id = GetInstanceInfo and select(8, GetInstanceInfo()) or kind
  if lastInstanceWarn == id then return end
  lastInstanceWarn = id
  local low = LowestDurability()
  if low and low < 30 then
    local msg = ns.T("REPAIR_WARN", math.floor(low))
    ns.Print(msg)
    if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(msg, 1, 0.3, 0.3) end
    PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
  end
end
ns.CheckRepair = CheckRepair

-- ---- The window ------------------------------------------------------------------------

local win
local CLASS_COLOR = RAID_CLASS_COLORS

local function Ago(t)
  if not t or t == 0 then return "?" end
  local d = Now() - t
  if d < 3600 then return ns.T("ALT_MIN", math.max(1, math.floor(d / 60))) end
  if d < 86400 then return ns.T("ALT_HOURS", math.floor(d / 3600)) end
  return ns.T("ALT_DAYS", math.floor(d / 86400))
end

local function Until(t)
  local d = t - Now()
  if d <= 0 then return "|cff60ff60" .. ns.T("CD_NOW") .. "|r" end
  if d < 3600 then return ns.T("CD_IN_MIN", math.max(1, math.floor(d / 60))) end
  if d < 86400 then return ns.T("CD_IN_HOURS", math.floor(d / 3600), math.floor(d % 3600 / 60)) end
  return ns.T("CD_IN_DAYS", math.floor(d / 86400), math.floor(d % 86400 / 3600))
end

function ns.AltRows()
  local out = { { head = ns.T("ALT_TITLE") } }
  local list, total = {}, 0
  for key, c in pairs(G()) do table.insert(list, { key = key, c = c }) end
  table.sort(list, function(a, b)
    if (a.c.level or 0) ~= (b.c.level or 0) then return (a.c.level or 0) > (b.c.level or 0) end
    return a.key < b.key
  end)
  local myKey = MyKey()
  for _, e in ipairs(list) do
    local c = e.c
    total = total + (c.money or 0)
    local col = c.class and CLASS_COLOR and CLASS_COLOR[c.class]
    local hex = col and string.format("%02x%02x%02x", col.r * 255, col.g * 255, col.b * 255) or "ffffff"
    local title = string.format("|cff%s%s|r  |cffaaaaaa%s %s|r  |cffffd100%s|r", hex, c.name or e.key,
      ns.T("ALT_LVL"), tostring(c.level or "?"), ns.Money(c.money))
    if e.key == myKey then title = title .. "  |cff60ff60" .. ns.T("ALT_YOU") .. "|r" end
    table.insert(out, { text = title, tip = e.key ~= myKey and ns.T("ALT_FORGET_TIP") or nil,
      rclick = e.key ~= myKey and function() G()[e.key] = nil; ns.RefreshAlts() end or nil })
    local info = {}
    if c.rested and c.rested > 0 then table.insert(info, ns.T("ALT_RESTED", c.rested)) end
    if c.zone then table.insert(info, c.zone .. (e.key == myKey and "" or (" · " .. Ago(c.seen)))) end
    if #info > 0 then table.insert(out, { indent = 14, text = "|cffcccccc" .. table.concat(info, "  ·  ") .. "|r" }) end
    local profs = {}
    for _, p in ipairs(c.profs or {}) do
      table.insert(profs, string.format("%s %d%s", ns.LocalizeNames and ns.LocalizeNames(p[1]) or p[1], p[2], p[3] and ("/" .. p[3]) or ""))
    end
    if #profs > 0 then table.insert(out, { indent = 14, text = "|cffaaaaaa" .. table.concat(profs, ", ") .. "|r" }) end
    local cds = {}
    for _, cd in pairs(c.cds or {}) do table.insert(cds, cd) end
    table.sort(cds, function(a, b) return (a.ready or 0) < (b.ready or 0) end)
    for _, cd in ipairs(cds) do
      table.insert(out, { indent = 14, text = "|cffffd100" .. (cd.name or "?") .. ":|r " .. Until(cd.ready or 0) })
    end
  end
  table.insert(out, { gap = 4 })
  table.insert(out, { text = ns.T("ALT_TOTAL", ns.Money(total)) })
  return out
end

function ns.RefreshAlts()
  if not (win and win:IsShown()) then return end
  local out = ns.AltRows()
  local plain = {}
  for _, r in ipairs(out) do if r.text or r.head then table.insert(plain, r.text or r.head) end end
  win.text:SetText(table.concat(plain, "\n"))
  win.render(out)
end

-- One line in the plan window: every character's profession cooldowns, ready ones first.
local function CooldownLine()
  if ns.db and ns.db.cdOff then return nil end
  local list = {}
  for _, c in pairs(G()) do
    for _, e in pairs(c.cds or {}) do table.insert(list, { c = c, e = e }) end
  end
  if #list == 0 then return nil end
  table.sort(list, function(a, b) return (a.e.ready or 0) < (b.e.ready or 0) end)
  local parts = {}
  for i = 1, math.min(3, #list) do
    local x = list[i]
    table.insert(parts, string.format("%s (%s) %s", x.e.name or "?", x.c.name or "?", Until(x.e.ready or 0)))
  end
  if #list > 3 then table.insert(parts, "+" .. (#list - 3)) end
  return { text = "|cffffd100" .. ns.T("CD_LINE") .. "|r " .. table.concat(parts, " · "),
    icon = "Interface\\Icons\\INV_Fabric_Moonrag_01", tip = ns.T("CD_LINE_TIP"),
    click = function() ns.RunCommand("alts", "") end }
end

ns.RegisterModule(function()
  win = ns.MakeWindow("@ADDON@AltsFrame", 340, "altsPos", { "CENTER", "CENTER", 0, 80 })
  ns.UseRows(win, function() ns.RefreshAlts() end)
  win.closeButton:SetScript("OnClick", function() win:Hide() end)
  ns.altsWindow = win
  if ns.AddStatusProvider then ns.AddStatusProvider(CooldownLine) end
  ns.windows = ns.windows or {}
  table.insert(ns.windows, win)
  win:Hide()

  local ev = CreateFrame("Frame")
  for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "PLAYER_MONEY", "PLAYER_LEVEL_UP",
    "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING", "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW",
    "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN",
    "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_REGEN_ENABLED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, unit)
    if event == "UNIT_SPELLCAST_SUCCEEDED" and unit ~= "player" then return end
    if event == "PLAYER_LOGOUT" then pcall(Snapshot); return end
    if event == "PLAYER_REGEN_ENABLED" then pcall(ShowNext); return end
    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE" then
      ns.Debounce("altsTrade", 0.5, ScanTradeSkill)
    end
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
      ns.Debounce("repairWarn", 2, CheckRepair)
    end
    ns.Debounce("alts", 1, function()
      Snapshot()
      ScanCooldowns()
      TellReady()
      ns.RefreshAlts()
    end)
  end)
  -- Cooldowns that run out while you play: check once a minute.
  if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(60, function() pcall(TellReady); pcall(ns.RefreshAlts) end)
  end
end)

ns.RegisterCommand("alts", true, function(rest)
  rest = rest and rest:lower() or ""
  local forget = rest:match("^forget%s+(.+)$") or rest:match("^remove%s+(.+)$")
  if forget then
    for key, c in pairs(G()) do
      if (c.name or ""):lower() == forget or key:lower() == forget then G()[key] = nil; ns.Print(ns.T("ALT_FORGOT", c.name or key)) end
    end
    ns.RefreshAlts()
    return
  end
  if win:IsShown() then win:Hide() else Snapshot(); ScanCooldowns(); win:Show(); ns.RefreshAlts() end
end)

ns.RegisterCommand("cooldowns", false, function()
  ns.db.cdOff = not ns.db.cdOff or nil
  ns.Print(ns.db.cdOff and ns.T("CD_OFF") or ns.T("CD_ON"))
end)

ns.RegisterCommand("cdpopup", false, function()
  ns.db.cdPopupOff = not ns.db.cdPopupOff or nil
  ns.Print(ns.db.cdPopupOff and ns.T("CD_POPUP_OFF") or ns.T("CD_POPUP_ON"))
end)

ns.RegisterCommand("repairwarn", false, function()
  ns.db.repairWarnOff = not ns.db.repairWarnOff or nil
  ns.Print(ns.db.repairWarnOff and ns.T("REPAIR_OFF") or ns.T("REPAIR_ON"))
end)
