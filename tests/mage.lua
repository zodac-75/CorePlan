-- Minimal WoW API-simulering för att köra MagePlan utanför spelet.
local ADDON_DIR = arg[1]
local MODE = arg[2] or "classic"
if arg[3] then MagePlanGlobal = { lang = arg[3] } end   -- "classic" = gamla API:er, "modern" = C_* API:er

local chat = {}
local errors = {}
local missingGlobals = {}

-------------------------------------------------------------------------------
-- Generiskt widget-objekt
-------------------------------------------------------------------------------
local Widget = {}
local allFrames = {}
local function newWidget(kind, name)
  local w = { __kind = kind, __shown = true, __scripts = {}, __events = {}, __text = "", __name = name }
  setmetatable(w, Widget)
  table.insert(allFrames, w)
  if name then _G[name] = w end
  return w
end
local methods = {}
Widget.__index = function(t, k)
  if methods[k] then return methods[k] end
  if type(k) == "string" and k:match("^%u") and not k:match("^MagePlan") then return function() return nil end end -- okända metoder gör inget
  return nil
end
function methods:Show() self.__shown = true; if self.__scripts.OnShow then self.__scripts.OnShow(self) end end
function methods:Hide() self.__shown = false end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:IsShown() return self.__shown end
function methods:IsVisible() return self.__shown end
function methods:SetScript(k, fn) self.__scripts[k] = fn end
function methods:GetScript(k) return self.__scripts[k] end
function methods:HookScript(k, fn)
  local old = self.__scripts[k]
  self.__scripts[k] = function(...) if old then old(...) end fn(...) end
end
function methods:RegisterEvent(e) self.__events[e] = true end
function methods:RegisterUnitEvent(e) self.__events[e] = true end
function methods:SetTexture(t)
  -- WoW shows nothing for a texture that isn't a path or file ID.
  if t ~= nil and type(t) ~= "string" and type(t) ~= "number" then
    table.insert(errors, "SetTexture fick " .. type(t) .. " i stället för en sökväg")
  end
  rawset(self, "__tex", t)
end
function methods:GetTexture() return rawget(self, "__tex") end
function methods:UnregisterEvent(e) self.__events[e] = nil end
function methods:SetText(t) self.__text = t or "" end
function methods:SetAlpha(a) self.__alpha = a end
function methods:SetAttribute(k, v) self.__attrs = self.__attrs or {}; self.__attrs[k] = v end
function methods:GetAttribute(k) return self.__attrs and self.__attrs[k] end
function methods:GetAlpha() return self.__alpha or 1 end
function methods:GetText() return self.__text end
function methods:GetStringHeight() local _, n = (self.__text or ""):gsub("\n", ""); return (n + 1) * 12 end
function methods:GetWidth() return self.__w or 31 end
function methods:GetHeight() return self.__h or 31 end
function methods:SetWidth(w) self.__w = w end
function methods:SetHeight(h) self.__h = h end
function methods:SetSize(w, h) self.__w, self.__h = w, h end
function methods:GetPoint() return "CENTER", nil, "CENTER", 10, 20 end
function methods:GetCenter() return 500, 500 end
function methods:GetEffectiveScale() return 1 end
function methods:GetFrameLevel() return 5 end
function methods:IsMouseOver() return false end
function methods:CreateTexture() return newWidget("Texture") end
function methods:CreateFontString() return newWidget("FontString") end
function methods:CreateAnimationGroup() return newWidget("AnimationGroup") end
function methods:CreateAnimation() return newWidget("Animation") end
function methods:GetItem() return self.__itemName, self.__itemLink end
function methods:AddLine(t) self.__lines = self.__lines or {}; table.insert(self.__lines, t) end
function methods:GetName() return self.__name end
function methods:SetScale(v) self.__scale = v end
function methods:GetScale() return self.__scale or 1 end
function methods:SetFontObject(o) if o == nil then error("SetFontObject(nil)") end self.__font = o end
function methods:SetWidth(w) self.__w = w; if self.__scripts.OnSizeChanged then self.__scripts.OnSizeChanged(self, w, self.__h) end end

function CreateFrame(kind, name, parent, template)
  local w = newWidget(kind, name); rawset(w, "__parent", parent); return w
end

UIParent = newWidget("Frame", "UIParent")
Minimap = newWidget("Frame", "Minimap"); Minimap.__w = 140
GameTooltip = newWidget("GameTooltip", "GameTooltip")
rawset(GameTooltip, "SetQuestItem", function() end)
ItemRefTooltip = newWidget("GameTooltip", "ItemRefTooltip")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) table.insert(chat, m) end }
UISpecialFrames = {}
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
SOUNDKIT = { RAID_WARNING = 8959 }
SlashCmdList = {}
unpack = table.unpack
GameFontHighlightSmall, GameFontHighlight, GameFontHighlightLarge, GameFontDisableSmall = {}, {}, {}, {}
function IsControlKeyDown() return true end

-------------------------------------------------------------------------------
-- Spel-state
-------------------------------------------------------------------------------
local now = 1000
function GetTime() return now end
local timers = {}
C_Timer = { After = function(d, fn) table.insert(timers, { t = now + d, fn = fn }) end }
local function runTimers(upTo)
  local again = true
  while again do
    again = false
    for i, t in ipairs(timers) do
      if t.t <= upTo then
        table.remove(timers, i)
        local ok, err = pcall(t.fn)
        if not ok then table.insert(errors, "timer: " .. tostring(err)) end
        again = true
        break
      end
    end
  end
end

function UnitClass() return "Mage", "MAGE" end
local playerLevel = 25
function UnitLevel() return playerLevel end
function UnitExists(u) return u == "target" or u == "player" end
function UnitCanAttack() return true end
function UnitIsDead() return false end
function UnitAffectingCombat() return true end
function InCombatLockdown() return false end
function UnitCharacterPoints() return 2 end
function PlaySound() end
function hooksecurefunc(name, fn, fn2)
  if type(name) == "string" then
    local old = _G[name]
    _G[name] = function(...) local r = { old and old(...) } fn(...) return table.unpack(r) end
  elseif type(name) == "table" and type(fn) == "string" then
    local t, m, hook = name, fn, fn2
    local old = t[m]
    rawset(t, m, function(...) local r = { old and old(...) } hook(...) return table.unpack(r) end)
  end
end
function RollOnLoot() end
function GetCursorPosition() return 600, 450 end
function DoEmote() end
function GetItemIcon(id) return 134400 + (id or 0) end
function GetSpellTexture(n) if type(n) == "string" and (n:find("^Holy Light") or n == "Frostbolt" or n == "Fire Blast" or n == "Devotion Aura" or n == "Righteous Fury" or n == "Battle Shout" or n == "Lightning Shield") then return 135920 end end
function UnitIsPlayer(u) return u == "target" or u == "player" end
function UnitIsUnit(a, b) return a == b end
UnitName = UnitName or function(u) if u == "target" then return "Kissy", nil end return "Me", nil end
SIM_ADDONMSG = {}
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end,
  SendAddonMessage = function(p, m, c, t) table.insert(SIM_ADDONMSG, p .. ":" .. m .. ">" .. tostring(t)) end }

-- Spells: namn -> {id, rank}
local spells = {
  Frostbolt = { 7322, 4 }, ["Frost Nova"] = { 865, 2 }, Blizzard = { 10, 1 }, ["Ice Lance"] = { 99001, 1 },
  ["Arcane Intellect"] = { 1460, 2 }, ["Frost Armor"] = { 7300, 2 }, ["Conjure Water"] = { 5505, 3 },
  ["Arcane Explosion"] = { 8437, 2 }, ["Fire Blast"] = { 2138, 3 }, Blink = { 1953, 1 },
  Polymorph = { 12824, 2 }, Counterspell = { 2139, 1 },
}
local byId = {}
for n, d in pairs(spells) do byId[d[1]] = n end
byId[116] = "Frostbolt" -- rank 1, ligger på knapp 1
local spellRank = { [116] = 1 }
for n, d in pairs(spells) do spellRank[d[1]] = d[2] end

local function spellLookup(s)
  if type(s) == "number" then
    local n = byId[s]
    if n then return n, s end
    return nil
  end
  local d = spells[s]
  if d then return s, d[1] end
end

if MODE == "modern" then
  C_Spell = {
    GetSpellInfo = function(s) local n, id = spellLookup(s); if n then return { name = n, spellID = id } end end,
    GetSpellCooldown = function(s) if s == "Ice Lance" then return { startTime = now - 2, duration = 8 } end return { startTime = 0, duration = 0 } end,
  }
  C_Item = {
    GetItemInfo = function(i) return GetItemInfoMock(i) end,
    GetItemCount = function(id) return GetItemCountMock(id) end,
  }
  C_UnitAuras = {
    GetAuraDataByIndex = function(u, i, f)
      local list = (u == "target" and f == "HARMFUL") and { "Frost Nova" } or (u == "player" and f == "HELPFUL") and { "Arcane Intellect" } or {}
      if list[i] then return { name = list[i], spellId = 1 } end
    end,
  }
  BackdropTemplateMixin = {}
  local postCalls = {}
  TooltipPostCall = function(tt) for _, fn in ipairs(postCalls) do fn(tt) end end
  TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) table.insert(postCalls, fn) end }
  Enum = { TooltipDataType = { Item = 0 } }
else
  function GetSpellInfo(s) local n, id = spellLookup(s); if n then return n, nil, 0, 0, 0, 0, id end end
  function GetSpellCooldown(s) if s == "Ice Lance" then return 0, 0 end return 0, 0 end
  function UnitAura(u, i, f)
    local list = (u == "target" and f == "HARMFUL") and { "Frostbite" } or (u == "player" and f == "HELPFUL") and { "Fingers of Frost" } or {}
    if list[i] then return list[i], 0, 1, nil, 10, now + 5, "player", false, false, 1 end
  end
end
function GetSpellSubtext(id) local r = spellRank[id]; return r and ("Rank " .. r) or "" end

-- Action bars: knapp 1 = Frostbolt rank 1, knapp 2 = Frost Nova, knapp 3 = Blizzard
local actions = { [1] = 116, [2] = 865, [3] = 10, [4] = 1460 }
-- Macros on buttons 5-7: one with an old rank, one without rank, one with conditions.
local macroSlots = { [5] = 1, [6] = 2, [7] = 3 }
local macros = {
  [1] = { "Bolt1", "#showtooltip\n/cast Arcane Explosion(Rank 1)" },
  [2] = { "Blast", "/cast Fire Blast" },
  [3] = { "Sheep", "/cast [@focus,exists,harm] Polymorph; [harm] !Polymorph" },
}
function GetActionInfo(slot)
  local id = actions[slot]; if id then return "spell", id end
  if macroSlots[slot] then return "macro", macroSlots[slot] end
end
function GetMacroInfo(i) local m = macros[i]; if m then return m[1], 134400, m[2] end end

-- Talents
local talents = {
  [3] = {
    { "Improved Frostbolt", 1, 5, 5 }, { "Frostbite", 2, 2, 3 }, { "Ice Shards", 2, 3, 5 },
    { "Ice Lance", 3, 1, 1 }, { "Frost Channeling", 3, 0, 3 }, { "Shatter", 5, 0, 3 },
  },
  [1] = { { "Missile Barrage", 1, 0, 2 } }, [2] = { { "Improved Fire Blast", 1, 0, 3 } },
}
function GetNumTalentTabs() return 3 end
function GetNumTalents(tab) return #talents[tab] end
function GetTalentInfo(tab, i) local t = talents[tab][i]; return t[1], "icon", t[2], 1, t[3], t[4] end

-- Yrken
local skills = { { "Professions", true }, { "Tailoring", false, 87, 150 }, { "Enchanting", false, 140, 150 } }
function GetNumSkillLines() return #skills end
function GetSkillLineInfo(i) local s = skills[i]; return s[1], s[2], false, s[3] or 0, 0, 0, s[4] or 0 end

-- Items
local items = {
  [2997] = { "Bolt of Woolen Cloth", 1, 15, "", 25, 2, 7, 0 },
  [2592] = { "Wool Cloth", 1, 15, "", 33, 7, 5, 0 },
  [2321] = { "Fine Thread", 1, 10, "", 25, 7, 5, 0 },
  [4340] = { "Gray Dye", 1, 10, "", 6, 7, 5, 0 },
  [10940] = { "Strange Dust", 1, 10, "", 0, 7, 12, 0 },
  [10938] = { "Lesser Magic Essence", 1, 10, "", 0, 7, 12, 0 },
  [11083] = { "Soul Dust", 1, 30, "", 0, 7, 12, 0 },
  [5000] = { "Feral Leggings", 2, 24, "INVTYPE_LEGS", 820, 4, 2, 2 },        -- grön, ilvl 24
  [5001] = { "Soulbound Robe", 3, 28, "INVTYPE_CHEST", 1500, 4, 1, 1 },     -- blå, BoP, ilvl 28
  [5002] = { "Gray Junk", 0, 10, "INVTYPE_HEAD", 50, 4, 1, 0 },
  [6000] = { "Silky Robe", 2, 22, "INVTYPE_CHEST", 400, 4, 1, 2, 1, 20 },
  [6001] = { "Old Robe", 1, 12, "INVTYPE_CHEST", 50, 4, 1, 0, 1, 10 },
  [6002] = { "Leather Vest", 2, 22, "INVTYPE_CHEST", 400, 4, 1, 2, 2, 20 },
  [6003] = { "Future Gloves", 2, 30, "INVTYPE_HAND", 400, 4, 1, 2, 1, 30 },
  [6020] = { "Shilly Mitts", 2, 25, "INVTYPE_HAND", 400, 4, 1, 1, 1, 1 },
  [6021] = { "Elder's Gloves of the Sorcerer", 2, 27, "INVTYPE_HAND", 400, 4, 1, 2, 1, 1 },
  -- Deadmines loot for the loot list: cloth a mage can wear, and plate it can't.
  [1929] = { "Silk-threaded Trousers", 2, 20, "INVTYPE_LEGS", 400, 4, 1, 1, 1, 13 },
  [5193] = { "Cape of the Brotherhood", 3, 24, "INVTYPE_CLOAK", 500, 4, 1, 1, 1, 19 },
  [1930] = { "Test Plate Legs", 2, 20, "INVTYPE_LEGS", 400, 4, 1, 1, 4, 13 },
}
function GetItemInfoMock(item)
  local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
  local d = id and items[id]
  if not d then return nil end
  -- name, link, quality, ilvl, minLevel, type, subType, stack, equipLoc, tex, sellPrice, classID, subclassID, bindType
  return d[1], "|Hitem:" .. id .. "|h[" .. d[1] .. "]|h", d[2], d[3], d[10] or 1, "x", "y", 1, d[4], 0, d[5], d[6], d[9] or 1, d[8], 0, d[11]
end
local counts = { [8077] = 6, [2997] = 3, [2592] = 20, [2321] = 4, [10940] = 12, [2589] = 0, [4306] = 40 }
function GetItemCountMock(id) return counts[id] or 0 end
if MODE ~= "modern" then
  GetItemInfo = GetItemInfoMock
  GetItemCount = GetItemCountMock
end

TOOLTIP_TEXT = {
  [6000] = { "Silky Robe", "+5 Intellect", "+2 Spirit", "Equip: Increases damage done by Frost spells and effects by up to 9.", "(2) Set: Increases damage and healing done by magical spells and effects by up to 20." },
  [6001] = { "Old Robe", "+3 Intellect" },
  [6003] = { "Future Gloves", "Equip: Increases spell power by 12." },
  [6004] = { "Healing And Damage Bracers", "Equip: Increases healing done by up to 9 and damage done by up to 3 for all magical spells and effects." },
  [6006] = { "Trinket", "Use: Increases damage and healing done by magical spells and effects by up to 30 for 15 sec.", "Equip: Increases damage done to Undead by magical spells and effects by up to 35.", "+4 Intellect" },
  [6020] = { "Shilly Mitts", "28 Armor", "+6 Spirit", "+40 Armor", "Equip: Increases damage and healing done by magical spells and effects by up to 5." },
  [6021] = { "Elder's Gloves of the Sorcerer", "28 Armor", "+4 Stamina", "+7 Intellect", "Equip: Increases damage and healing done by magical spells and effects by up to 3." },
  [6005] = { "Plain Bangles", "Equip: Increases damage and healing done by magical spells and effects by up to 1.", "Enchanted: Stamina +3" },
}
local function ttLines(link) local id = tonumber(tostring(link):match("item:(%d+)")); return TOOLTIP_TEXT[id] or { "x" } end
function methods:SetHyperlink(link)
  local lines = ttLines(link); self.__n = #lines
  for i, t in ipairs(lines) do local fs = newWidget("FontString", (self.__name or "") .. "TextLeft" .. i); fs.__text = t end
end
function methods:NumLines() return self.__n or 0 end
function methods:ClearLines() self.__n = 0 end
if MODE == "modern" then
  C_TooltipInfo = { GetHyperlink = function(link) local out = {} for _, t in ipairs(ttLines(link)) do table.insert(out, { leftText = t }) end return { lines = out } end }
end
function GetInventoryItemLink(_, slot) if slot == 5 then return "|Hitem:6001|h[Old Robe]|h" end end
UIErrorsFrame = newWidget("Frame", "UIErrorsFrame")
function UnitGUID(u) return u == "player" and "Player-1" or "Creature-9" end
local xp, xpmax = 1000, 10000
function UnitXP() return xp end
function UnitXPMax() return xpmax end
function GetXPExhaustion() return 500 end
function GetMoney() return 345000 end
function GetZoneText() return "Silverpine Forest" end
function GetSubZoneText() return "" end
function GetInstanceInfo() return "Shadowfang Keep" end
local cleu = {}
function CombatLogGetCurrentEventInfo() return table.unpack(cleu) end
-- QUESTSIM
function GetNumQuestChoices() return 3 end
local qlinks = { "|Hitem:6002|h[Leather Vest]|h", "|Hitem:6000|h[Silky Robe]|h", "|Hitem:5000|h[Feral Leggings]|h" }
function GetQuestItemLink(kind, i) return qlinks[i] end
function GetQuestItemInfo(kind, i) return "x", 0, 1, 2, true end
QuestInfoRewardsFrame = newWidget("Frame", "QuestInfoRewardsFrame")
QuestInfoRewardsFrame.RewardButtons = { newWidget("Button"), newWidget("Button"), newWidget("Button") }
local mana = 300
function UnitPower() return mana end
function UnitPowerMax() return 1000 end
function UnitIsDeadOrGhost() return false end
function GetNumTradeSkills() return 2 end
function GetTradeSkillLine() return "Tailoring", 87, 150 end
function GetTradeSkillInfo(i) if i == 1 then return "Cloth", "header" end return "Silky Robe", "optimal" end
function GetTradeSkillItemLink(i) return "|Hitem:6000|h[Silky Robe]|h" end
SIM = { setMana = function(v) mana = v end, setXP = function(v) xp = v end, setCLEU = function(t) cleu = t end }

-- Väskor
local bag = { [1] = 5000, [2] = 5001, [3] = 5002 }
function GetContainerNumSlots(b) return b == 0 and 16 or 0 end
function GetContainerItemLink(b, s) local id = b == 0 and bag[s]; if id then return "|Hitem:" .. id .. "|h[x]|h" end end

-- Auctionator
Auctionator = { API = { v1 = {
  GetAuctionPriceByItemID = function(_, id) local p = { [10940] = 1500, [10998] = 6000, [10978] = 9000, [11083] = 4000, [11082] = 15000, [11084] = 20000 }; return p[id] end,
  GetAuctionPriceByItemLink = function(_, link) if link:find("5000") then return 2500 end end,
} } }

PanelTemplates_GetSelectedTab = function() return 3 end
function PlayerTalentFrame_Update() end

-- Dungeon guide / arrow mocks
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function UnitRace() return "Skyborne", "Skyborne", 30 end
local FACTION = os.getenv("ACP_FACTION") or "Alliance" -- ACP_FACTION=Horde tests a Horde character
function UnitFactionGroup() return FACTION, FACTION end
C_EncounterJournal = { GetDungeonEntrancesForMap = function(map)
  if map == 1434 then return { { name = "Zul'Gurub", position = { x = 0.5, y = 0.2 } }, { name = "The Drowned City", position = { x = 0.2, y = 0.3 } } } end
  return {}
end }
SIM_INST = { "Westfall", "none", 0 }
function GetInstanceInfo() return SIM_INST[1], SIM_INST[2], 0, "", 5, 0, false, SIM_INST[3] end
SIM_FACING, SIM_PMAP, SIM_PX, SIM_PY = 0, 1436, 0.5, 0.5
function GetPlayerFacing() return SIM_FACING end
function CreateVector2D(x, y) return { x = x, y = y, GetXY = function(v) return v.x, v.y end } end
C_Map = {
  GetBestMapForUnit = function() return SIM_PMAP end,
  GetPlayerMapPosition = function() return CreateVector2D(SIM_PX, SIM_PY) end,
  -- every map is 1000 yards; north = -y, west = -x
  GetWorldPosFromMapPos = function(m, v) return (m == 1453 and 1 or 0), CreateVector2D(-v.y * 1000, -v.x * 1000) end,
  GetMapInfo = function(m) return { name = "Map" .. m } end,
}
SIM_DONE = { [155] = true }
SIM_LOG = { 168, 2040 }
if MODE == "modern" then
  C_QuestLog = {
    IsQuestFlaggedCompleted = function(id) return SIM_DONE[id] or false end,
    GetNumQuestLogEntries = function() return #SIM_LOG + 1 end,
    GetInfo = function(i) if i == 1 then return { isHeader = true } end return { questID = SIM_LOG[i - 1] } end,
    GetTitleForQuestID = function() return nil end,
  }
else
  function IsQuestFlaggedCompleted(id) return SIM_DONE[id] or false end
  function GetNumQuestLogEntries() return #SIM_LOG + 1 end
  function GetQuestLogTitle(i) if i == 1 then return "Westfall", 0, 0, true end return "q", 20, 0, false, false, false, 0, SIM_LOG[i - 1] end
end
WorldMapFrame = newWidget("Frame", "WorldMapFrame")
for _, f in ipairs({"GameFontNormal","GameFontNormalLarge","GameFontHighlight","GameFontHighlightSmall","GameFontHighlightLarge","GameFontDisableSmall"}) do _G[f] = _G[f] or { name = f } end
function methods:SetScrollChild(c) self.__child = c end
function methods:SetVerticalScroll() end

-------------------------------------------------------------------------------
-- Logga läsningar av okända globaler (för att hitta stavfel)
-------------------------------------------------------------------------------
setmetatable(_G, { __index = function(_, k) missingGlobals[k] = true; return nil end })

-------------------------------------------------------------------------------
-- Ladda addonet
-------------------------------------------------------------------------------
local ns = {}
local toc = io.open(ADDON_DIR .. "/MagePlan.toc"):read("a")
for line in toc:gmatch("[^\r\n]+") do
  if line:match("%.lua$") then
    local f, err = loadfile(ADDON_DIR .. "/" .. line)
    if not f then table.insert(errors, "load " .. line .. ": " .. err)
    else
      local ok, e = pcall(f, "MagePlan", ns)
      if not ok then table.insert(errors, "run " .. line .. ": " .. tostring(e)) end
    end
  end
end

local function fire(event, ...)
  for _, w in ipairs(allFrames) do
    if w.__events[event] and w.__scripts.OnEvent then
      local ok, err = pcall(w.__scripts.OnEvent, w, event, ...)
      if not ok then table.insert(errors, event .. ": " .. tostring(err)) end
    end
  end
end

local function slash(msg)
  local ok, err = pcall(SlashCmdList.MAGEPLAN, msg)
  if not ok then table.insert(errors, "/mp " .. msg .. ": " .. tostring(err)) end
end

fire("ADDON_LOADED", "MagePlan")
fire("PLAYER_LOGIN")
now = now + 10; runTimers(now)

-- Simulera spel: OnUpdate-tick, events, kommandon
for _, w in ipairs(allFrames) do
  if w.__scripts.OnUpdate then
    local ok, err = pcall(w.__scripts.OnUpdate, w, 0.2)
    if not ok then table.insert(errors, "OnUpdate: " .. tostring(err)) end
  end
end
fire("BAG_UPDATE"); fire("SKILL_LINES_CHANGED"); fire("CHARACTER_POINTS_CHANGED")
playerLevel = 26; fire("PLAYER_LEVEL_UP", 26)
now = now + 5; runTimers(now)

for _, cmd in ipairs({ "help", "craft", "ranks", "de", "all", "lock", "lock", "shatter", "shatter", "move", "move", "tooltip", "tooltip", "minimap", "minimap", "theme", "theme", "theme", "theme", "lang", "lang", "font", "font", "font", "reset", "" , "", "nonsense" }) do
  slash(cmd)
end
-- /lang cycles through all the languages. Back to the one under test; the many text checks below
-- look for English/Swedish words, so the new languages run the rest of this file in English (the
-- other classes' tests keep their language all the way).
MagePlanGlobal.lang = (arg[3] == "svSE") and "svSE" or "enUS"
now = now + 5; runTimers(now)

-- Fönster: dra hörnet, Ctrl+mushjul
for _, wn in ipairs({ "MagePlanFrame", "MagePlanCraftFrame", "MagePlanShatterFrame" }) do
  local w = rawget(_G, wn)
  if w then
    local g = rawget(w, "grip")
    if g then
      local ok, err = pcall(g.__scripts.OnMouseDown, g); if not ok then table.insert(errors, wn .. " grip down: " .. err) end
      w:SetWidth(450)
      ok, err = pcall(g.__scripts.OnMouseUp, g); if not ok then table.insert(errors, wn .. " grip up: " .. err) end
    end
    if w.__scripts.OnMouseWheel then
      local ok, err = pcall(w.__scripts.OnMouseWheel, w, 1); if not ok then table.insert(errors, wn .. " wheel: " .. err) end
    end
  end
end
table.insert(chat, "[sim] planfönster bredd " .. tostring(ns.db.posW) .. ", skala " .. tostring(ns.db.posS) .. ", tema " .. tostring(ns.db.theme) .. ", text " .. tostring(ns.db.fontSize))

-- Talentfönstret laddas
PlayerTalentFrame = newWidget("Frame", "PlayerTalentFrame")
for i = 1, 6 do newWidget("Button", "PlayerTalentFrameTalent" .. i) end
fire("ADDON_LOADED", "Blizzard_TalentUI")
PlayerTalentFrame:Show()
now = now + 1; runTimers(now)

-- Minimap-knapp: klick, meny, menyval
local btn = rawget(_G, "MagePlanMinimapButton")
if btn then
  pcall(btn.__scripts.OnEnter, btn)
  local ok, err = pcall(btn.__scripts.OnClick, btn, "LeftButton"); if not ok then table.insert(errors, "minimap left: " .. err) end
  local qm = rawget(_G, "MagePlanQuickMenu")
  if not qm or not qm.__shown then table.insert(errors, "vänsterklick öppnade inte snabbmenyn") end
  if qm then
    local rows = 0
    for _, w in ipairs(allFrames) do if w.__parent == qm and w.__kind == "Button" then rows = rows + 1 end end
    print("--- Snabbmeny: " .. rows .. " rader ---")
  end
  ok, err = pcall(btn.__scripts.OnClick, btn, "RightButton"); if not ok then table.insert(errors, "minimap right: " .. err) end
  pcall(btn.__scripts.OnDragStart, btn)
  if btn.__scripts.OnUpdate then ok, err = pcall(btn.__scripts.OnUpdate, btn, 0.1); if not ok then table.insert(errors, "minimap drag: " .. err) end end
  pcall(btn.__scripts.OnDragStop, btn)
  local cfg = rawget(_G, "MagePlanConfig")
  if not cfg then table.insert(errors, "inställningsfönstret skapades inte") end
  if cfg and not cfg.__shown then table.insert(errors, "högerklick öppnade inte inställningarna") end
  local before = { lang = MagePlanGlobal.lang, plan = ns.db.plan, theme = ns.db.theme, font = ns.db.fontSize, drink = ns.db.drinkOff }
  local clicked = 0
  for round = 1, 2 do
    for _, w in ipairs(allFrames) do
      if (w.__kind == "Button" or w.__kind == "CheckButton") and w ~= btn and w.__scripts.OnClick and not (w.__name or ""):match("^PlayerTalent") then
        local okc, errc = pcall(w.__scripts.OnClick, w, "LeftButton")
        if not okc then table.insert(errors, "klick " .. tostring(w.key or (w.item and w.item.key)) .. ": " .. errc) end
        clicked = clicked + 1
      end
    end
  end
  if MagePlanGlobal.lang ~= before.lang then table.insert(errors, "språket ändrades netto av klicken") end
  if (not ns.db.drinkOff) ~= (not before.drink) then table.insert(errors, "drink-toggle ändrades netto") end
  table.insert(chat, "[sim] klickade " .. clicked .. " knappar i inställningarna")
  ns.db.plan, ns.db.theme, ns.db.fontSize = before.plan, before.theme, before.font
  -- The two rank boxes refuse to both be off, so the double click is not a net no-op: reset them.
  ns.db.rankStdOff, ns.db.rankController = nil, nil
  for _, name in ipairs(UISpecialFrames) do
    if name == "MagePlanDungeons" then table.insert(errors, "Esc stänger dungeon-guiden") end
  end
  -- The clicks may have left the bag check open (it's in the quick menu too): close it.
  if ns.ToggleBags then pcall(ns.ToggleBags, false) end
  ns.ApplyPlan()
  ok, err = pcall(SlashCmdList.MAGEPLAN, "config"); if not ok then table.insert(errors, "/mp config: " .. err) end
else
  table.insert(errors, "minimap-knappen skapades inte")
end
now = now + 5; runTimers(now)


-- Dungeon guide
do
  local ok, err = pcall(SlashCmdList.MAGEPLAN, "dungeons dead")
  if not ok then table.insert(errors, "/mp dungeons: " .. err) end
  local dw = rawget(_G, "MagePlanDungeons")
  if not (dw and dw.__shown) then table.insert(errors, "dungeon-fönstret öppnades inte") end
  now = now + 1; runTimers(now)
  print("--- Dungeon: rader ---")
  for _, w in ipairs(allFrames) do
    if w.__kind == "Button" and w.__shown and w.text and w.sub and w.right then
      local function clean(t) return ((t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
      print("  " .. clean(w.text.__text) .. "  [" .. clean(w.right.__text) .. "]  " .. clean(w.sub.__text))
    end
  end
  -- Click every dungeon in the list and every row in it.
  local listed = {}
  for _, w in ipairs(allFrames) do if w.dungeon then listed[#listed + 1] = w end end
  for _, b in ipairs(listed) do
    local okc, errc = pcall(b.__scripts.OnClick, b); if not okc then table.insert(errors, "dungeon " .. b.dungeon.name .. ": " .. errc) end
    now = now + 1; runTimers(now)
    for _, w in ipairs(allFrames) do
      if w.__kind == "Button" and w.__shown and w.sub and w.__scripts.OnClick then
        local okr, errr = pcall(w.__scripts.OnClick, w); if not okr then table.insert(errors, "rad i " .. b.dungeon.name .. ": " .. errr) end
        if w.__scripts.OnEnter then local oke, erre = pcall(w.__scripts.OnEnter, w); if not oke then table.insert(errors, "tooltip i " .. b.dungeon.name .. ": " .. erre) end end
      end
    end
  end
  table.insert(chat, "[sim] dungeons i listan: " .. #listed)
  -- Right-click on a row opens the world map on that zone (not in combat); left-click doesn't.
  do
    local opened = {}
    local oldOpen, oldCombat = rawget(_G, "OpenWorldMap"), InCombatLockdown
    OpenWorldMap = function(map) opened[#opened + 1] = map end
    for _, b in ipairs(listed) do
      if b.dungeon.name == "The Deadmines" then b.__scripts.OnClick(b) end
    end
    local entrance
    for _, w in ipairs(allFrames) do
      if w.__kind == "Button" and w.__shown and w.sub and w.__scripts.OnClick
        and (w.sub.__text or ""):find("(42, 72)", 1, true) then entrance = w end
    end
    if not entrance then
      table.insert(errors, "Deadmines-ingången hittades inte")
    else
      entrance.__scripts.OnClick(entrance, "LeftButton")
      if #opened > 0 then table.insert(errors, "vänsterklick öppnade kartan") end
      entrance.__scripts.OnClick(entrance, "RightButton")
      if opened[1] ~= 1436 then table.insert(errors, "högerklick öppnade inte kartan på Westfall: " .. tostring(opened[1])) end
      InCombatLockdown = function() return true end
      entrance.__scripts.OnClick(entrance, "RightButton")
      if #opened ~= 1 then table.insert(errors, "kartan öppnades i strid") end
    end
    InCombatLockdown = oldCombat
    -- A pre-quest that is already in the log points at who you hand it in to (the giver of the
    -- next quest in the chain): The Defias Brotherhood (65) is handed in to Wiley in Redridge.
    local oldDone, oldLog = SIM_DONE, SIM_LOG
    SIM_DONE, SIM_LOG = {}, { 65 }
    fire("QUEST_LOG_UPDATE")
    now = now + 2; runTimers(now)
    for _, b in ipairs(listed) do
      if b.dungeon.name == "The Deadmines" then b.__scripts.OnClick(b) end
    end
    local bandanas
    for _, w in ipairs(allFrames) do
      if w.__kind == "Button" and w.__shown and w.sub and w.text and w.__scripts.OnClick
        and (w.text.__text or ""):find("Red Silk", 1, true) then bandanas = w end
    end
    if not bandanas then
      table.insert(errors, "Red Silk Bandanas-raden hittades inte")
    else
      print("  förquest i loggen: " .. ((bandanas.sub.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
      opened = {}
      bandanas.__scripts.OnClick(bandanas, "RightButton")
      if opened[1] ~= 1433 then table.insert(errors, "förquest i loggen: kartan öppnades inte i Redridge: " .. tostring(opened[1])) end
      if not (bandanas.sub.__text or ""):find("Wiley", 1, true) then table.insert(errors, "förquest i loggen: visar inte vem man lämnar in till") end
    end
    SIM_DONE, SIM_LOG = oldDone, oldLog
    fire("QUEST_LOG_UPDATE")
    -- Loot list on a non-English client: no comparison, so it lists what the class can wear
    -- (and says why) instead of "nothing is better" for everything.
    local function lootRows(locale)
      local oldLoc = rawget(_G, "GetLocale")
      GetLocale = function() return locale end
      for _, b in ipairs(listed) do if b.dungeon.name == "The Deadmines" then b.__scripts.OnClick(b) end end
      local rows, note, none = 0, false, false
      for _, w in ipairs(allFrames) do
        if w.__shown then
          local t = (w.text and w.text.__text) or w.__text or ""
          if w.__kind == "Button" and t:find("item:", 1, true) then rows = rows + 1 end
          if t:find(ns.T("DG_LOOT_EN"), 1, true) then note = true end
          if t:find(ns.T("DG_NOLOOT"), 1, true) then none = true end
        end
      end
      GetLocale = oldLoc
      return rows, note, none
    end
    local rEn, nEn = lootRows("enUS")
    local rDe, nDe, noneDe = lootRows("deDE")
    print("  loot-rader Deadmines: enUS " .. rEn .. ", deDE " .. rDe)
    if nEn then table.insert(errors, "engelsk klient visar 'kräver engelsk klient'") end
    if not nDe then table.insert(errors, "tysk klient: loot-listan säger inte varför jämförelsen saknas") end
    if noneDe then table.insert(errors, "tysk klient: loot-listan säger 'inget är bättre'") end
    if rDe ~= 2 then table.insert(errors, "tysk klient: väntade 2 loot-rader (tyget, inte plåten), fick " .. rDe) end
    -- Ranked: the biggest upgrade first, whatever order the data lists the items in.
    do
      local oldCmp, oldScore = ns.CompareToEquipped, ns.ItemScore
      local calls, ids, bonus = {}, {}, {}
      ns.ItemScore = function() return 10 end
      ns.CompareToEquipped = function(link)
        local id = tonumber(tostring(link):match("item:(%d+)")) or 0
        if not bonus[id] then ids[#ids + 1] = id; bonus[id] = #ids * 5 end -- later in the data = bigger
        calls[#calls + 1] = id
        return bonus[id]
      end
      local oldLoc = rawget(_G, "GetLocale")
      GetLocale = function() return "enUS" end
      for _, b in ipairs(listed) do if b.dungeon.name == "The Deadmines" then b.__scripts.OnClick(b) end end
      GetLocale = oldLoc
      ns.CompareToEquipped, ns.ItemScore = oldCmp, oldScore
      local n = #ids
      if n < 2 then
        table.insert(errors, "rangordning: färre än 2 loot-rader i Deadmines (" .. n .. ")")
      else
        local order = {}
        for i = #calls - n + 1, #calls do order[#order + 1] = calls[i] end
        for i = 2, #order do
          if bonus[order[i]] > bonus[order[i - 1]] then
            table.insert(errors, "rangordning: störst uppgradering kommer inte först: " .. table.concat(order, ","))
            break
          end
        end
      end
    end
    -- NPC, quest and dungeon names in the client language (QuestieDB translations + the game's
    -- area names): a German client sees "Rote Seidenkopftücher", not "Red Silk Bandanas".
    do
      local env = {}
      loadfile(ADDON_DIR .. "/NameData.lua")(nil, env)
      local oldLoc, oldArea = rawget(_G, "GetLocale"), C_Map.GetAreaInfo
      GetLocale = function() return "deDE" end
      C_Map.GetAreaInfo = function(id) if id == 1581 then return "Die Todesminen" end end
      ns.ResetClientNames(env.NAMES)
      for _, b in ipairs(listed) do if b.dungeon.name == "The Deadmines" then b.__scripts.OnClick(b) end end
      local all = {}
      for _, w in ipairs(allFrames) do
        if w.__shown then
          for _, fs in ipairs({ w, w.text or {}, w.sub or {} }) do
            if type(fs.__text) == "string" then all[#all + 1] = fs.__text end
          end
        end
      end
      local text = table.concat(all, "\n")
      for _, want in ipairs({ "Rote Seidenkopftücher", env.NAMES.deDE.npc["Scout Riell"] or "Scout Riell", "Die Todesminen" }) do
        if not text:find(want, 1, true) then table.insert(errors, "tysk klient: dungeonguiden visar inte '" .. want .. "'") end
      end
      if text:find("Red Silk Bandanas", 1, true) then table.insert(errors, "tysk klient: questnamnet är kvar på engelska") end
      -- NPC names inside a zone tip sentence (Russian client: Kitta Firewind is "Китта Огневетер").
      GetLocale = function() return "ruRU" end
      ns.ResetClientNames(env.NAMES)
      local tip = ns.LocalizeNpcNames("Kitta Firewind trains Expert Enchanting here (level 20).")
      if tip ~= "Китта Огневетер trains Expert Enchanting here (level 20)." then
        table.insert(errors, "zontips: NPC-namnet byttes inte i meningen: " .. tip)
      end
      -- Item names too: the game's own name when the item is loaded (also Italian, which QuestieDB
      -- has no table for), else QuestieDB's; "Mana Potion" must not hit inside the longer name.
      local oldGII = ns.ItemInfo
      ns.ItemInfo = function(id) if id == 3827 then return "Зелье маны (spelet)" end end
      local it = ns.LocalizeNpcNames("Superior Mana Potion recipe, and Mana Potion.")
      local wantSup = env.NAMES.ruRU.item["Superior Mana Potion"]
      if it ~= wantSup .. " recipe, and Зелье маны (spelet)." then table.insert(errors, "zontips: itemnamn byttes fel: " .. it) end
      GetLocale = function() return "itIT" end
      ns.ResetClientNames(env.NAMES)
      ns.ItemInfo = function(id) if id == 13443 then return "Pozione di mana superiore" end end
      it = ns.LocalizeNpcNames("Ulthir sells the Superior Mana Potion recipe.")
      if it ~= "Ulthir sells the Pozione di mana superiore recipe." then table.insert(errors, "zontips: italienskt itemnamn från spelet saknas: " .. it) end
      ns.ItemInfo = oldGII
      GetLocale = function() return "ruRU" end
      ns.ResetClientNames(env.NAMES)
      -- Profession texts: items (Questie until the game has loaded them), places (the game, by
      -- area ID) and NPCs in one sentence, German client.
      GetLocale = function() return "deDE" end
      ns.ResetClientNames(env.NAMES)
      local oldArea2 = C_Map.GetAreaInfo
      C_Map.GetAreaInfo = function(id) if id == 87 then return "Goldhain" end end
      ns.ItemInfo = function() return nil end
      local fish = ns.TxL("Fishing Pole + Shiny Bauble: Tharynn Bouden (Goldshire)")
      if fish ~= "Angel + Glänzendes Schmuckstück: Tharynn Bouden (Goldhain)" then
        table.insert(errors, "professionstext översattes fel: " .. fish)
      end
      if ns.LocalizeNames("Bolt of Linen Cloth") ~= "Leinenstoffballen" then
        table.insert(errors, "tillverkningsnamnet översattes inte: " .. ns.LocalizeNames("Bolt of Linen Cloth"))
      end
      -- English client: the text stays exactly as written.
      GetLocale = function() return "enUS" end
      if ns.TxL("Fishing Pole + Shiny Bauble: Tharynn Bouden (Goldshire)") ~= "Fishing Pole + Shiny Bauble: Tharynn Bouden (Goldshire)" then
        table.insert(errors, "engelsk klient: professionstexten ändrades")
      end
      ns.ItemInfo = oldGII
      C_Map.GetAreaInfo = oldArea2
      GetLocale = function() return "ruRU" end
      ns.ResetClientNames(env.NAMES)
      if ns.LocalizeNpcNames("Enchanting and Tailoring here.") ~= "Enchanting and Tailoring here." then
        table.insert(errors, "zontips: professionsnamn byttes ut som om de vore NPC:er")
      end
      GetLocale, C_Map.GetAreaInfo = oldLoc, oldArea
      ns.ResetClientNames(nil)
      for _, b in ipairs(listed) do if b.dungeon.name == "The Deadmines" then b.__scripts.OnClick(b) end end
    end
    now = now + 2; runTimers(now)
    OpenWorldMap = oldOpen
  end
  -- Ctrl + wheel resizes the window, also over the scroll areas; a plain wheel doesn't.
  do
    local w = rawget(_G, "MagePlanDungeons")
    local sf = rawget(_G, "MagePlanDungeonScroll")
    local oldCtrl = IsControlKeyDown
    local s0 = w:GetScale()
    IsControlKeyDown = function() return true end
    w.__scripts.OnMouseWheel(w, 1)
    if sf and sf.__scripts.OnMouseWheel then sf.__scripts.OnMouseWheel(sf, 1) end
    local s1 = w:GetScale()
    IsControlKeyDown = function() return false end
    if sf and sf.__scripts.OnMouseWheel then sf.__scripts.OnMouseWheel(sf, 1) end
    print("  dungeonfönster skala: " .. s0 .. " -> " .. s1 .. " -> " .. w:GetScale())
    if math.abs(s1 - (s0 + 0.1)) > 0.001 then table.insert(errors, "Ctrl+scroll ändrar inte dungeonfönstrets storlek") end
    if math.abs(w:GetScale() - s1) > 0.001 then table.insert(errors, "scroll utan Ctrl ändrade storleken") end
    w:SetScale(s0); ns.db.dungeonScale = nil
    IsControlKeyDown = oldCtrl
    -- Quests that start from an item point at the mob that drops it.
    local q = ns.DQUESTS[96391]
    if not (q and q.g and q.g.from == "Dark Iron Spy" and q.g[2] == 1426) then
      table.insert(errors, "Dark Iron Map saknar var den droppar")
    end
    -- Open at logout/reload is remembered, with the dungeon shown.
    w:Show()
    fire("PLAYER_LEAVING_WORLD")
    w:Hide() -- the loading screen may hide it
    fire("PLAYER_ENTERING_WORLD")
    if not w:IsShown() then table.insert(errors, "dungeonfönstret kommer inte tillbaka efter laddningsskärmen") end
    print("  sparat vid reload: open=" .. tostring(ns.db.dungeonOpen) .. " " .. tostring(ns.db.dungeonSel))
    if not ns.db.dungeonOpen or not ns.db.dungeonSel then table.insert(errors, "dungeonfönstret sparas inte som öppet") end
    ns.db.dungeonOpen, ns.db.dungeonSel = nil, nil
  end
  local names = {}
  for _, b in ipairs(listed) do names[b.dungeon.name] = true end
  if names["Ragefire Chasm"] then table.insert(errors, "Alliance ser Ragefire Chasm") end
  if not (names["Hall of Thanes"] and names["City of Dalaran"] and names["Shaper's Terrace"]) then table.insert(errors, "nya dungeons saknas i listan") end
  for _, d in ipairs(ns.DUNGEONS) do
    if d.name == "The Drowned City" and not (d.ent[1] and d.ent[1][1] == 1434 and math.abs(d.ent[1][2] - 20) < 0.01) then
      table.insert(errors, "Drowned City fick ingen ingång från dungeon journal") end
    if d.name == "Alcaz Prison" and #d.ent > 0 then table.insert(errors, "Alcaz Prison fick en påhittad ingång") end
  end
  local hq = 0
  for _, q in pairs(ns.DQUESTS) do if q.races and q.races:find("O", 1, true) then hq = hq + 1 end end
  if hq < 50 then table.insert(errors, "för få Horde-quests: " .. hq) end
  -- Arrow: point, turn, arrive, disappear
  ns.SetWaypoint(1436, 56.33, 47.52, "Gryan Stoutmantle")
  local ar = rawget(_G, "MagePlanArrow")
  if not (ar and ar.__shown) then table.insert(errors, "pilen visades inte") else
    SIM_PX, SIM_PY = 0.5, 0.5
    local okA, errA = pcall(ar.__scripts.OnUpdate, ar, 0.1)
    if not okA then table.insert(errors, "pil: " .. errA) end
    table.insert(chat, "[sim] pil avstånd: " .. tostring(ar.dist.__text))
    SIM_PMAP = 1453; pcall(ar.__scripts.OnUpdate, ar, 0.1)
    table.insert(chat, "[sim] annan kontinent: " .. tostring(ar.dist.__text))
    SIM_PMAP, SIM_PX, SIM_PY = 1436, 0.5633, 0.4752
    pcall(ar.__scripts.OnUpdate, ar, 0.1)
    table.insert(chat, "[sim] framme: " .. tostring(ar.dist.__text))
    now = now + 5; pcall(ar.__scripts.OnUpdate, ar, 0.1)
    if ar.__shown then table.insert(errors, "pilen försvann inte efter ankomst") end
  end
  -- Zoning into the Deadmines prints a summary.
  SIM_INST = { "The Deadmines", "party", 36 }
  fire("ZONE_CHANGED_NEW_AREA"); now = now + 3; runTimers(now)
  SIM_INST = { "Westfall", "none", 0 }
  fire("ZONE_CHANGED_NEW_AREA"); now = now + 3; runTimers(now)
end

-- Zone tips on a German client: the zone is "Drei Ecken" there, not "Three Corners". The game
-- names the area ID itself (C_Map.GetAreaInfo), so the tip still shows.
do
  local tips = {}
  local oldAdd, oldZone, oldMap = UIErrorsFrame.AddMessage, GetZoneText, C_Map.GetAreaInfo
  UIErrorsFrame.AddMessage = function(_, text) tips[#tips + 1] = text end
  C_Map.GetAreaInfo = function(id) if id == 1002 or id == 16121 then return "Drei Ecken" end end
  GetZoneText = function() return "Drei Ecken" end
  fire("ZONE_CHANGED_NEW_AREA"); now = now + 3; runTimers(now)
  local found = false
  for _, t in ipairs(tips) do if t:find("Merchant's Favor", 1, true) then found = true end end
  if not found then table.insert(errors, "zontips: Three Corners-tipset visades inte på tysk klient (Drei Ecken)") end
  GetZoneText = function() return "Dämmerwald" end
  tips = {}
  fire("ZONE_CHANGED_NEW_AREA"); now = now + 3; runTimers(now)
  if #tips > 0 then table.insert(errors, "zontips: tips visades i fel zon: " .. tips[1]) end
  UIErrorsFrame.AddMessage, GetZoneText, C_Map.GetAreaInfo = oldAdd, oldZone, oldMap
end

-- Where to level: zone suggestions from WoW Forever's quests, per faction, in the plan window,
-- and a click points the arrow at the zone's quest hub.
do
  local now, nxt = ns.LevelZones(25, "A")
  local names = {}
  for _, z in ipairs(now) do names[#names + 1] = z[7] end
  local s25 = table.concat(names, ", ")
  if not (s25:find("Duskwood", 1, true) or s25:find("Wetlands", 1, true) or s25:find("Ashenvale", 1, true)) then
    table.insert(errors, "levelzoner: nivå 25 (Alliance) föreslog " .. s25)
  end
  local h = ns.LevelZones(25, "H")
  for _, z in ipairs(h) do
    if z[7] == "Duskwood" or z[7] == "Wetlands" then table.insert(errors, "levelzoner: Horde fick Alliance-zonen " .. z[7]) end
  end
  local w15 = ns.LevelZones(15, "A")
  local ok15 = false
  for _, z in ipairs(w15) do if z[7] == "Westfall" or z[7] == "Redridge Mountains" or z[7] == "Darkshore" or z[7] == "Loch Modan" then ok15 = true end end
  if not ok15 then table.insert(errors, "levelzoner: nivå 15 gav inga rimliga zoner") end
  if #ns.LevelZones(60, "A") > 0 then table.insert(errors, "levelzoner: förslag på nivå 60") end
  print("  levelzoner 25 A: " .. s25 .. (nxt and (" (sedan " .. nxt[7] .. ")") or ""))
  -- The line in the plan window, and its click.
  ns.RefreshMain()
  local txt = ns.mainFrame.text and ns.mainFrame.text.__text or ""
  if not txt:find(ns.T("LZ_LINE"), 1, true) then table.insert(errors, "levelzoner: raden saknas i planfönstret") end
  local way
  local oldWay = ns.SetWaypoint
  ns.SetWaypoint = function(map, x, y, title) way = { map, x, y, title } end
  local m = ns.LevelZones(UnitLevel("player"), "A")
  for _, p in ipairs(ns.statusProviders) do
    local okp, r = pcall(p.fn)
    if okp and type(r) == "table" and r.text and r.text:find(ns.T("LZ_LINE"), 1, true) then r.click() end
  end
  ns.SetWaypoint = oldWay
  if not way or not m[1] or way[1] ~= m[1][4] then table.insert(errors, "levelzoner: klick satte ingen pil till zonens questnav") end
  ns.RunCommand("levelzones", "")
  ns.RefreshMain()
  txt = ns.mainFrame.text and ns.mainFrame.text.__text or ""
  if txt:find(ns.T("LZ_LINE"), 1, true) then table.insert(errors, "levelzoner: raden syns fast den är avslagen") end
  ns.RunCommand("levelzones", "")
end

-- Gold goal in the settings: the tick box starts a 100 g goal, hides it (keeping the amount)
-- and shows it again; the amount is typed in a box.
do
  local saved, savedOff = ns.db.goldGoal, ns.db.goldGoalOff
  ns.db.goldGoal, ns.db.goldGoalOff = nil, nil
  local function goldShown()
    for _, p in ipairs(ns.statusProviders) do
      local ok, r = pcall(p.fn)
      local t = type(r) == "table" and r.text or r
      if ok and type(t) == "string" and t:find(ns.T("GOAL_LINE", "", "", ""):sub(1, 4), 1, true) then return true end
    end
    return false
  end
  ns.RunCommand("goldgoal", "")
  if not ns.GoldGoalOn() or ns.db.goldGoal.amount ~= 1000000 then table.insert(errors, "guldmål: bocken startar inte ett mål på 100 g") end
  if not goldShown() then table.insert(errors, "guldmål: raden syns inte") end
  ns.db.goldGoal.label = "mount"
  ns.SetGoldGoal("1234")
  if ns.db.goldGoal.amount ~= 12340000 or ns.db.goldGoal.label ~= "mount" then table.insert(errors, "guldmål: inskrivet belopp blev " .. tostring(ns.db.goldGoal.amount)) end
  ns.SetGoldGoal("75")
  if ns.db.goldGoal.amount ~= 750000 then table.insert(errors, "guldmål: inskrivet belopp blev " .. tostring(ns.db.goldGoal.amount)) end
  ns.RunCommand("goldgoal", "")
  if ns.GoldGoalOn() or goldShown() then table.insert(errors, "guldmål: bocken döljer inte målet") end
  if ns.db.goldGoal.amount ~= 750000 then table.insert(errors, "guldmål: beloppet försvann när målet doldes") end
  ns.RunCommand("goldgoal", "")
  if not ns.GoldGoalOn() then table.insert(errors, "guldmål: bocken visar inte målet igen") end
  ns.SetGoldGoal("")
  if ns.db.goldGoal or goldShown() then table.insert(errors, "guldmål: tom ruta tar inte bort målet") end
  ns.db.goldGoal, ns.db.goldGoalOff = saved, savedOff
end

-- Profiles
do
  local function chk(cond, msg) if not cond then table.insert(errors, "profil: " .. msg) end end
  chk(ns.ActiveProfile() == "Default", "aktiv borde vara Default, är " .. tostring(ns.ActiveProfile()))
  ns.db.pos = { "CENTER", "CENTER", 11, 22 }; ns.db.theme = "dark"
  ns.NewProfile("Dungeon")
  chk(ns.ActiveProfile() == "Dungeon", "ny profil blev inte aktiv")
  ns.db.pos = { "TOP", "TOP", 99, 99 }; ns.db.theme = "frost"; ns.db.zoneTipsOff = true
  ns.SwitchProfile("Default")
  chk(ns.db.pos and ns.db.pos[3] == 11, "Default fick inte tillbaka sin position")
  chk(ns.db.theme == "dark", "Default fick inte tillbaka sitt tema")
  chk(not ns.db.zoneTipsOff, "Default fick inte tillbaka zon-tips")
  ns.SwitchProfile("Dungeon")
  chk(ns.db.pos and ns.db.pos[3] == 99 and ns.db.theme == "frost", "Dungeon sparade inte sina ändringar")
  ns.SwitchProfile("Default")
  -- Auto-switch and auto-open in dungeons
  MagePlanGlobal.dungeonProfile = "Dungeon"
  ns.db.dungeonAutoOpen = true
  local dw = rawget(_G, "MagePlanDungeons"); if dw then dw:Hide() end
  SIM_INST = { "The Deadmines", "party", 36 }
  fire("ZONE_CHANGED_NEW_AREA"); now = now + 3; runTimers(now)
  chk(ns.ActiveProfile() == "Dungeon", "byttes inte till Dungeon i dungeon")
  chk(dw and dw.__shown, "dungeonguiden öppnades inte automatiskt")
  SIM_INST = { "Westfall", "none", 0 }
  fire("ZONE_CHANGED_NEW_AREA"); now = now + 3; runTimers(now)
  chk(ns.ActiveProfile() == "Default", "byttes inte tillbaka efter dungeon, är " .. tostring(ns.ActiveProfile()))
  ns.DeleteProfile("Dungeon")
  chk(#ns.ProfileNames() == 1 and MagePlanGlobal.dungeonProfile == nil, "radera fungerade inte")
  ns.DeleteProfile("Default")
  chk(#ns.ProfileNames() == 1, "sista profilen gick att radera")
  local ok, err = pcall(SlashCmdList.MAGEPLAN, "profile"); chk(ok, tostring(err))
  table.insert(chat, "[sim] profiler: " .. table.concat(ns.ProfileNames(), ","))
end

-- Secret mana value (Forever hides it sometimes)
do
  local secret = setmetatable({}, { __div = function() error("attempt to perform arithmetic on a secret number value") end,
    __lt = function() error("secret compare") end, __le = function() error("secret compare") end })
  local oldP, oldM = UnitPower, UnitPowerMax
  issecretvalue = function(v) return v == secret end
  UnitPower = function() return secret end
  local ok, err = pcall(ns.ManaPct)
  if not ok then table.insert(errors, "ManaPct med secret: " .. tostring(err)) end
  if ok and err ~= nil then table.insert(errors, "ManaPct borde ge nil med secret") end
  fire("UNIT_POWER_UPDATE", "player"); now = now + 1; runTimers(now)
  UnitPower, UnitPowerMax, issecretvalue = oldP, oldM, nil
end

-- Text size and window sizes
do
  local oldCreate = rawget(_G, "CreateFont")
  CreateFont = function(name)
    local f = newWidget("Font", name)
    function f:SetFont(file, size) self.__file, self.__size = file, size end
    function f:GetFont() return self.__file, self.__size, "" end
    _G[name] = f
    return f
  end
  local before = ns.db.textScale
  ns.SetTextScale(1)
  local small = ns.Font("small")
  if small == GameFontHighlightSmall or not small.__size then table.insert(errors, "ns.Font skapade ingen egen font") end
  local s1 = small.__size
  ns.SetTextScale(1.5)
  if not (s1 and small.__size and math.abs(small.__size - s1 * 1.5) < 0.01) then
    table.insert(errors, "textstorlek 150% ändrade inte fonten: " .. tostring(s1) .. " -> " .. tostring(small.__size))
  end
  if ns.TS(16) ~= 24 then table.insert(errors, "TS(16) vid 150%: " .. ns.TS(16)) end
  ns.RunCommand("font", "80")
  if math.abs(ns.TextScale() - 0.8) > 0.001 then table.insert(errors, "/mp font 80: " .. ns.TextScale()) end
  ns.RunCommand("font", "")
  if math.abs(ns.TextScale() - 0.9) > 0.001 then table.insert(errors, "/mp font stegar inte: " .. ns.TextScale()) end
  ns.SetTextScale(3)
  if ns.TextScale() ~= 1.6 then table.insert(errors, "textstorlek över 160%: " .. ns.TextScale()) end
  -- The old Small/Normal/Large setting carries over.
  ns.db.textScale, ns.db.fontSize = nil, "large"
  if ns.TextScale() ~= 1.4 then table.insert(errors, "gamla 'Stor' blev " .. ns.TextScale()) end
  ns.db.fontSize = nil
  ns.SetTextScale(1)
  print("  textstorlek: " .. tostring(s1) .. " px vid 100%, egen font " .. tostring(small:GetName()))
  -- Dungeon guide: drag the corner, the size is saved; reset puts it back.
  local dw = rawget(_G, "MagePlanDungeons")
  if dw and dw.grip then
    -- Right-click on the corner: the text size menu; picking 130% sets it.
    dw.grip.__scripts.OnMouseDown(dw.grip, "RightButton")
    local menu = rawget(_G, "MagePlanTextSizeMenu")
    if not (menu and menu.buttons and #menu.buttons == 10) then
      table.insert(errors, "högerklick på hörnet öppnade ingen textstorleksmeny")
    else
      -- 130% for the dungeon guide only; the others keep the setting.
      local dfont = ns.Font("small", "dungeon")
      menu.buttons[6].__scripts.OnClick(menu.buttons[6])
      if math.abs(ns.TextScale("dungeon") - 1.3) > 0.001 then table.insert(errors, "menyn satte inte 130% på dungeon-guiden: " .. ns.TextScale("dungeon")) end
      if math.abs(ns.TextScale() - 1) > 0.001 or math.abs(ns.TextScale("bags") - 1) > 0.001 then
        table.insert(errors, "130% på dungeon-guiden ändrade andra fönster") end
      if not (dfont.__size and math.abs(dfont.__size - 13) < 0.01) then table.insert(errors, "dungeon-fonten blev inte 13 px: " .. tostring(dfont.__size)) end
      if math.abs((ns.Font("small").__size or 0) - 10) > 0.01 then table.insert(errors, "den vanliga fonten ändrades också") end
      -- The last choice: back to the setting.
      dw.grip.__scripts.OnMouseDown(dw.grip, "RightButton")
      menu.buttons[10].__scripts.OnClick(menu.buttons[10])
      if ns.db.textScales and ns.db.textScales.dungeon then table.insert(errors, "'Som inställningen' tog inte bort dungeon-guidens storlek") end
      ns.SetTextScale(1)
    end
    dw:SetSize(900, 600)
    dw.grip.__scripts.OnMouseUp(dw.grip)
    if ns.db.dungeonW ~= 900 or ns.db.dungeonH ~= 600 then table.insert(errors, "dungeonfönstrets storlek sparas inte") end
    ns.RunCommand("reset", "")
    if ns.db.dungeonW or ns.db.dungeonH then table.insert(errors, "reset nollställde inte dungeonfönstrets storlek") end
  else
    table.insert(errors, "dungeonfönstret saknar hörn att dra i")
  end
  -- Bag check: wider by its corner.
  ns.ToggleBags(true)
  local bw = rawget(_G, "MagePlanBags")
  if bw and bw.grip then
    bw:SetWidth(500)
    bw.grip.__scripts.OnMouseUp(bw.grip)
    if ns.db.bagW ~= 500 then table.insert(errors, "bag check-bredden sparas inte") end
    ns.RunCommand("reset", "")
    if ns.db.bagW then table.insert(errors, "reset nollställde inte bag check-bredden") end
  else
    table.insert(errors, "bag check saknar hörn att dra i")
  end
  ns.ToggleBags(false)
  ns.db.bagShown = nil
  -- Free window height: the plan window keeps the height you dragged, the wheel scrolls.
  local mf = ns.mainFrame
  ns.RefreshMain()
  local auto = mf:GetHeight()
  ns.RunCommand("height", "")
  if not ns.db.freeHeight then table.insert(errors, "/mp height slog inte på") end
  ns.db.posH = 120
  ns.RefreshMain()
  if mf:GetHeight() ~= 120 then table.insert(errors, "fri höjd: planfönstret blev " .. tostring(mf:GetHeight())) end
  local pos = 0
  mf.scroll.SetVerticalScroll = function(_, v) pos = v end
  mf.scroll.GetVerticalScroll = function() return pos end
  local oldCtrl = IsControlKeyDown
  IsControlKeyDown = function() return false end
  mf.__scripts.OnMouseWheel(mf, -1)
  IsControlKeyDown = oldCtrl
  if auto > 130 and pos <= 0 then table.insert(errors, "mushjulet scrollar inte i fri höjd") end
  print("  fri höjd: innehåll " .. tostring(auto) .. " px, fönster " .. tostring(mf:GetHeight()) .. ", scroll " .. tostring(pos))
  ns.RunCommand("height", "")
  ns.RefreshMain()
  if ns.db.freeHeight or mf:GetHeight() ~= auto then table.insert(errors, "höjden följer inte innehållet igen: " .. tostring(mf:GetHeight())) end
  ns.db.posH = nil
  ns.db.textScale = before
  CreateFont = oldCreate
end

-- Emote easter eggs
do
  DoEmote("KISS", "target")
  DoEmote("KISS", "target") -- throttled
  DoEmote("DANCE", "target")
  DoEmote("DRINK", "target") -- /drink gives the mugs
  DoEmote("SIT", "target")   -- not an easter egg
  table.insert(chat, "[sim] addon msgs after emotes: " .. table.concat(SIM_ADDONMSG, ", "))
  fire("CHAT_MSG_ADDON", "ZodacPlan", "KISS", "WHISPER", "Lover-Realm")
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:CHEER", "WHISPER", "Pal-Realm")
  fire("CHAT_MSG_ADDON", "ZodacPlan", "EB:HUG", "WHISPER", "Pal-Realm")
  -- The answer to your own /hug says that Pal saw it, not "Pal gives you a big hug!".
  if not (ns.lastEggLine or ""):find("Pal", 1, true) or (ns.lastEggLine or ""):find("big hug", 1, true)
    or (ns.lastEggLine or ""):find("kram", 1, true) then
    table.insert(errors, "svaret på din egen emote: " .. tostring(ns.lastEggLine))
  end
  print("  svar på egen /hug: " .. tostring(ns.lastEggLine))
  -- Full bags when looting: the bag bursts (once, then not again for a while).
  do
    ERR_INV_FULL = "Inventory is full."
    ns.lastEggLine = nil
    fire("UI_ERROR_MESSAGE", 3, "Inventory is full.")
    if not (ns.lastEggLine or ""):find("junk", 1, true) and not (ns.lastEggLine or ""):find("skräp", 1, true) then
      table.insert(errors, "fulla väskor gav ingen easter egg: " .. tostring(ns.lastEggLine)) end
    ns.lastEggLine = nil
    fire("UI_ERROR_MESSAGE", 3, "Inventory is full.")
    if ns.lastEggLine then table.insert(errors, "fulla väskor visades igen direkt") end
    fire("UI_ERROR_MESSAGE", 3, "You can't do that yet.")
    if ns.lastEggLine then table.insert(errors, "annat felmeddelande gav fulla väskor") end
  end
  -- The whole party: no player targeted, in a party.
  do
    local oldGroup, oldExists = rawget(_G, "IsInGroup"), UnitExists
    IsInGroup = function() return true end
    UnitExists = function(u) return u == "player" end
    local n0 = #SIM_ADDONMSG
    DoEmote("CHEER")
    if SIM_ADDONMSG[n0 + 1] ~= "ZodacPlan:P:CHEER>nil" then table.insert(errors, "party-emote skickades inte: " .. tostring(SIM_ADDONMSG[n0 + 1])) end
    DoEmote("CHEER") -- throttled
    if #SIM_ADDONMSG ~= n0 + 1 then table.insert(errors, "party-emote spammades") end
    -- Your own party emote comes back to you too ("Name Realm" on WoW Forever): not shown twice.
    local mine = UnitName("player")
    ns.lastEggLine = nil
    fire("CHAT_MSG_ADDON", "ZodacPlan", "P:TRAIN", "PARTY", mine .. " Afvredesmod")
    if ns.lastEggLine or #SIM_ADDONMSG ~= n0 + 1 then table.insert(errors, "egen party-emote kom tillbaka och visades/besvarades") end
    -- A party member's emote: shown, and answered.
    fire("CHAT_MSG_ADDON", "ZodacPlan", "P:WAVE", "PARTY", "Buddy-Realm")
    if SIM_ADDONMSG[n0 + 2] ~= "ZodacPlan:PB:WAVE>Buddy-Realm" then table.insert(errors, "party-emote besvarades inte: " .. tostring(SIM_ADDONMSG[n0 + 2])) end
    -- Answers to yours: one show, with who saw it.
    fire("CHAT_MSG_ADDON", "ZodacPlan", "PB:CHEER", "WHISPER", "Buddy-Realm")
    fire("CHAT_MSG_ADDON", "ZodacPlan", "PB:CHEER", "WHISPER", "Pal-Realm")
    fire("CHAT_MSG_ADDON", "ZodacPlan", "PB:CHEER", "WHISPER", "Tank-Realm")
    fire("CHAT_MSG_ADDON", "ZodacPlan", "PB:CHEER", "WHISPER", "Tank-Realm") -- the same answer twice
    now = now + 2; runTimers(now)
    local line = ns.lastEggLine or ""
    -- A late answer doesn't start it again.
    ns.lastEggLine = nil
    fire("CHAT_MSG_ADDON", "ZodacPlan", "PB:CHEER", "WHISPER", "Late-Realm")
    now = now + 2; runTimers(now)
    if ns.lastEggLine then table.insert(errors, "party-emote visades två gånger: " .. ns.lastEggLine) end
    print("  party-emote: " .. line)
    if not (line:find("Buddy", 1, true) and line:find("2", 1, true)) then table.insert(errors, "party-svaren visas inte: " .. line) end
    IsInGroup, UnitExists = oldGroup, oldExists
    for i = #SIM_ADDONMSG, n0 + 1, -1 do SIM_ADDONMSG[i] = nil end
  end
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:NOPE", "WHISPER", "Pal-Realm")
  table.insert(chat, "[sim] addon msgs after receive: " .. table.concat(SIM_ADDONMSG, ", "))
  for _, e in ipairs({ "KISS", "DANCE", "CHEER", "HUG", "WAVE", "TOAST", "CHICKEN" }) do
    local ok, err = pcall(ns.ShowEmoteEgg, e, "Tester")
    if not ok then table.insert(errors, "emote " .. e .. ": " .. tostring(err)) end
  end
  local okc, errc = pcall(SlashCmdList[next(SlashCmdList)], "egg chicken")
  if not okc then table.insert(errors, "/egg: " .. tostring(errc)) end
  local want = "ZodacPlan:KISS>Kissy, ZodacPlan:E:DANCE>Kissy, ZodacPlan:E:TOAST>Kissy, ZodacPlan:KISSBACK>Lover-Realm, ZodacPlan:EB:CHEER>Pal-Realm"
  if table.concat(SIM_ADDONMSG, ", ") ~= want then table.insert(errors, "emote-meddelanden: " .. table.concat(SIM_ADDONMSG, ", ")) end
end

-- New emotes, dance party, ding party, talent plan done, and the off switch.
do
  local printed = {}
  local oldPrint = ns.Print
  ns.Print = function(m) table.insert(printed, tostring(m)) end
  ns.debug = true
  for _, e in ipairs({ "TRAIN", "SLEEP", "LAUGH", "SALUTE", "CRY", "FLEX", "PARTY", "FART", "SING", "GASP", "MOO",
    "THANK", "CHARGE", "VIOLIN", "BOW", "SLAP", "EAT", "GROUPHUG", "KISSKISS", "ROUND", "WIPE", "SIXTY", "WAVE", "CHICKEN" }) do
    printed = {}
    ns.ShowEmoteEgg(e, "Tester")
    if #printed > 0 then table.insert(errors, "emote " .. e .. ": " .. printed[1]) end
  end
  ns.RunCommand("egg", "ding"); ns.RunCommand("egg", "plan")
  if #printed > 0 then table.insert(errors, "ding/plan: " .. printed[1]) end
  -- Dance party: I danced at Kissy above; Kissy dances back within 10 s.
  local before = #SIM_ADDONMSG
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:DANCE", "WHISPER", "Kissy")
  local sent = SIM_ADDONMSG[before + 1] or ""
  print("  dansfest skickade: " .. sent)
  if not sent:find("EB:PARTY", 1, true) then table.insert(errors, "dance party: " .. sent) end
  -- The other way round: Kissy dances first, I dance back 20 s later -> my addon starts the party.
  now = now + 6
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:DANCE", "WHISPER", "Kissy-Realm")
  now = now + 20
  before = #SIM_ADDONMSG
  DoEmote("DANCE", "target")
  sent = table.concat(SIM_ADDONMSG, ", ", before + 1)
  print("  dansfest (dansade tillbaka) skickade: " .. sent)
  if sent ~= "ZodacPlan:EB:PARTY>Kissy" then table.insert(errors, "dansa tillbaka gav ingen fest: " .. sent) end
  -- Group hug: I hug Kissy, Kissy hugs back within 30 s.
  now = now + 6
  DoEmote("HUG", "target")
  before = #SIM_ADDONMSG
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:HUG", "WHISPER", "Kissy")
  sent = table.concat(SIM_ADDONMSG, ", ", before + 1)
  if sent ~= "ZodacPlan:EB:GROUPHUG>Kissy" then table.insert(errors, "gruppkram: " .. sent) end
  -- Kiss back: Kissy kisses me, I kiss back within 10 s -> two hearts for both.
  now = now + 6
  fire("CHAT_MSG_ADDON", "ZodacPlan", "KISS", "WHISPER", "Kissy")
  now = now + 3
  before = #SIM_ADDONMSG
  DoEmote("KISS", "target")
  sent = table.concat(SIM_ADDONMSG, ", ", before + 1)
  if sent ~= "ZodacPlan:EB:KISSKISS>Kissy" then table.insert(errors, "puss tillbaka: " .. sent) end
  -- ...but 20 s later it's just a normal kiss.
  now = now + 6
  fire("CHAT_MSG_ADDON", "ZodacPlan", "KISS", "WHISPER", "Kissy")
  now = now + 20
  before = #SIM_ADDONMSG
  DoEmote("KISS", "target")
  sent = table.concat(SIM_ADDONMSG, ", ", before + 1)
  if sent ~= "ZodacPlan:KISS>Kissy" then table.insert(errors, "sen puss blev ingen vanlig puss: " .. sent) end
  -- Effects that never come by message.
  printed = {}
  local shown = 0
  local oldShow = ns.ShowEmoteEgg
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:WIPE", "WHISPER", "Pal-Realm")
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:GROUPHUG", "WHISPER", "Pal-Realm")
  if #SIM_ADDONMSG ~= before + 1 then table.insert(errors, "lokala effekter besvarades: " .. table.concat(SIM_ADDONMSG, ", ", before + 2)) end
  -- A round of drinks: two party members drink, then I do.
  do
    local oldGroup, oldRaid = IsInGroup, IsInRaid
    IsInGroup = function() return true end
    IsInRaid = function() return false end
    now = now + 6
    fire("CHAT_MSG_ADDON", "ZodacPlan", "R:TOAST", "PARTY", "Jennie")
    fire("CHAT_MSG_ADDON", "ZodacPlan", "R:TOAST", "PARTY", "Bengan-Realm")
    before = #SIM_ADDONMSG
    DoEmote("DRINK")
    sent = table.concat(SIM_ADDONMSG, ", ", before + 1)
    print("  runda skickade: " .. sent)
    if not sent:find("R:TOAST", 1, true) then table.insert(errors, "rundan skickade inget till gruppen: " .. sent) end
    IsInGroup, IsInRaid = oldGroup, oldRaid
  end
  -- A friend hits 60.
  fire("CHAT_MSG_ADDON", "ZodacPlan", "D:60", "GUILD", "Jennie")
  if #printed > 0 then table.insert(errors, "nya ägg: " .. printed[1]) end
  -- A friend dings.
  fire("CHAT_MSG_ADDON", "ZodacPlan", "D:30", "PARTY", "Jennie")
  fire("PLAYER_LEVEL_UP", 31)
  -- Off: no effects and no replies.
  ns.RunCommand("eggs")
  before = #SIM_ADDONMSG
  fire("CHAT_MSG_ADDON", "ZodacPlan", "E:HUG", "WHISPER", "Pal-Realm")
  if #SIM_ADDONMSG ~= before then table.insert(errors, "eggs off but still answered") end
  ns.RunCommand("eggs")
  ns.debug = nil
  ns.Print = oldPrint
end

-- PROFSELECT: pick professions in the settings
do
  local saved = ns.db.profs
  ns.db.profCache = ns.db.profCache or {}
  ns.db.profCache.Mining = { rank = 180, max = 225 }
  ns.db.profCache.Skinning = { rank = 140, max = 150 }
  ns.db.profCache.Blacksmithing = { rank = 120, max = 150 }
  ns.db.profs = { "Mining", "Skinning" }
  ns.db.craftShown = true; ns.craftWindow:Show(); ns.RefreshCraft()
  print("--- Yrken: Mining + Skinning ---"); print(ns.craftWindow.text.__text)
  ns.db.profs = { "Blacksmithing", "Leatherworking" }; ns.RefreshCraft()
  print("--- Yrken: Blacksmithing + Leatherworking ---"); print(ns.craftWindow.text.__text)
  local seen = {}
  for i = 1, 11 do ns.StepProf(1, 1); seen[#seen + 1] = ns.ProfLabel(1) end
  print("--- Steg yrke 1: " .. table.concat(seen, " | "))
  ns.db.profs = saved
end
-- Nya moduler: polymorph, XP, zon, guld
ns.db.polyOff, ns.db.xpOff, ns.db.zoneTipsOff, ns.db.upgradeOff, ns.db.tooltipOff = false, false, false, false, false
SIM.setCLEU({ 0, "SPELL_AURA_APPLIED", false, "Player-1", "Me", 0, 0, "Creature-9", "Kobold", 0, 0, 0, "Polymorph" })
fire("COMBAT_LOG_EVENT_UNFILTERED")
now = now + 16; runTimers(now)
SIM.setCLEU({ 0, "SPELL_AURA_BROKEN_SPELL", false, "Player-1", "Me", 0, 0, "Creature-9", "Kobold", 0, 0, 0, "Polymorph" })
fire("COMBAT_LOG_EVENT_UNFILTERED")
SIM.setCLEU({ 0, "SPELL_AURA_APPLIED", false, "Player-1", "Me", 0, 0, "Creature-8", "Gnoll", 0, 0, 0, "Polymorph" })
fire("COMBAT_LOG_EVENT_UNFILTERED")
now = now + 31; runTimers(now)
SIM.setCLEU({ 0, "SPELL_AURA_REMOVED", false, "Player-1", "Me", 0, 0, "Creature-8", "Gnoll", 0, 0, 0, "Polymorph" })
fire("COMBAT_LOG_EVENT_UNFILTERED")
-- Utan stridsloggen (nya klienten): din egen cast räcker.
print("--- Polymorph utan stridslogg ---")
now = now + 10; runTimers(now)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 12824)
now = now + 1; runTimers(now)
now = now + 20; runTimers(now)
slash("polydebug")
fire("CHAT_MSG_COMBAT_XP_GAIN", "Kobold dies, you gain 120 experience.")
now = now + 300; SIM.setXP(4000); fire("PLAYER_XP_UPDATE")
fire("ZONE_CHANGED_NEW_AREA"); now = now + 2; runTimers(now)
slash("goal 100 mount"); slash("water 8"); slash("goal"); 
now = now + 2; runTimers(now)

-- QUESTSIM: quest, drink, recipes, plans
ns.db.questOff, ns.db.drinkOff = false, false
fire("QUEST_COMPLETE"); now = now + 1; runTimers(now)
local btn2 = QuestInfoRewardsFrame.RewardButtons[2]
do
  local b = {}
  for i, rb in ipairs(QuestInfoRewardsFrame.RewardButtons) do
    local badges = rawget(rb, "MagePlanBadges") or {}
    for k, m in pairs(badges) do if m.__shown then table.insert(b, i .. k) end end
  end
  table.sort(b)
  table.insert(chat, "[sim] quest badges: " .. table.concat(b, ", "))
  if #b == 0 then table.insert(errors, "inga quest-märken") end
  for i = 1, 3 do
    GameTooltip.__lines = nil
    GameTooltip:SetQuestItem("choice", i)
    for _, l in ipairs(rawget(GameTooltip, "__lines") or {}) do
      table.insert(chat, "[sim] quest tooltip " .. i .. ": " .. (l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    end
  end
  GameTooltip.__lines = nil
end
UnitAffectingCombat = function() return false end
fire("PLAYER_REGEN_ENABLED"); now = now + 1; runTimers(now)
local df = rawget(_G, "MagePlanDrinkFrame")
table.insert(chat, "[sim] drink shown at 30%: " .. tostring(df and df.__shown))
do
  local txt = ""
  for _, w in ipairs(allFrames) do
    if w.__kind == "FontString" and type(w.__text) == "string" and (w.__text:find("Drink!", 1, true) or w.__text:find("Drick!", 1, true)) then txt = w.__text end
  end
  table.insert(chat, "[sim] drink alert: " .. txt)
  if not (df and df.__shown and txt:find("INV_Drink", 1, true)) then table.insert(errors, "drink alert not shown with icon: " .. txt) end
end
-- Hidden (secret) mana, as on WoW Forever: the game sets the alert's transparency.
do
  local oldP, oldPP, oldCU, oldCC, oldIS = UnitPower, UnitPowerPercent, C_CurveUtil, CurveConstants, issecretvalue
  local SECRET = {}
  issecretvalue = function(v) return v == SECRET end
  UnitPower = function() return SECRET end
  local made
  C_CurveUtil = { CreateCurve = function()
    made = { pts = {} }
    function made:SetType() end
    function made:AddPoint(x, y) table.insert(self.pts, { x, y }) end
    function made:Eval(x) local y = 0; for _, p in ipairs(self.pts) do if x >= p[1] then y = p[2] end end; return y end
    return made
  end }
  CurveConstants = { ScaleTo100 = { Eval = function(_, x) return x * 100 end } }
  local manaFrac = 0.2
  -- The step curve gives 1/0 (which the game would also keep secret); the % itself is secret.
  UnitPowerPercent = function(_, _, _, c) if c and c.pts then return c:Eval(manaFrac) end return SECRET end
  ns.RefreshRestAlert()
  local s2 = rawget(_G, "MagePlanDrinkFrame2")
  table.insert(chat, "[sim] secret mana 20%: shown=" .. tostring(s2 and s2.__shown) .. " alpha=" .. tostring(s2 and s2.__alpha))
  if not (s2 and s2.__shown) then table.insert(errors, "secret-mana drink alert not shown") end
  manaFrac = 0.9; ns.RefreshRestAlert()
  table.insert(chat, "[sim] secret mana 90%: alpha=" .. tostring(s2 and s2.__alpha))
  UnitPower, UnitPowerPercent, C_CurveUtil, CurveConstants, issecretvalue = oldP, oldPP, oldCU, oldCC, oldIS
  ns.RefreshRestAlert()
end
SIM.setMana(900); fire("UNIT_POWER_UPDATE", "player"); now = now + 1; runTimers(now)
table.insert(chat, "[sim] drink shown at 90%: " .. tostring(df and df.__shown))
fire("TRADE_SKILL_SHOW"); now = now + 1; runTimers(now)
-- recipes removed in 1.7.2
slash("plan"); table.insert(chat, "[sim] talent 10 = " .. tostring(ns.talents[10]) .. ", 60 = " .. tostring(ns.talents[60]))
slash("plan"); table.insert(chat, "[sim] talent 10 = " .. tostring(ns.talents[10]) .. ", 42 = " .. tostring(ns.talents[42]) .. ", 60 = " .. tostring(ns.talents[60]))
slash("plan"); table.insert(chat, "[sim] talent 25 = " .. tostring(ns.talents[25]))
do -- a planned talent the game's tree doesn't list stays next, instead of a later one down the tree
  local saved = ns.talents
  ns.talents = { [10] = "Lethal Nowhere 1/5", [11] = "Improved Frostbolt 5/5" }
  now = now + 1
  local name, t = ns.NextTalent()
  if name ~= "Lethal Nowhere" or not (t and t.missing) then
    table.insert(errors, "talang: saknad talang hoppades över, nästa blev " .. tostring(name))
  end
  ns.talents = saved
  now = now + 1
end
now = now + 1; runTimers(now)

-- Tooltip
ns.db.tooltipOff = false
GameTooltip.__lines = nil
GameTooltip.__itemName, GameTooltip.__itemLink = "Silky Robe", "|Hitem:6000|h[Silky Robe]|h"
if TooltipPostCall then pcall(TooltipPostCall, GameTooltip)
elseif GameTooltip.__scripts.OnTooltipSetItem then
  local ok, err = pcall(GameTooltip.__scripts.OnTooltipSetItem, GameTooltip); if not ok then table.insert(errors, "tooltip: " .. err) end
end

-------------------------------------------------------------------------------
-- Rapport
-------------------------------------------------------------------------------
print("=== LÄGE: " .. MODE .. " ===")
print("--- Chatt ---")
for _, m in ipairs(chat) do print((m:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end
local function tipFor(id, nm)
  GameTooltip.__lines = nil
  GameTooltip.__itemName, GameTooltip.__itemLink = nm, "|Hitem:" .. id .. "|h[" .. nm .. "]|h"
  if TooltipPostCall then pcall(TooltipPostCall, GameTooltip) elseif GameTooltip.__scripts.OnTooltipSetItem then
    local ok, err = pcall(GameTooltip.__scripts.OnTooltipSetItem, GameTooltip); if not ok then table.insert(errors, "tooltip: " .. err) end end
  print("  [" .. nm .. "]")
  for _, l in ipairs(rawget(GameTooltip, "__lines") or {}) do print("    " .. (l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end
end
print("--- Tooltip-test (uppgradering) ---") -- DEBUGUP
for _, id in ipairs({6000, 6003, 6002}) do
  local ok, d, lvl = pcall(ns.CompareToEquipped, "|Hitem:" .. id .. "|h[x]|h")
  print("  compare", id, ok, d, lvl, "score", pcall(ns.ItemScore, "|Hitem:" .. id .. "|h[x]|h"))
end
do -- "healing done by up to 9 and damage done by up to 3": a Frost mage counts the 3, not 0
  local a = ns.ItemScore("|Hitem:6004|h[x]|h")
  local b = ns.ItemScore("|Hitem:6005|h[x]|h")
  if math.abs(a - 3) > 0.001 then table.insert(errors, "uppgradering: 'healing 9 and damage 3'-raden ger " .. tostring(a) .. ", väntade 3") end
  -- Other client languages: the stats come from the game's own list (C_Item.GetItemStats, keys
  -- that don't depend on the language), not from the English tooltip lines.
  do
    local oldLoc, oldCItem = rawget(_G, "GetLocale"), rawget(_G, "C_Item")
    C_Item = setmetatable({}, { __index = oldCItem })
    GetLocale = function() return "deDE" end
    C_Item.GetItemStats = function(link)
      if link:find("item:7004") then return { ITEM_MOD_SPELL_HEALING_DONE_SHORT = 9, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 3, RESISTANCE0_NAME = 20, ITEM_MOD_FIRE_RESISTANCE_SHORT = 7 } end
      return {}
    end
    local de = ns.ItemScore("|Hitem:7004|h[x]|h")
    if math.abs(de - a) > 0.001 then table.insert(errors, "uppgradering, tysk klient: spelets statlista gav " .. tostring(de) .. ", väntade " .. tostring(a)) end
    GetLocale, C_Item = oldLoc, oldCItem
  end
  local t = ns.ItemScore("|Hitem:6006|h[x]|h")
  if math.abs(t - 1.6) > 0.001 then table.insert(errors, "uppgradering: Use:/'done to Undead'-rader räknades som vanliga stats: " .. tostring(t) .. ", väntade 1.6") end
  if math.abs(b - 1) > 0.001 then table.insert(errors, "uppgradering: 'damage and healing by up to 1' ger " .. tostring(b) .. ", väntade 1") end
end
tipFor(6003, "Future Gloves"); tipFor(6002, "Leather Vest"); tipFor(6001, "Old Robe")
do -- main stat and overall score as two lines, and the setting picks which
  local oldInv = GetInventoryItemLink
  GetInventoryItemLink = function(u, slot) if slot == 10 then return "|Hitem:6020|h[Shilly Mitts]|h" end return oldInv(u, slot) end
  local function lines(show)
    ns.db.upgradeShow = show
    GameTooltip.__lines = nil
    GameTooltip.__itemName, GameTooltip.__itemLink = "Elder's Gloves of the Sorcerer", "|Hitem:6021|h[Elder's Gloves of the Sorcerer]|h"
    if TooltipPostCall then pcall(TooltipPostCall, GameTooltip) else pcall(GameTooltip.__scripts.OnTooltipSetItem, GameTooltip) end
    local out = {}
    for _, l in ipairs(rawget(GameTooltip, "__lines") or {}) do
      l = l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      if l:find(ns.T("UP_LBL_SP"), 1, true) or l:find("(", 1, true) then table.insert(out, l) end
    end
    return out
  end
  local both = lines(nil)
  local wantP = ns.T("UP_POWER", ns.T("UP_LBL_SP"), "-2")
  local wantA = ns.T("UP_ALL", ns.T("UP_WORD_UP"), "+0.6")
  local has = function(t, w) for _, l in ipairs(t) do if l:find(w, 1, true) then return true end end return false end
  if not (has(both, wantP) and has(both, wantA)) then table.insert(errors, "uppgradering: handskarna gav inte '-2 spell power' + '+0.6 totalt': " .. table.concat(both, " / ")) end
  local p = lines("power")
  if not has(p, wantP) or has(p, wantA) then table.insert(errors, "uppgradering: 'bara huvudstat' visade fel: " .. table.concat(p, " / ")) end
  local a = lines("all")
  if has(a, wantP) or not has(a, wantA) then table.insert(errors, "uppgradering: 'bara totalt' visade fel: " .. table.concat(a, " / ")) end
  ns.db.upgradeShow = nil
  GetInventoryItemLink = oldInv
end
GameTooltip.__lines = nil
GameTooltip.__itemName, GameTooltip.__itemLink = "Silky Robe", "|Hitem:6000|h[Silky Robe]|h"
if TooltipPostCall then pcall(TooltipPostCall, GameTooltip) elseif GameTooltip.__scripts.OnTooltipSetItem then pcall(GameTooltip.__scripts.OnTooltipSetItem, GameTooltip) end
print("--- Tooltip-rader ---")
for _, l in ipairs(GameTooltip.__lines or {}) do print((l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end
local function show(name)
  local f = rawget(_G, name)
  if f and f.text then
    print("--- " .. name .. (f.__shown and " (synlig)" or " (dold)") .. " ---")
    print((f.text.__text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
  end
end
if arg[4] == "trainer" then fire("TRAINER_SHOW"); now = now + 1; runTimers(now) end
ns.RefreshMain(); ns.mainFrame:Show(); ns.RefreshMain()
-- Plan window rows: click each one, open "Coming up" and check rows were drawn.
do
  local mf, rows, clicked = ns.mainFrame, 0, 0
  for _, w in ipairs(allFrames) do
    if (w.__parent == mf or w.__parent == mf.body) and w.__kind == "Button" and w.__shown then
      rows = rows + 1
      if w.__scripts.OnClick then
        local ok, err = pcall(w.__scripts.OnClick, w, "LeftButton")
        if not ok then table.insert(errors, "planrad: " .. tostring(err)) end
        clicked = clicked + 1
      end
      if w.__scripts.OnEnter then
        local ok, err = pcall(w.__scripts.OnEnter, w)
        if not ok then table.insert(errors, "planrad tooltip: " .. tostring(err)) end
      end
    end
  end
  if rows < 3 then table.insert(errors, "planfönstret ritade bara " .. rows .. " rader") end
  print("--- Planfönster: " .. rows .. " rader, " .. clicked .. " klickade, kommande " .. (ns.db.comingOpen and "öppen" or "stängd") .. " ---")
  ns.db.comingOpen = true; ns.RefreshMain()
end
show("MagePlanFrame")
ns.craftWindow:Show(); ns.RefreshCraft()
show("MagePlanCraftFrame")
do
  -- Secondary skills: Cooking 60/75, First Aid 140/150 (rank note), Fishing 200/225.
  ns.db.secShow = nil -- the settings test clicked the tick boxes; back to "auto"
  ns.db.profCache = ns.db.profCache or {}
  ns.db.profCache["Cooking"] = { rank = 60, max = 75 }
  ns.db.profCache["First Aid"] = { rank = 140, max = 150 }
  ns.db.profCache["Fishing"] = { rank = 200, max = 225 }
  ns.RefreshCraft()
  local t = (ns.craftWindow.text.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local sec = t:match("Secondary skills.*") or t:match("Sekundära yrken.*") or ""
  print("--- Sekundära yrken ---\n" .. sec)
  for _, want in ipairs({ "Boiled Clams", "Heavy Wool Bandage", "Deneb Walker", "Dustwallow Marsh", "Misty Reed Strand", "Verdantis River", "Sar'theris Strand", "Savage Coast" }) do
    if not sec:find(want, 1, true) then table.insert(errors, "secondary skills: missing " .. want) end
  end
  -- Cooking and First Aid at a 225 cap: the Artisan steps.
  ns.db.profCache["Cooking"] = { rank = 220, max = 225 }
  ns.db.profCache["First Aid"] = { rank = 225, max = 225 }
  ns.RefreshCraft()
  local t3 = (ns.craftWindow.text.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  for _, want in ipairs({ "Zesty Clam Meat", "Alterac Swiss", "Daryl Riknussun", "Triage", "Gustaf VanHowzen" }) do
    if not t3:find(want, 1, true) then table.insert(errors, "artisan-steg saknar " .. want) end
  end
  ns.db.profCache["Cooking"] = { rank = 60, max = 75 }
  ns.db.profCache["First Aid"] = { rank = 140, max = 150 }
  -- Capped at 225/225: Nat Pagle's spots, not the 225-300 zones.
  ns.db.profCache["Fishing"] = { rank = 225, max = 225 }
  ns.RefreshCraft()
  local t2 = (ns.craftWindow.text.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  if not t2:find("Misty Reed Strand", 1, true) then table.insert(errors, "fishing 225/225: Nat Pagle's fish missing") end
  if t2:find("Un'Goro Crater", 1, true) then table.insert(errors, "fishing 225/225: shows the 225-300 zones before Artisan") end
  ns.db.profCache["Cooking"], ns.db.profCache["First Aid"], ns.db.profCache["Fishing"] = nil, nil, nil
  -- Ticked Fishing only, not learned: it still shows, with where to learn it.
  ns.db.secShow = { Cooking = false, ["First Aid"] = false, Fishing = true }; ns.RefreshCraft()
  t = (ns.craftWindow.text.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  if not (t:find("Fishing", 1, true) and (t:find("Learn Fishing", 1, true) or t:find("Lär dig Fishing", 1, true))) or t:find("Cooking", 1, true) then
    table.insert(errors, "secondary pick: " .. t)
  end
  ns.RunCommand("fishing") -- untick
  t = (ns.craftWindow.text.__text or "")
  if t:find("Secondary skills", 1, true) or t:find("Sekundära yrken", 1, true) then table.insert(errors, "all unticked still shows") end
  print("  fishing: " .. tostring(ns.SecondaryShown("Fishing")))
  ns.db.secShow = nil
end
print("--- Shatter-indikator ---")
for _, w in ipairs(allFrames) do
  if w.__kind == "FontString" and w.__text and (w.__text:find("SHATTER") or w.__text:find("Fryst") or w.__text:find("Ice Barrier")) then
    print((w.__text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
  end
end
-- The aura list can be hidden from addons in combat: a frozen target is found by name instead.
if MODE == "modern" then
  local oldC = C_UnitAuras
  C_UnitAuras = {
    GetAuraDataByIndex = function() return nil end,
    GetAuraDataBySpellName = function(u, n, f) if u == "target" and n == "Frost Nova" and f == "HARMFUL" then return { name = n } end end,
  }
  local seen
  now = now + 10; runTimers(now)
  for _, w in ipairs(allFrames) do
    if w.__scripts.OnUpdate then pcall(w.__scripts.OnUpdate, w, 0.2) end
  end
  for _, w in ipairs(allFrames) do
    if w.__kind == "FontString" and w.__text and w.__text:find("Ice Lance", 1, true) then seen = w.__text end
  end
  if not seen then table.insert(errors, "frusen fiende hittades inte via namnuppslag") end
  print("  frusen via namn: " .. tostring(seen))
  -- Auras unreadable (error in combat): your own Frost Nova still counts as a frozen target.
  C_UnitAuras = {
    GetAuraDataByIndex = function() error("Auras cannot be accessed when in combat") end,
    GetAuraDataBySpellName = function() return nil end,
  }
  ns.lastCast = ns.lastCast or {}
  ns.lastCast["Frost Nova"] = GetTime()
  ns.lastCast["Ice Lance"] = nil
  local seenNova
  for _, w in ipairs(allFrames) do
    if w.__scripts.OnUpdate then pcall(w.__scripts.OnUpdate, w, 0.2) end
  end
  for _, w in ipairs(allFrames) do
    if w.__kind == "FontString" and w.__text and w.__text:find("Ice Lance", 1, true) then seenNova = w.__text end
  end
  if not seenNova then table.insert(errors, "Frost Nova räknades inte som fryst när auror inte går att läsa") end
  if not ns.FrozenByNova() then table.insert(errors, "FrozenByNova gav false direkt efter Frost Nova") end
  local oldSpeed = rawget(_G, "GetUnitSpeed")
  GetUnitSpeed = function() return 7 end
  if ns.FrozenByNova() then table.insert(errors, "FrozenByNova gäller trots att målet rör sig") end
  GetUnitSpeed = function() return 0 end
  if ns.FrozenByNova() then table.insert(errors, "FrozenByNova kom tillbaka efter att målet rört sig") end
  ns.lastCast["Frost Nova"] = GetTime() - 0.5 -- a new Nova
  if not ns.FrozenByNova() then table.insert(errors, "FrozenByNova gav false efter ny Frost Nova") end
  ns.db.novaGuessOff = true
  if ns.FrozenByNova() then table.insert(errors, "FrozenByNova gäller trots att gissningen är avslagen") end
  ns.db.novaGuessOff = nil
  GetUnitSpeed = oldSpeed
  ns.lastCast["Ice Lance"] = GetTime() + 1
  if ns.FrozenByNova() then table.insert(errors, "FrozenByNova gäller trots Ice Lance efter Frost Nova") end
  ns.lastCast["Frost Nova"] = nil
  ns.lastCast["Ice Lance"] = nil
  print("  frusen via Frost Nova-kast: " .. tostring(seenNova))
  ns.RunCommand("shatterdebug")
  C_UnitAuras = oldC
end
print("--- Yrkestest (PROFTEST) ---")
for prof, list in pairs(ns.ROUTES or {}) do -- every route runs 1-300 without gaps or overlaps
  local at = 1
  for _, st in ipairs(list) do
    if st.from ~= at then table.insert(errors, prof .. ": rutten hoppar från " .. at .. " till " .. st.from .. " (" .. st.craft .. ")") end
    if not (st.to > st.from and (st.crafts or 0) > 0) then table.insert(errors, prof .. ": tomt steg " .. st.craft) end
    at = st.to
  end
  if at ~= 300 then table.insert(errors, prof .. ": rutten slutar vid " .. at) end
end
GetNumSkillLines, GetSkillLineInfo = nil, nil
ns.db.profCache = nil
print("  utan källor:", ns.GetProfSkill("Tailoring"))
for _, w in ipairs(allFrames) do
  if w.__events["CHAT_MSG_SKILL"] and w.__scripts.OnEvent then
    w.__scripts.OnEvent(w, "CHAT_MSG_SKILL", "You have gained the Enchanting skill.")
    w.__scripts.OnEvent(w, "CHAT_MSG_SKILL", "Your skill in Tailoring has increased to 52.")
  end
end
print("  efter chatt: Tailoring", ns.GetProfSkill("Tailoring"), " Enchanting", ns.GetProfSkill("Enchanting"))
do -- a secret (hidden) chat string must be skipped, not read
  local SECRETMSG = "Your skill in Mining has increased to 99"
  local oldIS = issecretvalue
  issecretvalue = function(v) return v == SECRETMSG end
  for _, w in ipairs(allFrames) do
    if w.__events["CHAT_MSG_SKILL"] and w.__scripts.OnEvent then w.__scripts.OnEvent(w, "CHAT_MSG_SKILL", SECRETMSG) end
  end
  issecretvalue = oldIS
  if ns.GetProfSkill("Mining") then table.insert(errors, "hemlig skill-chattrad lästes ändå") end
end
function GetProfessions() return 3, 7 end
function GetProfessionInfo(i) if i == 3 then return "Tailoring", "icon", 61, 75 elseif i == 7 then return "Enchanting", "icon", 12, 75 end end
print("  med GetProfessions: Tailoring", ns.GetProfSkill("Tailoring"), " Enchanting", ns.GetProfSkill("Enchanting"))
GetProfessions = nil
function GetTradeSkillLine() return "Tailoring", 64, 75 end
for _, w in ipairs(allFrames) do
  if w.__events["TRADE_SKILL_SHOW"] and w.__scripts.OnEvent then w.__scripts.OnEvent(w, "TRADE_SKILL_SHOW") end
end
print("  efter yrkesfönster: Tailoring", ns.GetProfSkill("Tailoring"))
print("--- Buff-vakt ---")
do
  ns.db.buffsOff = false
  if ns.RefreshBuffWatch then ns.RefreshBuffWatch() end
  local shown = {}
  for i = 1, 6 do
    local b = rawget(_G, "MagePlanBuff" .. i)
    if b and b.__shown then table.insert(shown, tostring(rawget(b, "spell"))) end
  end
  print("visas: " .. table.concat(shown, ", "))
end
do
  -- Out of combat: Frost Armor with 2.5 minutes left gets the rebuff heads-up.
  local oldC = C_UnitAuras
  local t0 = GetTime()
  C_UnitAuras = { GetAuraDataByIndex = function(_, i)
    if i == 1 then return { name = "Arcane Intellect", expirationTime = t0 + 1500, duration = 1800 } end
    if i == 2 then return { name = "Frost Armor", expirationTime = t0 + 150, duration = 1800 } end
  end }
  ns.db.rebuffMin = 3
  ns.RefreshBuffWatch()
  local h = rawget(_G, "MagePlanBuffWatch")
  local msg = h and h.msg and h.msg:GetText() or "nil"
  print("rebuff-text: " .. tostring(msg))
  if not tostring(msg):find("Frost Armor") then table.insert(errors, "rebuff reminder missing: " .. tostring(msg)) end
  ns.db.rebuffMin = 0
  ns.RefreshBuffWatch()
  msg = h and h.msg and h.msg:GetText() or "nil"
  print("rebuff av: [" .. tostring(msg) .. "]")
  if tostring(msg):find("Frost Armor") then table.insert(errors, "rebuff reminder shown while off") end
  C_UnitAuras = oldC
end
-- German client: the auras come with German names and must still count (reported on deDE).
-- Modern API only (what WoW Forever uses); the classic mock has no German spell names.
if MODE == "modern" then
  local oldC, oldS = C_UnitAuras, C_Spell
  local t0 = GetTime()
  local de = { [ns.SPELL_IDS["Arcane Intellect"]] = "Arkane Intelligenz", [ns.SPELL_IDS["Frost Armor"]] = "Frostrüstung" }
  local back = { ["Arkane Intelligenz"] = "Arcane Intellect", ["Frostrüstung"] = "Frost Armor" }
  C_Spell = setmetatable({
    GetSpellName = function(id) return de[id] end,
    -- the game knows the spells by their German names on this client
    GetSpellInfo = function(x)
      local info = oldS.GetSpellInfo(back[x] or x)
      if info and back[x] then info = setmetatable({ name = x }, { __index = info }) end
      return info
    end,
  }, { __index = oldS })
  ns.LocReset()
  C_UnitAuras = { GetAuraDataByIndex = function(_, i)
    if i == 1 then return { name = "Arkane Intelligenz", expirationTime = t0 + 1700, duration = 1800 } end
    if i == 2 then return { name = "Frostrüstung", expirationTime = t0 + 1700, duration = 1800 } end
  end }
  ns.db.buffsOff = false; ns.db.rebuffMin = 0
  local function shownDE()
    ns.RefreshBuffWatch()
    local out = {}
    for i = 1, 8 do
      local b = rawget(_G, "MagePlanBuff" .. i)
      if b and b.__shown then out[tostring(rawget(b, "spell"))] = true end
    end
    return out
  end
  local s = shownDE()
  for _, sp in ipairs({ "Arcane Intellect", "Frost Armor" }) do
    if s[sp] then table.insert(errors, "tysk klient: " .. sp .. " visas fast den är på") end
  end
  -- and without the auras both are asked for (so the check above means something)
  local auras = C_UnitAuras
  C_UnitAuras = { GetAuraDataByIndex = function() return nil end }
  s = shownDE()
  if not (s["Arcane Intellect"] and s["Frost Armor"]) then table.insert(errors, "tysk klient: utan buffar visas inte AI/Frost Armor") end
  C_UnitAuras = auras
  C_UnitAuras, C_Spell = oldC, oldS
  ns.LocReset()
  ns.RefreshBuffWatch()
end
-- Scroll of Intellect II (+8) blocks Arcane Intellect rank 2 (+7): no icon. Scroll I (+4) doesn't.
do
  local oldC = C_UnitAuras
  local t0 = GetTime()
  local scroll = 8097
  C_UnitAuras = { GetAuraDataByIndex = function(_, i)
    if i == 1 then return { name = "Intellect", spellId = scroll, expirationTime = t0 + 1700, duration = 1800 } end
    if i == 2 then return { name = "Frost Armor", expirationTime = t0 + 1700, duration = 1800 } end
  end }
  ns.db.buffsOff = false; ns.db.shatterUnlocked = false; ns.db.rebuffMin = 0
  local function AIShown()
    ns.RefreshBuffWatch()
    for i = 1, 8 do local b = rawget(_G, "MagePlanBuff" .. i); if b and b.__shown and rawget(b, "spell") == "Arcane Intellect" then return true end end
    return false
  end
  if AIShown() then table.insert(errors, "skriftrulle: AI efterfrågas fast Scroll of Intellect II (+8) är på") end
  scroll = 8096
  if not AIShown() then table.insert(errors, "skriftrulle: AI efterfrågas inte fast rullen bara ger +4") end
  C_UnitAuras = oldC
end
print("--- Välj buffar ---")
do
  local t = ns.BuffWatchToggles()
  local labels = {}
  for _, x in ipairs(t) do table.insert(labels, x.text()) end
  print("  rutor: " .. table.concat(labels, ", "))
  local after
  for i, f in ipairs(ns.CONFIG_FEATURES or {}) do
    if f.oil then after = ns.CONFIG_FEATURES[i + 1] end
  end
  if not (after and after.key == "MM_OILDUNGEON") then table.insert(errors, "rutan 'Weapon oil only in dungeons' saknas under oljerutan i inställningarna") end
  -- Hide Arcane Intellect: with no buffs on, only the armor icon shows.
  local oldC, oldU = C_UnitAuras, UnitAura
  if C_UnitAuras then C_UnitAuras = { GetAuraDataByIndex = function() end } else UnitAura = function() end end
  ns.db.buffsOff = false; ns.db.shatterUnlocked = false
  t[1].toggle(); ns.RefreshBuffWatch()
  local shown = {}
  for i = 1, 8 do local b = rawget(_G, "MagePlanBuff" .. i); if b and b.__shown then table.insert(shown, tostring(rawget(b, "spell"))) end end
  print("  visas med AI avbockad: " .. table.concat(shown, ", "))
  if table.concat(shown, ","):find("Arcane Intellect", 1, true) then table.insert(errors, "hidden buff still shown") end
  t[1].toggle(); ns.RefreshBuffWatch()
  C_UnitAuras, UnitAura = oldC, oldU
end
print("--- Gruppbuffar ---")
do
  local oldIG, oldUE, oldC, oldU = IsInGroup, UnitExists, C_UnitAuras, UnitAura
  IsInGroup = function() return true end
  UnitExists = function(u) return u == "target" or u == "player" or u == "party1" or u == "party2" end
  UnitIsConnected = function() return true end
  UnitPowerType = function(u) if u == "party2" then return 1 end return 0 end -- party2 = warrior (rage)
  UnitName = function(u) if u == "party1" then return "Jennie" elseif u == "party2" then return "Tank" end return "Me" end
  UnitInRange = function() return true, true end
  -- I have my buffs, Jennie and the warrior have nothing.
  if C_UnitAuras then
    C_UnitAuras = { GetAuraDataByIndex = function(u, i)
      if u == "player" and i == 1 then return { name = "Arcane Intellect", expirationTime = 0 } end
      if u == "player" and i == 2 then return { name = "Frost Armor", expirationTime = 0 } end
    end }
  else
    UnitAura = function(u, i) if u == "player" then
      if i == 1 then return "Arcane Intellect", 0, 0, nil, 0, 0 end
      if i == 2 then return "Frost Armor", 0, 0, nil, 0, 0 end
    end end
  end
  ns.db.buffsOff = false; ns.db.shatterUnlocked = false
  ns.RefreshBuffWatch()
  local shown = {}
  for i = 1, 8 do
    local b = rawget(_G, "MagePlanBuff" .. i)
    if b and b.__shown then table.insert(shown, tostring(rawget(b, "spell")) .. ">" .. tostring(rawget(b, "whoName"))) end
  end
  print("  visas: " .. table.concat(shown, ", "))
  local all = table.concat(shown, ",")
  if not all:find("Jennie", 1, true) then table.insert(errors, "party buff: Jennie missing: " .. all) end
  if all:find("Tank", 1, true) then table.insert(errors, "party buff: Arcane Intellect offered to a rage user") end
  -- Jennie's button: an explicit-target /cast, never a plain spell on "party1".
  local jb
  for i = 1, 8 do local b = rawget(_G, "MagePlanBuff" .. i); if b and b.__shown and rawget(b, "whoName") == "Jennie" then jb = b end end
  local attrs = jb and jb.__attrs or {}
  print("  Jennie: type1=" .. tostring(attrs.type1) .. " macro=" .. tostring(attrs.macrotext1))
  if attrs.type1 ~= "macro" or not tostring(attrs.macrotext1):find("@party1", 1, true) then table.insert(errors, "party buff should cast with an explicit target") end
  -- Out of spell range or in another zone: no icon for them at all.
  local function jennieShown()
    for i = 1, 8 do local b = rawget(_G, "MagePlanBuff" .. i); if b and b.__shown and rawget(b, "whoName") == "Jennie" then return true end end
    return false
  end
  -- Out of range and back: no second alert sound.
  local sounds, oldPlay, oldSound = 0, ns.PlayAlertSound, ns.db.alertSound
  ns.PlayAlertSound = function() sounds = sounds + 1 end
  ns.db.alertSound = "test"
  ns.RefreshBuffWatch()
  local before = sounds
  IsSpellInRange = function() return 0 end
  ns.RefreshBuffWatch()
  IsSpellInRange = nil
  ns.RefreshBuffWatch()
  print("  ljud vid tillbaka i räckhåll: " .. (sounds - before))
  if sounds ~= before then table.insert(errors, "varningsljudet spelades igen när spelaren kom tillbaka i räckhåll") end
  ns.PlayAlertSound, ns.db.alertSound = oldPlay, oldSound
  IsSpellInRange = function() return 0 end
  ns.RefreshBuffWatch()
  print("  utom räckhåll: visas=" .. tostring(jennieShown()))
  if jennieShown() then table.insert(errors, "out of range but still shown") end
  IsSpellInRange = nil
  ns.RefreshBuffWatch()
  if not jennieShown() then table.insert(errors, "back in range but not shown") end
  UnitIsVisible = function(u) return u ~= "party1" end
  ns.RefreshBuffWatch()
  if jennieShown() then table.insert(errors, "in another zone but still shown") end
  UnitIsVisible = nil
  ns.RefreshBuffWatch()
  -- Boss fight: the game hides their buffs (empty list). That's "can't tell", not "missing".
  IsEncounterInProgress = function() return true end
  ns.RefreshBuffWatch()
  if jennieShown() then table.insert(errors, "boss fight: hidden party buffs counted as missing") end
  IsEncounterInProgress = nil
  ns.RefreshBuffWatch()
  if not jennieShown() then table.insert(errors, "after the boss: Jennie's missing buff not shown again") end
  -- Same without IsEncounterInProgress: the ENCOUNTER_START/END events.
  fire("ENCOUNTER_START", 1, "Boss", 1, 5)
  ns.RefreshBuffWatch()
  if jennieShown() then table.insert(errors, "ENCOUNTER_START: hidden party buffs counted as missing") end
  slash("buffdebug")
  fire("ENCOUNTER_END", 1, "Boss", 1, 5, 1)
  ns.RefreshBuffWatch()
  if not jennieShown() then table.insert(errors, "ENCOUNTER_END: Jennie's missing buff not shown again") end
  ns.RunCommand("partybuffs"); ns.RefreshBuffWatch()
  local after = 0
  for i = 1, 8 do local b = rawget(_G, "MagePlanBuff" .. i); if b and b.__shown then after = after + 1 end end
  print("  avstängt: " .. after .. " ikoner")
  if after ~= 0 then table.insert(errors, "party buffs still shown when off") end
  ns.RunCommand("partybuffs")
  IsInGroup, UnitExists, C_UnitAuras, UnitAura = oldIG, oldUE, oldC, oldU
  ns.RefreshBuffWatch()
end
print("--- Gruppmarkeringar ---")
do
  local oldIG, oldUE = IsInGroup, UnitExists
  IsInGroup = function() return true end
  IsInRaid = function() return false end
  UnitExists = function(u) return u == "player" or u == "party1" or u == "party2" end
  UnitName = function(u) if u == "party1" then return "Jennie" elseif u == "party2" then return "Tank" end return "Me" end
  local marks, calls = {}, {}
  GetRaidTargetIndex = function(u) return marks[u] end
  SetRaidTarget = function(u, i)
    table.insert(calls, u .. "=" .. i)
    if marks[u] == i then marks[u] = nil else marks[u] = (i ~= 0) and i or nil end
  end
  ns.db.marks = {}
  local sel = ns.MARK_SELECTORS
  if not sel or #sel ~= 5 then table.insert(errors, "fem markeringar saknas i menyn") else
    sel[1].step(1)                 -- Star: Off -> Me
    sel[2].step(1)                 -- Circle: Off -> party slot 2 (Me has Star)
    sel[5].step(-1); sel[5].step(-1); sel[5].step(-1) -- Moon: Off -> slot 5 -> 4 -> 3
    print("  " .. sel[1].value() .. " / " .. sel[2].value() .. " / " .. sel[5].value())
    if sel[2].value() ~= ns.T("MK_SLOT", 2) or sel[5].value() ~= ns.T("MK_SLOT", 3) then
      table.insert(errors, "markeringar ska följa gruppplatser: " .. sel[2].value() .. " / " .. sel[5].value())
    end
    -- The addon may never set marks itself (protected): only the macro on a click.
    if #calls > 0 then table.insert(errors, "addon anropade SetRaidTarget: " .. table.concat(calls, " ")) end
    local m = ns.PartyMarkMacro()
    print("  makro: " .. m:gsub("\n", " | "))
    if m ~= "/tm [@player] 1\n/tm [@party1] 2\n/tm [@party2] 5" then table.insert(errors, "fel markeringsmakro") end
    -- Its own button, shown in a party, with the macro on a click; nothing in the buff row.
    local mb = rawget(_G, "MagePlanMarkButton")
    ns.UpdateMarkButton()
    if not mb or not mb.__shown then table.insert(errors, "markeringsknappen syns inte i grupp")
    elseif mb.__attrs.type1 ~= "macro" or mb.__attrs.macrotext1 ~= m then table.insert(errors, "markeringsknappen har fel makro: " .. tostring(mb.__attrs.macrotext1)) end
    if mb then pcall(mb.__scripts.OnEnter, mb) end
    ns.RefreshBuffWatch()
    for k = 1, 8 do
      local b = rawget(_G, "MagePlanBuff" .. k)
      if b and b.__shown and b.__attrs and tostring(b.__attrs.macrotext1):find("/tm", 1, true) then table.insert(errors, "markeringar ligger kvar i buffraden") end
    end
    -- The toggle hides the button.
    ns.db.marksOff = true
    ns.UpdateMarkButton()
    if mb and mb.__shown then table.insert(errors, "markeringsknappen syns trots att den är avslagen") end
    ns.db.marksOff = nil
    -- Marks already on: the button stays, with only the missing one in its macro.
    marks.player, marks.party1, marks.party2 = 1, 2, 5
    if ns.PartyMarkMacro() ~= "" then table.insert(errors, "makro trots att alla har sin markering") end
    marks.party1 = nil
    if ns.PartyMarkMacro() ~= "/tm [@party1] 2" then table.insert(errors, "bara den saknade markeringen ska med: " .. ns.PartyMarkMacro()) end
    ns.UpdateMarkButton()
    if not (mb and mb.__shown) then table.insert(errors, "markeringsknappen försvann") end
    -- Going into combat loads "clear and set all", so one click brings every mark back.
    fire("PLAYER_REGEN_DISABLED")
    local cm = mb and mb.__attrs.macrotext1 or ""
    print("  i strid: " .. cm:gsub("\n", " | "))
    if cm ~= "/tm [@player] 0\n/tm [@player] 1\n/tm [@party1] 0\n/tm [@party1] 2\n/tm [@party2] 0\n/tm [@party2] 5" then table.insert(errors, "fel stridsmakro") end
    if #cm > 255 then table.insert(errors, "stridsmakrot är för långt") end
    -- In combat nothing on the button changes.
    InCombatLockdown = function() return true end
    ns.db.marksOff = true; ns.UpdateMarkButton(); ns.db.marksOff = nil
    if not mb.__shown or mb.__attrs.macrotext1 ~= cm then table.insert(errors, "knappen ändrades i strid") end
    InCombatLockdown = function() return false end
    fire("PLAYER_REGEN_ENABLED")
    if #calls > 0 then table.insert(errors, "addon anropade SetRaidTarget: " .. table.concat(calls, " ")) end
    sel[3].step(1)                  -- Diamond: skips taken ones (me, slot 2, slot 3) -> slot 4
    if sel[3].value() ~= ns.T("MK_SLOT", 4) then table.insert(errors, "en spelare fick två markeringar: " .. sel[3].value()) end
    for k = 1, 5 do while sel[k].value() ~= ns.T("CFG_OFF") do sel[k].step(1) end end
    if mb and mb.__shown then table.insert(errors, "knappen syns utan valda markeringar") end
    -- The icons in the settings window: click, right-click, scroll, tooltip.
    local cells = {}
    for _, w in ipairs(allFrames) do if w.item and w.name and tostring(w.item.key):find("^MK_") then cells[#cells + 1] = w end end
    if #cells ~= 5 then table.insert(errors, "settings: " .. #cells .. " markeringsikoner, inte 5") else
      local c = cells[2]
      for _, f in ipairs({ function() c.__scripts.OnClick(c, "LeftButton") end, function() c.__scripts.OnClick(c, "RightButton") end,
        function() c.__scripts.OnMouseWheel(c, -1) end, function() c.__scripts.OnEnter(c) end }) do
        local ok, err = pcall(f); if not ok then table.insert(errors, "markeringsikon: " .. err) end
      end
      print("  ikon Circle: " .. tostring(c.name.__text))
      -- Off -> click: me -> right-click: off -> scroll down: me
      if not tostring(c.name.__text):find(ns.T("MK_ME"), 1, true) then table.insert(errors, "scroll gav fel spelare: " .. tostring(c.name.__text)) end
      c.__scripts.OnClick(c, "RightButton")
    end
  end
  IsInGroup, UnitExists, IsInRaid, SetRaidTarget, GetRaidTargetIndex = oldIG, oldUE, nil, nil, nil
  ns.db.marks = nil
end
print("--- Importera Wowhead-länk ---")
do
  local link = "https://www.wowhead.com/forever/talent-calc/mage/vkndmh05002322302-25500001-0530300031211_t0/2BCEJknM1aaB0BEfffJHMG1Ch2p"
  local ok = ns.ImportTalents(link)
  local n = 0
  for _ in pairs(ns.talents) do n = n + 1 end
  print("  import: " .. tostring(ok) .. ", " .. n .. " poäng, som " .. ns.PlanKey() .. ", 10 = " .. tostring(ns.talents[10]) .. ", 60 = " .. tostring(ns.talents[60]))
  if not ok or n ~= 51 then table.insert(errors, "Wowhead-importen gav " .. n .. " poäng, inte 51") end
  local want = { ["Improved Channeling"] = "5/5", ["Shatter"] = "1/3", ["Pyroblast"] = "1/1", ["Arcane Concentration"] = "3/5" }
  local final = {}
  for _, e in pairs(ns.talents) do local name, r = e:match("^(.-)%s+(%d+/%d+)$"); final[name] = r end
  for name, r in pairs(want) do
    -- final rank is the highest seen
    local best = 0
    for _, e in pairs(ns.talents) do local nm, k = e:match("^(.-)%s+(%d+)/%d+$"); if nm == name and tonumber(k) > best then best = tonumber(k) end end
    if tostring(best) .. "/" .. r:match("/(%d+)") ~= r then table.insert(errors, "Wowhead: " .. name .. " blev " .. best .. ", inte " .. r) end
  end
  if ns.talents[10] ~= "Improved Channeling 1/5" then table.insert(errors, "Wowhead: huvudträdet (Arcane) ska komma först: " .. tostring(ns.talents[10])) end
  if ns.ImportTalents("https://www.wowhead.com/forever/talent-calc/priest/0550-55") then table.insert(errors, "tog emot en priest-länk") end
  ns.ClearImport()
end
print("--- Importera talentsforever-länk ---")
do
  local link = "https://talentsforever.com/mage/60/--053532333121331251-12?b=70888h&d=261111"
  local ok = ns.ImportTalents(link)
  local n = 0
  for _ in pairs(ns.talents) do n = n + 1 end
  print("  import: " .. tostring(ok) .. ", " .. n .. " poäng, 10 = " .. tostring(ns.talents[10]) .. ", 55 = " .. tostring(ns.talents[55]))
  if not ok or n ~= 46 then table.insert(errors, "talentsforever-importen gav " .. n .. " poäng, inte 46") end
  if ns.talents[10] ~= "Improved Frostbolt 1/5" then table.insert(errors, "talentsforever: första poängen: " .. tostring(ns.talents[10])) end
  if ns.ImportTalents("https://talentsforever.com/priest/60/0550-55") then table.insert(errors, "tog emot en priest-länk (talentsforever)") end
  ns.ClearImport()
end
print("--- Importera Icy Veins-länk ---")
do
  local function count() local n = 0 for _ in pairs(ns.talents) do n = n + 1 end return n end
  local ok = ns.ImportTalents("https://www.icy-veins.com/wow-forever/mage-talent-calculator#tc-CCCBBBBBDDDDDEEEFFGHIJMMMLKKONNPPNQQQQQ222224477HHR~70755-d1899b7d")
  print("  frost+arcane: " .. tostring(ok) .. ", " .. count() .. " poäng, 10 = " .. tostring(ns.talents[10]) .. ", 60 = " .. tostring(ns.talents[60]))
  if not ok or count() ~= 51 then table.insert(errors, "Icy Veins-importen gav " .. count() .. " poäng, inte 51") end
  if ns.talents[10] ~= "Precision 1/3" then table.insert(errors, "Icy: första poängen: " .. tostring(ns.talents[10])) end
  if ns.talents[60] ~= "Ice Barrier 1/1" and ns.talents[60] ~= "Arcane Wrath 1/1" and not ns.talents[60] then table.insert(errors, "Icy: sista poängen saknas") end
  ok = ns.ImportTalents("https://www.icy-veins.com/wow-forever/mage-talent-calculator#tc-kkkkklllllmmmmmnnooopppqqqrjj~70755-d1899b7d")
  print("  fire: " .. tostring(ok) .. ", " .. count() .. " poäng, 10 = " .. tostring(ns.talents[10]) .. ", 38 = " .. tostring(ns.talents[38]))
  if not ok or count() ~= 29 then table.insert(errors, "Icy Fire gav " .. count() .. " poäng, inte 29") end
  if ns.talents[10] ~= "Incineration 1/5" or ns.talents[38] ~= "Improved Fire Blast 2/2" then table.insert(errors, "Icy Fire: ordningen stämmer inte") end
  ok = ns.ImportTalents("https://www.icy-veins.com/wow-forever/mage-talent-calculator#tc-kkkkklllllmmmmmnnooopppqqqrjjvvvuttsssxwwwyyyz~70755-d1899b7d")
  print("  fire hela: " .. tostring(ok) .. ", " .. count() .. " poäng, 39 = " .. tostring(ns.talents[39]) .. ", 55 = " .. tostring(ns.talents[55]))
  if not ok or count() ~= 46 then table.insert(errors, "Icy hela Fire gav " .. count() .. " poäng, inte 46") end
  if ns.talents[39] ~= "Master of Elements 1/3" or ns.talents[55] ~= "Combustion 1/1" then table.insert(errors, "Icy Fire: sista åtta stämmer inte") end
  -- Newer link (build 70862): the first Arcane talent is "0" (10/0/41, Wand Specialization 2/2).
  ok = ns.ImportTalents("https://www.icy-veins.com/wow-forever/mage-talent-calculator#tc-CCBBBEEEBBJDDDDMMMDLPPHHHICKKORGNNNQQQQQF0033344666~70862-9566df1f")
  if not ok or count() ~= 51 then table.insert(errors, "Icy 0-länk gav " .. count() .. " poäng, inte 51") end
  if ns.talents[10] ~= "Precision 1/3" or ns.talents[52] ~= "Wand Specialization 2/2"
    or ns.talents[60] ~= "Arcane Concentration 3/5" or ns.talents[50] ~= "Improved Frost Nova 1/2" then
    table.insert(errors, "Icy 0-länk: ordningen stämmer inte: " .. tostring(ns.talents[10]) .. ", " ..
      tostring(ns.talents[50]) .. ", " .. tostring(ns.talents[52]) .. ", " .. tostring(ns.talents[60]))
  end
  if ns.ImportTalents("https://www.icy-veins.com/wow-forever/mage-talent-calculator#tc-0011~70862-1") then
    table.insert(errors, "tog emot en 0-länk med plats 1 (som vi inte har)")
  end
  if ns.ImportTalents("https://www.icy-veins.com/wow-forever/priest-talent-calculator#tc-CCC~1") then table.insert(errors, "tog emot en priest-länk (Icy)") end
  if ns.ImportTalents("https://www.icy-veins.com/wow-forever/mage-talent-calculator#tc-ZZZZZ~1") then table.insert(errors, "tog emot en felaktig Icy-länk") end
  ns.ClearImport()
end
print("--- Teleporter per fraktion ---")
do
  local all = {}
  for _, list in pairs(ns.spells) do for _, n in ipairs(list) do all[n] = true end end
  local want, bad = { "Stormwind", "Ironforge", "Darnassus" }, { "Orgrimmar", "Undercity", "Thunder Bluff" }
  if FACTION == "Horde" then want, bad = bad, want end
  for _, c in ipairs(want) do
    if not all["Teleport: " .. c] then table.insert(errors, "saknar Teleport: " .. c .. " för " .. FACTION) end
  end
  for _, c in ipairs(bad) do
    if all["Teleport: " .. c] then table.insert(errors, "Teleport: " .. c .. " föreslås för " .. FACTION) end
  end
  print("  " .. FACTION .. ": ok")
end
print("--- Förråd: runor ---")
do
  local oldInfo, oldCount = ns.SpellInfo, C_Item and C_Item.GetItemCount
  local known = { ["Conjure Water"] = true, ["Teleport: Stormwind"] = true, ["Portal: Stormwind"] = true }
  ns.SpellInfo = function(s) return known[s] and { name = s } or nil end
  local counts = { [17031] = 0, [17032] = 2, [2288] = 4, [8079] = 20 }
  if C_Item then C_Item.GetItemCount = function(id) return counts[id] or 0 end end
  local oldGIC = rawget(_G, "GetItemCount")
  GetItemCount = function(id) return counts[id] or 0 end
  local line
  for _, p in ipairs(ns.statusProviders) do
    local ok, t = pcall(p.fn)
    if ok and type(t) == "string" and t:find(ns.T("SUP_LINE"), 1, true) then line = t end
  end
  print("  " .. tostring(line and line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
  if not line or not line:find(":20:20|t |cffff60600", 1, true) or not line:find(":20:20|t |cffffd1002", 1, true) then
    table.insert(errors, "förrådsraden visar inte runorna")
  end
  if not line:find(":20:20|t |cff60ff6024", 1, true) then table.insert(errors, "förrådsraden visar inte vattnet som ikon och antal (24)") end
  known["Teleport: Stormwind"], known["Portal: Stormwind"] = nil, nil
  for _, p in ipairs(ns.statusProviders) do
    local ok, t = pcall(p.fn)
    if ok and type(t) == "string" and select(2, t:gsub("|T", "")) > 1 then table.insert(errors, "runor visas utan teleport") end
  end
  ns.SpellInfo = oldInfo
  if C_Item then C_Item.GetItemCount = oldCount end
  GetItemCount = oldGIC
end
print("--- Walk on Air ---")
do
  local oldC, oldU = C_UnitAuras, UnitAura
  local t0 = GetTime()
  if C_UnitAuras then
    C_UnitAuras = { GetAuraDataByIndex = function(_, i)
      if i == 1 then return { name = "Walk on Air", expirationTime = t0 + 2, duration = 10 } end
    end }
  else
    UnitAura = function(_, i) if i == 1 then return "Walk on Air", 0, 0, nil, 10, t0 + 2 end end
  end
  local gf = rawget(_G, "MagePlanGlideFrame")
  for _, w in ipairs(allFrames) do
    if w.__scripts and w.__scripts.OnUpdate and w.__events and w.__events["UNIT_SPELLCAST_SUCCEEDED"] then w.__scripts.OnUpdate(w, 1) end
  end
  local text = ""
  for _, w in ipairs(allFrames) do
    if w.__kind == "FontString" and type(w.__text) == "string" and w.__text:find("LAND") then text = w.__text end
  end
  print("  glide: shown=" .. tostring(gf and gf.__shown) .. " " .. text)
  if not (gf and gf.__shown and text:find("LAND")) then table.insert(errors, "Walk on Air timer: " .. text) end
  C_UnitAuras, UnitAura = oldC, oldU
  for _, w in ipairs(allFrames) do
    if w.__scripts and w.__scripts.OnUpdate and w.__events and w.__events["UNIT_SPELLCAST_SUCCEEDED"] then w.__scripts.OnUpdate(w, 1) end
  end
  print("  efter: shown=" .. tostring(gf and gf.__shown))
end
print("--- Rank-koll utan rank-text (Forever) ---")
do
  local keepLang = MagePlanGlobal.lang
  MagePlanGlobal.lang = "enUS" -- the check looks for English/Swedish words
  local oldSub = GetSpellSubtext
  GetSpellSubtext = function() return "" end
  local levels = { [116] = 4, [7322] = 26 }
  GetSpellLevelLearned = function(id) return levels[id] or 0 end
  local printed = {}
  local oldPrint = ns.Print
  ns.Print = function(m) table.insert(printed, m) end
  ns.RunCommand("ranks", "")
  ns.Print = oldPrint
  local all = table.concat(printed, " | ")
  print("  " .. all)
  if not all:find("Frostbolt") or not all:find("older rank") and not all:find("äldre rank") then
    table.insert(errors, "old rank not found without rank text: " .. all)
  end
  GetSpellSubtext, GetSpellLevelLearned = oldSub, nil
  MagePlanGlobal.lang = keepLang
end
print("--- Väskfönstret öppnas igen efter reload/laddningsskärm ---")
do
  ns.ToggleBags(true)
  local w = _G.MagePlanBags
  w:Hide() -- a /reload or loading screen starts with it closed
  fire("PLAYER_ENTERING_WORLD")
  now = now + 2; runTimers(now)
  if not w:IsShown() then table.insert(errors, "väskfönstret kom inte tillbaka efter reload") end
  ns.ToggleBags(false)
  w:Hide()
  fire("PLAYER_ENTERING_WORLD")
  now = now + 2; runTimers(now)
  if w:IsShown() then table.insert(errors, "väskfönstret öppnades fast det var stängt") end
end
print("--- Gruppbar: vatten och mat till gruppen ---")
do
  local saved = { IsInGroup = IsInGroup, UnitExists = UnitExists, UnitName = UnitName, UnitClass = UnitClass,
    UnitLevel = UnitLevel, UnitIsPlayer = UnitIsPlayer, C_Container = C_Container, C_Item = C_Item, GetItemInfo = GetItemInfo }
  local people = {
    party1 = { "Tank", "WARRIOR", 30 }, party2 = { "Jennie", "PRIEST", 20 }, npc = nil,
  }
  local bag = { [1] = { 8077, 20 }, [2] = { 3772, 20 }, [3] = { 1487, 20 }, [4] = { 2136, 15 }, [5] = { 2136, 20 } }
  local picked, placed, traded = {}, {}, {}
  local cursor = false
  ERR_TRADE_COMPLETE = "Trade complete."
  IsInGroup = function() return true end
  UnitExists = function(u) return u == "player" or people[u] ~= nil end
  UnitIsPlayer = function(u) return u == "player" or people[u] ~= nil end
  UnitName = function(u) local p = people[u]; if p then return p[1] end return "Me" end
  UnitClass = function(u) local p = people[u]; if p then return p[2], p[2] end return "Mage", "MAGE" end
  UnitLevel = function(u) local p = people[u]; if p then return p[3] end return playerLevel end
  C_Item, GetItemInfo = nil, nil
  C_Container = {
    GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
    GetContainerItemInfo = function(b, slot) local i = b == 0 and bag[slot]; if i then return { itemID = i[1], stackCount = i[2] } end end,
    PickupContainerItem = function(b, slot) picked[#picked + 1] = bag[slot][1]; cursor = true end,
  }
  CheckInteractDistance = function() return true end
  InitiateTrade = function(u) traded[#traded + 1] = u end
  GetTradePlayerItemInfo = function(i) if placed[i] then return "x" end end
  ClickTradeButton = function(i) placed[i] = true; cursor = false end
  CursorHasItem = function() return cursor end
  local printed = {}
  local oldPrint = ns.Print
  ns.Print = function(m) printed[#printed + 1] = tostring(m) end
  local function trade(unit)
    people.npc = people[unit]
    placed = {}
    fire("TRADE_SHOW")
    now = now + 1; runTimers(now)
    fire("TRADE_CLOSED")
    fire("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE)
    people.npc = nil
  end
  fire("GROUP_ROSTER_UPDATE")
  ns.RunCommand("trade", "")
  if traded[1] ~= "party1" then table.insert(errors, "gruppbar: första klicket traidade inte party1: " .. tostring(traded[1])) end
  trade("party1")
  if picked[1] ~= 1487 then table.insert(errors, "warrior fick inte mat (1487): " .. tostring(picked[1])) end
  ns.RunCommand("trade", "")
  if traded[2] ~= "party2" then table.insert(errors, "andra klicket traidade inte party2: " .. tostring(traded[2])) end
  trade("party2")
  -- Level 20 priest: not the level 25/35 water, the fullest stack of 2136 (level 15).
  if picked[2] ~= 2136 then table.insert(errors, "fel rank vatten till level 20: " .. tostring(picked[2])) end
  printed = {}
  ns.RunCommand("trade", "")
  if #traded ~= 2 then table.insert(errors, "alla hade fått men en ny trade öppnades") end
  -- Targeting someone gives them another stack.
  UnitExists = function(u) return u == "player" or u == "target" or people[u] ~= nil end
  people.target = people.party2
  ns.RunCommand("trade", "")
  if traded[3] ~= "target" then table.insert(errors, "target fick ingen trade: " .. tostring(traded[3])) end
  people.target = nil
  -- A party member who opens the trade gets one by itself (after a new round).
  now = now + 400
  picked = {}
  trade("party1")
  if picked[1] ~= 1487 then table.insert(errors, "trade från gruppmedlem fylldes inte: " .. tostring(picked[1])) end
  -- With "fill incoming trades" off, a trade someone else opens stays empty, but a trade
  -- started with the bar's button is still filled.
  ns.RunCommand("groupbarauto", "")
  if not ns.db.groupBarManual then table.insert(errors, "groupbarauto slog inte om") end
  now = now + 400
  picked = {}
  trade("party1")
  if picked[1] then table.insert(errors, "manuellt läge: inkommande trade fylldes ändå") end
  ns.RunCommand("trade", "")
  local before = #traded
  people.npc = people.party1
  placed = {}
  fire("TRADE_SHOW")
  now = now + 1; runTimers(now)
  if not picked[1] then table.insert(errors, "manuellt läge: trade startad med knappen fylldes inte") end
  fire("TRADE_CLOSED")
  people.npc = nil
  ns.RunCommand("groupbarauto", "")
  if ns.db.groupBarManual then table.insert(errors, "groupbarauto slog inte tillbaka") end
  print("  " .. table.concat(printed, " | "):sub(1, 200))
  ns.Print = oldPrint
  for k, v in pairs(saved) do _G[k] = v end
  CheckInteractDistance, InitiateTrade, GetTradePlayerItemInfo, ClickTradeButton, CursorHasItem = nil, nil, nil, nil, nil
end
print("--- Rank-koll: knappar över 180 räknas bara med controller ikryssad ---")
do
  local keepLang = MagePlanGlobal.lang
  MagePlanGlobal.lang = "enUS" -- the checks below look for English/Swedish words
  local oldSub, oldActions = GetSpellSubtext, {}
  GetSpellSubtext = function() return "" end
  GetSpellLevelLearned = function(id) return ({ [116] = 4, [7322] = 26 })[id] or 0 end
  for k, v in pairs(actions) do oldActions[k] = v end
  for k in pairs(actions) do actions[k] = nil end
  actions[200] = 116 -- old Frostbolt only on a controller button
  local function Scan()
    local printed = {}
    local oldPrint = ns.Print
    ns.Print = function(m) table.insert(printed, tostring(m)) end
    ns.RunCommand("ranks", "")
    ns.Print = oldPrint
    return table.concat(printed, " | ")
  end
  ns.db.rankController = nil
  if ns.RankControllerOn() then table.insert(errors, "controller är på utan att vara ikryssad") end
  if Scan():find("Frostbolt rank", 1, true) then table.insert(errors, "knapp 200 kollades utan controller") end
  -- 121-144 are the game's own slots (vehicle bar, shaman totem sets): never reported.
  actions[200] = nil; actions[138] = 116
  local s138 = Scan()
  if s138:find("Frostbolt rank", 1, true) or s138:find("138", 1, true) then table.insert(errors, "knapp 138 (spelets totemset) rapporterades") end
  actions[138] = nil; actions[200] = 116
  -- A low rank next to the best rank is on purpose (cheap Arcane Explosion): not reported.
  actions[200] = nil; actions[1] = 116; actions[2] = 7322
  local both = Scan()
  if (both:find("Frostbolt rank", 1, true) or both:find("Frostbolt on button", 1, true) or both:find("Frostbolt på knapp", 1, true)) then table.insert(errors, "rank 1 bredvid bästa ranken rapporterades: " .. both:sub(1, 120)) end
  -- Only the old rank: reported, unless you keep it with /acp ranks keep.
  actions[2] = nil
  local function oldBolt(t) return t:find("Frostbolt rank", 1, true) or t:find("Frostbolt on button", 1, true) or t:find("Frostbolt på knapp", 1, true) end
  if not oldBolt(Scan()) then table.insert(errors, "bara gammal Frostbolt rapporterades inte") end
  ns.RunCommand("ranks", "keep Frostbolt")
  if oldBolt(Scan()) then table.insert(errors, "/ranks keep Frostbolt hjälpte inte") end
  ns.RunCommand("ranks", "keep Frostbolt")
  if not oldBolt(Scan()) then table.insert(errors, "/ranks keep Frostbolt igen ångrade inte") end
  actions[1] = nil; actions[200] = 116
  ns.db.rankController = true
  local all = Scan()
  print("  " .. all:sub(1, 160))
  if not (all:find("controller button 200", 1, true) or all:find("controller-knapp 200", 1, true)) then
    table.insert(errors, "gammal rank på controller-knapp 200 hittades inte: " .. all)
  end
  -- Standard bars off, controller on: only 181-360 count. Both off is refused.
  actions[2] = 116
  ns.RunCommand("rankstandard", "")
  if ns.RankStandardOn() then table.insert(errors, "rankstandard slog inte av") end
  local only = Scan()
  if only:find("button 2 ", 1, true) or only:find("knapp 2 ", 1, true) then table.insert(errors, "knapp 2 kollades fast vanliga bars var av") end
  if not (only:find("controller button 200", 1, true) or only:find("controller-knapp 200", 1, true)) then
    table.insert(errors, "controller-knapp 200 kollades inte med bara controller: " .. only)
  end
  ns.RunCommand("rankcontroller", "")
  if not ns.RankControllerOn() then table.insert(errors, "controller stängdes av fast vanliga bars var av") end
  ns.RunCommand("rankstandard", "")
  if not ns.RankStandardOn() then table.insert(errors, "rankstandard slog inte på") end
  actions[2] = nil
  ns.db.rankController = nil
  for k in pairs(actions) do actions[k] = nil end
  for k, v in pairs(oldActions) do actions[k] = v end
  GetSpellSubtext, GetSpellLevelLearned = oldSub, nil
  MagePlanGlobal.lang = keepLang
end
print("--- Rank-koll med handkontroll (spells bundna direkt) ---")
do
  local printed = {}
  local oldPrint = ns.Print
  ns.Print = function(m) table.insert(printed, tostring(m)) end
  GetBindingKey = function(cmd) if cmd:find("^SPELL ") then return "PADRSHOULDER" end end
  ns.RunCommand("ranks", "")
  local all = table.concat(printed, " | ")
  print("  " .. all)
  if all:find("isn't on any button", 1, true) or all:find("inte ligger på någon knapp", 1, true) then
    table.insert(errors, "bundna spells räknas som saknade: " .. all)
  end
  GetBindingKey = nil
  -- WoW Forever's controller sets: spells the game finds on a button outside slots 1-180,
  -- or that only C_ActionBar knows about, are not missing either.
  local oldAB = rawget(_G, "C_ActionBar")
  C_ActionBar = {
    FindSpellActionButtons = function(id) return { 250 } end,
    IsOnBarOrSpecialBar = function() return true end,
  }
  printed = {}
  ns.RunCommand("ranks", "")
  all = table.concat(printed, " | ")
  print("  kontroller (C_ActionBar): " .. all)
  if all:find("isn't on any button", 1, true) or all:find("inte ligger på någon knapp", 1, true) then
    table.insert(errors, "spells på kontrollerns knappar räknas som saknade: " .. all)
  end
  C_ActionBar = { FindSpellActionButtons = function() return {} end, IsOnBarOrSpecialBar = function() return true end }
  printed = {}
  ns.RunCommand("ranks", "")
  all = table.concat(printed, " | ")
  if all:find("isn't on any button", 1, true) or all:find("inte ligger på någon knapp", 1, true) then
    table.insert(errors, "IsOnBarOrSpecialBar räknas inte: " .. all)
  end
  printed = {}
  ns.RunCommand("ranks", "debug")
  print("  debug: " .. table.concat(printed, " | "):sub(1, 200))
  C_ActionBar = oldAB
  printed = {}
  ns.RunCommand("rankchat", "")
  if not ns.db.rankChatOff then table.insert(errors, "rankchat stängde inte av") end
  fire("ACTIONBAR_SLOT_CHANGED")
  ns.RunCommand("rankchat", "")
  ns.Print = oldPrint
  print("  " .. table.concat(printed, " | "))
end
print("--- Väskgenomgång ---")
do
  methods.SetAttribute = methods.SetAttribute or function(self, k, v) rawset(self, "__attr_" .. k, v) end
  methods.GetAttribute = methods.GetAttribute or function(self, k) return rawget(self, "__attr_" .. k) end
  items[9990] = { "Broken Fang", 0, 5, "", 25, 15 }
  bag[4] = 9990
  local ok, err = pcall(function()
    ns.db.bagAutoOff = nil
    fire("MERCHANT_SHOW")
    local w = rawget(_G, "MagePlanBags")
    if not (w and w.__shown) then table.insert(errors, "väskgenomgången öppnades inte hos försäljaren") return end
    local junk, sell
    for i = 1, 40 do
      local b = rawget(_G, "MagePlanBagLine" .. i)
      if b and b.__shown and b.entry and b.entry.key == "junk" then junk = b end
    end
    if not junk then table.insert(errors, "skräpet syntes inte i väskgenomgången")
    elseif junk:GetAttribute("macrotext1") ~= "/use 0 4" then table.insert(errors, "skräpraden säljer inte: " .. tostring(junk:GetAttribute("macrotext1"))) end
    local sa = rawget(_G, "MagePlanBagSellAll")
    if not (sa and sa.__shown and tostring(sa:GetAttribute("macrotext1")):find("/use 0 4", 1, true)) then table.insert(errors, "sälj-allt-knappen saknas") end
    if junk and junk.__scripts.OnEnter then junk.__scripts.OnEnter(junk) end
    -- Högerklick sparar föremålet: då säljs det inte.
    if junk then junk.__scripts.OnMouseUp(junk, "RightButton") end
    if not (ns.db.bagKeep and ns.db.bagKeep[9990]) then table.insert(errors, "högerklick sparade inte föremålet") end
    if junk and junk:GetAttribute("macrotext1") then table.insert(errors, "sparat föremål kan fortfarande säljas") end
    ns.db.bagKeep = nil
    fire("MERCHANT_CLOSED")
    if w.__shown then table.insert(errors, "väskgenomgången stängdes inte med försäljaren") end
    slash("de")
    if not w.__shown then table.insert(errors, "/de öppnade inte väskgenomgången") end
    for i = 1, 40 do
      local b = rawget(_G, "MagePlanBagLine" .. i)
      if b and b.__shown and b.entry and (b.entry.key == "junk" or b.entry.key == "vendor") and b:GetAttribute("macrotext1") then
        table.insert(errors, "utan försäljare får en rad inte sälja (då tas den på i stället)")
      end
    end
    fire("PLAYER_REGEN_DISABLED")
    if w.__shown then table.insert(errors, "väskgenomgången stängdes inte inför strid") end
    fire("PLAYER_REGEN_ENABLED")
    -- with "show windows in combat" on, it stays open but its buttons do nothing
    if not w.__shown then slash("de") end
    ns.db.combatShow = true
    fire("PLAYER_REGEN_DISABLED")
    if not w.__shown then table.insert(errors, "väskgenomgången göms trots 'visa i combat'") end
    for i = 1, 40 do
      local b = rawget(_G, "MagePlanBagLine" .. i)
      if b and b:GetAttribute("macrotext1") then table.insert(errors, "väskrad har klickaktion i strid") end
    end
    fire("PLAYER_REGEN_ENABLED"); now = now + 1; runTimers(now)
    ns.db.combatShow = nil
    if not w.__shown then table.insert(errors, "väskgenomgången försvann efter strid med 'visa i combat'") end
    slash("de")
    print("  rader: " .. (function() local n = 0; for i = 1, 40 do local b = rawget(_G, "MagePlanBagLine" .. i); if b and b.__shown then n = n + 1 end end; return n end)())
  end)
  if not ok then table.insert(errors, "väskgenomgång: " .. tostring(err)) end
  bag[4] = nil
end
-- Eating and drinking bar: shows while a Food/Drink buff is on, says which, hides with the tick box off.
do
  local function ticks() for _, w in ipairs(allFrames) do if w.__scripts.OnUpdate then pcall(w.__scripts.OnUpdate, w, 0.2) end end end
  local oldC, oldUnlock = C_UnitAuras, ns.db.shatterUnlocked
  local t0, buffs = GetTime(), {}
  C_UnitAuras = setmetatable({ GetAuraDataByIndex = function(_, i) return buffs[i] end }, { __index = oldC })
  ns.db.shatterUnlocked, ns.db.eatBarOff = nil, nil
  local ok, err = pcall(function()
    local ef = rawget(_G, "MagePlanEatFrame")
    if not ef then table.insert(errors, "ätbar: ramen skapades inte") return end
    ticks()
    if ef.__shown then table.insert(errors, "ätbar: syns fast du varken äter eller dricker") end
    buffs = { { name = "Drink", expirationTime = t0 + 18, duration = 30 } }
    ticks()
    local now = ns.EatingNow()
    if not ef.__shown or now.eat or not (now.drink and now.drink[1] > 15 and now.drink[1] <= 18) then
      table.insert(errors, "ätbar: bara Drink visas inte rätt: " .. tostring(now.eat) .. " " .. tostring(now.drink and now.drink[1]))
    end
    -- food and drink are two timers that run out at different times
    buffs = { { name = "Food", expirationTime = t0 + 10, duration = 30 }, { name = "Drink", expirationTime = t0 + 25, duration = 30 } }
    now = ns.EatingNow()
    if not (now.eat and now.drink and math.abs(now.eat[1] - 10) < 1 and math.abs(now.drink[1] - 25) < 1) then
      table.insert(errors, "ätbar: mat och dryck har inte egna timers: " .. tostring(now.eat and now.eat[1]) .. " / " .. tostring(now.drink and now.drink[1]))
    end
    -- the % at the end of the rows: readable health counted here, hidden mana written by the game
    do
      local oldH, oldHM, oldP, oldPP = rawget(_G, "UnitHealth"), rawget(_G, "UnitHealthMax"), rawget(_G, "UnitPower"), rawget(_G, "UnitPowerPercent")
      UnitHealth, UnitHealthMax = function() return 150 end, function() return 200 end
      UnitPower = function() return nil end
      UnitPowerPercent = function() return 42 end
      methods.SetFormattedText = methods.SetFormattedText or function(self, f, ...) self.__text = string.format(f, ...) end
      ticks()
      local hp, mp
      for _, w in ipairs(allFrames) do
        local t = rawget(w, "__text")
        if type(t) == "string" then
          if t == "75%" then hp = true end
          if t == "42%" then mp = true end
        end
      end
      if not hp then table.insert(errors, "ätbar: hälsa-% (75%) visas inte") end
      if not mp then table.insert(errors, "ätbar: mana-% från spelet (42%) visas inte") end
      UnitHealth, UnitHealthMax, UnitPower, UnitPowerPercent = oldH, oldHM, oldP, oldPP
    end
    -- Buff food: Well Fed lands while you eat -> one ping and gold text on the food row.
    do
      local pings = 0
      local oldPS = rawget(_G, "PlaySound")
      PlaySound = function() pings = pings + 1 end
      buffs = { { name = "Food", expirationTime = t0 + 20, duration = 30 } }
      ticks()
      buffs = { { name = "Food", expirationTime = t0 + 19, duration = 30 }, { name = "Well Fed", expirationTime = t0 + 900, duration = 900 } }
      ticks(); ticks()
      if pings ~= 1 then table.insert(errors, "well fed: väntade 1 ping, fick " .. pings) end
      local gold
      for _, w in ipairs(allFrames) do
        local t = rawget(w, "__text")
        if type(t) == "string" and t:find(ns.T("EAT_WELLFED"), 1, true) then gold = true end
      end
      if not gold then table.insert(errors, "well fed: texten syns inte på matraden") end
      buffs = {}
      ticks()
      PlaySound = oldPS
    end
    -- "Food & Drink" counts for both
    buffs = { { name = "Food & Drink", expirationTime = t0 + 20, duration = 30 } }
    now = ns.EatingNow()
    if not (now.eat and now.drink) then table.insert(errors, "ätbar: Food & Drink räknas inte för båda") end
    -- Bandage: the channel first (works in combat), then the Recently Bandaged wait; own tick box.
    do
      local oldCh = rawget(_G, "UnitChannelInfo")
      local chan
      UnitChannelInfo = function() if chan then return "First Aid", "", "", (t0 - 2) * 1000, (t0 + 6) * 1000 end end
      buffs = {}
      chan = true
      local b = ns.BandageNow()
      if not (b and not b.wait and math.abs(b[1] - 6) < 0.5 and math.abs(b[2] - 8) < 0.5) then table.insert(errors, "bandage: kanalen läses inte: " .. tostring(b and b[1])) end
      ticks()
      if not ef.__shown then table.insert(errors, "bandage: raden syns inte när du bandagerar") end
      chan = nil
      local oldGet = C_UnitAuras.GetAuraDataByIndex
      C_UnitAuras.GetAuraDataByIndex = function(_, i, filter)
        if filter == "HARMFUL" and i == 1 then return { name = "Recently Bandaged", expirationTime = t0 + 45, duration = 60 } end
      end
      b = ns.BandageNow()
      if not (b and b.wait and math.abs(b[1] - 45) < 0.5) then table.insert(errors, "bandage: Recently Bandaged-väntan läses inte: " .. tostring(b and b[1])) end
      slash("bandagebar"); ticks()
      if ef.__shown or not ns.db.bandageBarOff then table.insert(errors, "bandage: /acp bandagebar stänger inte av") end
      slash("bandagebar")
      C_UnitAuras.GetAuraDataByIndex = oldGet
      UnitChannelInfo = oldCh
    end
    slash("eatbar"); ticks()
    if ef.__shown or not ns.db.eatBarOff then table.insert(errors, "ätbar: /acp eatbar stänger inte av") end
    slash("eatbar")
    buffs = {}
    ticks()
    if ef.__shown then table.insert(errors, "ätbar: syns kvar när du slutat") end
  end)
  if not ok then table.insert(errors, "ätbar: " .. tostring(err)) end
  C_UnitAuras, ns.db.shatterUnlocked = oldC, oldUnlock
end
-- Range icon: shown with an enemy target, coloured by the game's range answer.
do
  local function ticks() for _, w in ipairs(allFrames) do if w.__scripts.OnUpdate then pcall(w.__scripts.OnUpdate, w, 0.2) end end end
  local oldCS, oldUnlock = C_Spell, ns.db.shatterUnlocked
  local inRange = false
  C_Spell = setmetatable({ IsSpellInRange = function(id, u) return inRange end }, { __index = oldCS })
  ns.db.shatterUnlocked = nil; ns.db.rangeOff = nil
  local ok, err = pcall(function()
    local rf = rawget(_G, "MagePlanRangeFrame")
    if not rf then table.insert(errors, "räckvidd: ikonen skapades inte") return end
    ticks()
    if not rf.__shown then table.insert(errors, "räckvidd: ikonen syns inte med fientligt mål") end
    if ns.RangeCheck(ns.RangeSpell()) ~= false then table.insert(errors, "räckvidd: utom räckhåll blev inte false") end
    inRange = true
    if ns.RangeCheck(ns.RangeSpell()) ~= true then table.insert(errors, "räckvidd: inom räckhåll blev inte true") end
    slash("range"); ticks()
    if rf.__shown then table.insert(errors, "räckvidd: /acp range döljer inte ikonen") end
    slash("range"); slash("rangedebug")
  end)
  if not ok then table.insert(errors, "räckvidd: " .. tostring(err)) end
  C_Spell, ns.db.shatterUnlocked = oldCS, oldUnlock
end
-- Comprehend Scroll: undeciphered scrolls get their own group with a read macro.
do
  items[211780] = { "Scroll: KWYJIBO", 1, 10, "", 1, 0, 0, 15 }
  items[213543] = { "Scroll: UPDOG", 1, 30, "", 1, 0, 0, 15 }
  bag[5], bag[6] = 211780, 213543
  local oldIPS = rawget(_G, "IsPlayerSpell")
  local ok, err = pcall(function()
    local list = ns.BagScan()
    if #list.scroll ~= 0 then table.insert(errors, "tyda: rullar listas utan Comprehend Scroll") end
    IsPlayerSpell = function(id) return id == 1296017 end
    GetNumSkillLines = function() return 1 end
    GetSkillLineInfo = function() return "Comprehension", false, false, 20, 0, 0, 300 end
    list = ns.BagScan()
    if #list.scroll ~= 2 then table.insert(errors, "tyda: väntade 2 rullar, fick " .. #list.scroll) return end
    for _, e in ipairs(list.scroll) do
      if e.id == 211780 and e.low then table.insert(errors, "tyda: KWYJIBO borde gå att läsa på 20") end
      if e.id == 213543 and not e.low then table.insert(errors, "tyda: UPDOG kräver 50") end
    end
    for _, k in ipairs({ "junk", "vendor" }) do
      for _, e in ipairs(list[k]) do if ns.SCROLLS[e.id] then table.insert(errors, "tyda: rulle hamnade i " .. k) end end
    end
    slash("de"); slash("de")
    local found
    for i = 1, 40 do
      local b = rawget(_G, "MagePlanBagLine" .. i)
      local m = b and b.__shown and b.entry and b.entry.id == 211780 and b:GetAttribute("macrotext1")
      if m then found = m end
    end
    if not (found and found:find("/use 0 5", 1, true)) then table.insert(errors, "tyda: radens makro saknas: " .. tostring(found)) end
  end)
  if not ok then table.insert(errors, "tyda: " .. tostring(err)) end
  GetNumSkillLines, GetSkillLineInfo = nil, nil
  IsPlayerSpell = oldIPS
  bag[5], bag[6] = nil, nil
end
do
  if not ns.HasGlide() then table.insert(errors, "Skyborne borde ha Walk on Air") end
  local oldRace = UnitRace
  UnitRace = function() return "Human", "Human", 1 end
  if ns.HasGlide() then table.insert(errors, "Human ska inte ha Walk on Air") end
  UnitRace = function() return "Windshaper", "SkyborneHorde", 31 end
  if not ns.HasGlide() then table.insert(errors, "Windshaper borde ha Walk on Air") end
  UnitRace = oldRace
end
do
  local mm
  for _, w in ipairs(allFrames) do if w.__scripts.OnClick and rawget(w, "__name") and tostring(w.__name):find("Minimap") then mm = w end end
  local bw = rawget(_G, "MagePlanBags")
  if bw then bw:Hide() end
  if mm then
    mm.__scripts.OnClick(mm, "MiddleButton")
    if not (bw and bw.__shown) then table.insert(errors, "mittenklick öppnade inte väskgenomgången") end
  else table.insert(errors, "hittade inte minimapknappen") end
  slash("bagbutton"); slash("bagbutton")
end
do
  local t = ns.PROF_TRAINERS.Tailoring[125]
  if not (ns.Tx(t) or ""):find("^Georgio Bolero %(Stormwind%) / Charles Worth %(Dalaran%)") then table.insert(errors, "Alliance fick fel tränare: " .. tostring(ns.Tx(t))) end
  local old = UnitFactionGroup
  UnitFactionGroup = function() return "Horde", "Horde" end
  if not (ns.Tx(t) or ""):find("^Josef Gregorian %(Undercity%)") or (ns.Tx(t) or ""):find("Dalaran") then table.insert(errors, "Horde fick fel tränare: " .. tostring(ns.Tx(t))) end
  if ns.Tx(ns.HERB_ZONES[1].zones):find("Elwynn", 1, true) then table.insert(errors, "Horde fick Alliance-zoner") end
  local e110; for _, st in ipairs(ns.ROUTES.Enchanting) do if st.from == 110 then e110 = st end end
  if not (e110 and e110.note) or ns.Tx(e110.note):find("Kithas", 1, true) == nil then table.insert(errors, "Horde fick fel formel-försäljare") end
  UnitFactionGroup = old
  for prof, r in pairs(ns.ROUTES) do
    for _, st in ipairs(r) do
      for _, m in ipairs(st.mats) do if not m[1] or m[1] == 0 then table.insert(errors, "saknat item-ID: " .. prof .. " " .. tostring(m[3])) end end
    end
  end
  print("  tränare A/H och item-ID:n kollade")
  -- Every trainer has a position, and a click on the trainer row moves the arrow to the next one.
  for prof, ranks in pairs(ns.PROF_TRAINERS) do
    for rank, e in pairs(ranks) do
      for _, side in ipairs({ e.A, e.H }) do
        for part in side:gmatch("[^/]+") do
          local name = part:match("^%s*(.-)%s*%(")
          if name ~= "Annora" and not ns.TRAINER_POS[name] then table.insert(errors, "tränare utan plats: " .. tostring(name)) end
        end
      end
    end
  end
  do
    local ar = rawget(_G, "MagePlanArrow")
    local seen = {}
    for i = 1, 3 do
      ns.WayToTrainer("Alchemy", 50)
      ar = rawget(_G, "MagePlanArrow")
      seen[i] = ar and ar.title.__text or "?"
    end
    print("  tränarpil: " .. table.concat(seen, " | "))
    if not (seen[1] ~= seen[2] and seen[2] ~= seen[3] and seen[3] ~= seen[1]) then table.insert(errors, "tränarklick bläddrade inte mellan tränarna: " .. table.concat(seen, " | ")) end
    if not ns.CanWayToTrainer("Alchemy", 50) or ns.CanWayToTrainer("Alchemy", 51) then table.insert(errors, "CanWayToTrainer fel") end
    -- Right-click also opens the map on the trainer's map (profession and class trainer).
    do
      local opened = {}
      local oO, oC = OpenWorldMap, InCombatLockdown
      OpenWorldMap = function(m) opened[#opened + 1] = m end
      InCombatLockdown = function() return false end
      ns.WayToTrainer("Herbalism", 50, true)
      ns.WayToClassTrainer(true)
      ns.WayToTrainer("Herbalism", 50)
      OpenWorldMap, InCombatLockdown = oO, oC
      print("  karta öppnad för: " .. table.concat(opened, ", "))
      if #opened ~= 2 then table.insert(errors, "högerklick öppnade inte kartan rätt antal gånger: " .. #opened) end
    end
    -- With a known position the nearest trainer comes first (Darnassus here), then the others in order of distance.
    local oW, oP = ns.WorldPos, ns.PlayerWorldPos
    local dist = { [1453] = 100, [1455] = 50, [1457] = 1 } -- Stormwind, Ironforge, Darnassus
    ns.WorldPos = function(map, x, y) return 1, dist[map] or 999, 0 end
    ns.PlayerWorldPos = function() return 1, 0, 0 end
    ns.ClearWaypoint()
    local near = {}
    local now0 = GetTime and GetTime() or 0
    for i = 1, 3 do
      ns.WayToTrainer("Tailoring", 50)
      local a2 = rawget(_G, "MagePlanArrow")
      near[i] = (a2 and a2.title.__text or "?"):match("– (.+)$") or "?"
    end
    ns.WorldPos, ns.PlayerWorldPos = oW, oP
    print("  närmast först: " .. table.concat(near, " | "))
    if near[1] ~= "Darnassus" or near[2] ~= "Ironforge" or near[3] ~= "Stormwind" then table.insert(errors, "tränare inte närmast-först: " .. table.concat(near, " | ")) end
  end
  -- Class trainer arrow: your class, your faction, three different ones on repeated clicks.
  do
    local mages = {}
    for _, t in ipairs(ns.CLASS_TRAINERS) do if t[1] == "MAGE" then mages[t[2]] = t end end
    local seenT = {}
    for i = 1, 3 do
      ns.WayToClassTrainer()
      local ar = rawget(_G, "MagePlanArrow")
      local who = ar and ar.title.__text and ar.title.__text:match("^(.-) – ")
      seenT[i] = who or "?"
      if not (who and mages[who]) then table.insert(errors, "klassläraren är inte en mage-lärare: " .. tostring(ar and ar.title.__text)) end
      if who and mages[who] and mages[who][6] == "H" then table.insert(errors, "Alliance fick Horde-lärare: " .. who) end
    end
    print("  klasslärare A: " .. table.concat(seenT, " | "))
    if seenT[1] == seenT[2] or seenT[2] == seenT[3] then table.insert(errors, "klasslärarklick bläddrade inte: " .. table.concat(seenT, " | ")) end
    -- With a position the nearest trainer comes first: distance = the x coordinate in this mock.
    do
      local oW, oP = ns.WorldPos, ns.PlayerWorldPos
      ns.WorldPos = function(map, x, y) return 1, x, 0 end
      ns.PlayerWorldPos = function() return 1, 0, 0 end
      local best
      for _, t in ipairs(ns.CLASS_TRAINERS) do
        if t[1] == "MAGE" and (not t[6] or t[6]:find("A", 1, true)) and (not best or t[4] < best[4]) then best = t end
      end
      ns.WayToClassTrainer(); ns.WayToClassTrainer(); ns.WayToClassTrainer(); ns.WayToClassTrainer()
      local ar2 = rawget(_G, "MagePlanArrow")
      local first4 = ar2 and ar2.title.__text and ar2.title.__text:match("^(.-) – ")
      ns.WorldPos, ns.PlayerWorldPos = oW, oP
      print("  närmaste klasslärare: " .. tostring(best and best[2]) .. " (fjärde klicket: " .. tostring(first4) .. ")")
      if not best then table.insert(errors, "ingen Alliance mage-lärare") end
    end
    local old = UnitFactionGroup
    UnitFactionGroup = function() return "Horde", "Horde" end
    wipeTrainerTurn = true
    ns.WayToClassTrainer()
    local ar = rawget(_G, "MagePlanArrow")
    local who = ar and ar.title.__text and ar.title.__text:match("^(.-) – ")
    print("  klasslärare H: " .. tostring(who))
    if not (who and mages[who]) or mages[who][6] == "A" then table.insert(errors, "Horde fick Alliance-lärare: " .. tostring(who)) end
    UnitFactionGroup = old
  end
end
-- AH prices from Auctioneer or TSM when Auctionator isn't there.
do
  items[9993] = { "Green Gloves", 2, 10, "INVTYPE_HAND", 50000, 4, nil, 0, 2 }
  local link = "|Hitem:9993|h[Green Gloves]|h"
  local oldAuc, oldTSM, oldA = rawget(_G, "AucAdvanced"), rawget(_G, "TSM_API"), rawget(_G, "Auctionator")
  Auctionator = nil
  if ns.HasAHPrices() then table.insert(errors, "AH-priser: säger att ett AH-addon finns utan något") end
  AucAdvanced = { API = { GetMarketValue = function(l) if tostring(l):find("item:9993", 1, true) then return 70000, 12 end end } }
  local r = ns.Evaluate(link, false)
  if not (r and r.ah == 70000) then table.insert(errors, "AH-priser: Auctioneer-priset användes inte: " .. tostring(r and r.ah)) end
  AucAdvanced = nil
  TSM_API = { GetCustomPriceValue = function(src, item) if src == "dbmarket" and item == "i:9993" then return 80000 end end }
  r = ns.Evaluate(link, false)
  if not (r and r.ah == 80000) then table.insert(errors, "AH-priser: TSM-priset användes inte: " .. tostring(r and r.ah)) end
  if not ns.HasAHPrices() then table.insert(errors, "AH-priser: TSM räknas inte som AH-addon") end
  AucAdvanced, TSM_API, Auctionator = oldAuc, oldTSM, oldA
end
print("--- Enchanter: DE som alternativ ---")
do
  -- Gröna stövlar som säljer för mer än materialen: säljraden står kvar,
  -- men en enchanter kan alt-klicka för att disenchanta.
  items[9992] = { "Green Boots", 2, 10, "INVTYPE_FEET", 50000, 4, nil, 0, 2 }
  local oldSkill = ns.GetProfSkill
  ns.GetProfSkill = function(p) if p == "Enchanting" then return 150 end return oldSkill(p) end
  local r = ns.Evaluate("|Hitem:9992|h[Green Boots]|h", false)
  print("  enchanter: " .. tostring(r and r.best.key) .. ", kan DE " .. tostring(r and r.canDE))
  if not (r and r.best.key == "vendor" and r.canDE) then table.insert(errors, "grön utrustning: väntade sälj med DE-möjlighet") end
  local ok, err = pcall(function()
    methods.SetAttribute = methods.SetAttribute or function(self, k, v) rawset(self, "__attr_" .. k, v) end
    methods.GetAttribute = methods.GetAttribute or function(self, k) return rawget(self, "__attr_" .. k) end
    bag[4] = 9992
    fire("MERCHANT_SHOW")
    if not (rawget(_G, "MagePlanBags") and rawget(_G, "MagePlanBags").__shown) then slash("de") end
    ns.RefreshBags()
    local row
    for i = 1, 40 do
      local b = rawget(_G, "MagePlanBagLine" .. i)
      if b and b.__shown and b.entry and b.entry.id == 9992 then row = b end
    end
    if not row then table.insert(errors, "stövlarna syns inte i väskgenomgången") return end
    print("  rad: " .. tostring(row.entry.key) .. " klick=" .. tostring(row:GetAttribute("macrotext1")) .. " alt=" .. tostring(row:GetAttribute("alt-macrotext1")))
    if row.entry.key ~= "vendor" then table.insert(errors, "stövlarna borde ligga under sälj") end
    if not tostring(row:GetAttribute("macrotext1")):find("^/use") then table.insert(errors, "klick säljer inte stövlarna") end
    if not tostring(row:GetAttribute("alt-macrotext1")):find("Disenchant", 1, true) then table.insert(errors, "alt-klick disenchantar inte") end
    -- Utan Enchanting: inget alt-klick.
    ns.GetProfSkill = function(p) if p == "Enchanting" then return nil end return oldSkill(p) end
    ns.RefreshBags()
    for i = 1, 40 do
      local b = rawget(_G, "MagePlanBagLine" .. i)
      if b and b.__shown and b.entry and b.entry.id == 9992 and b:GetAttribute("alt-macrotext1") then
        table.insert(errors, "alt-klick DE utan Enchanting")
      end
    end
    fire("MERCHANT_CLOSED")
  end)
  if not ok then table.insert(errors, "enchanter-test: " .. tostring(err)) end
  bag[4] = nil
  ns.GetProfSkill = oldSkill
end
-- Flyttbeskedet till AllClassPlan (/mp allclass)
do
  slash("allclass")
  local d = StaticPopupDialogs and StaticPopupDialogs.MAGEPLAN_ALLCLASS
  if StaticPopupDialogs and not (d and d.text and d.text:find("AllClassPlan", 1, true) and d.text:find("Zodac", 1, true)) then
    table.insert(errors, "flyttbeskedet visades inte") end
  if ns.retired then table.insert(errors, "MagePlan klev åt sidan utan AllClassPlan") end
  print("  flyttbesked: " .. tostring(d and d.text and d.text:sub(1, 60)))
end
-- Easter egg: need på en roll
-- Someone needs on a roll: a die tumbles in (once, then a pause).
do
  LOOT_ROLL_NEED = "%s has selected Need for: %s"
  LOOT_ROLL_NEED_SELF = "You have selected Need for: %s"
  now = now + 20; runTimers(now)
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "Bob Realm has selected Need for: [Sword]")
  if not (ns.lastEggLine or ""):find("Bob", 1, true) then table.insert(errors, "need-roll gav ingen easter egg: " .. tostring(ns.lastEggLine)) end
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "Ann has selected Need for: [Axe]")
  if not ns.lastEggLine then table.insert(errors, "need-roll direkt efter en annan gav ingen egg (ingen spärr ska finnas)") end
  now = now + 20; runTimers(now)
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "Ann has selected Greed for: [Axe]")
  if ns.lastEggLine then table.insert(errors, "greed gav easter egg") end
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "You have selected Need for: [Axe]")
  if not ns.lastEggLine then table.insert(errors, "egen need gav ingen easter egg") end
  print("  need-rad: " .. tostring(ns.lastEggLine))
  -- the result line only (what the game really sends), plain and with links
  now = now + 20; runTimers(now)
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "Need Roll - 55 for [Sword] by Cat")
  if not (ns.lastEggLine or ""):find("Cat", 1, true) then table.insert(errors, "need-resultatrad gav ingen easter egg: " .. tostring(ns.lastEggLine)) end
  now = now + 20; runTimers(now)
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "Need Roll - 55 for |cff9d9d9d|Hitem:3000:0|h[Ogre Loincloth]|h|r by |cffc41f3b|Hplayer:Dan-Realm:1:LOOT|h[Dan]|h|r")
  if not (ns.lastEggLine or ""):find("Dan", 1, true) then table.insert(errors, "need-resultatrad med lankar gav ingen easter egg: " .. tostring(ns.lastEggLine)) end
  now = now + 20; runTimers(now)
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "Greed Roll - 55 for [Sword] by Cat")
  if ns.lastEggLine then table.insert(errors, "greed-resultatrad gav easter egg") end
end
-- Easter egg: 100 (need = det stora), 67 (six seven), även vanlig /roll 1-100
do
  LOOT_ROLL_ROLLED_NEED = "Need Roll - %d for %s by %s"
  LOOT_ROLL_ROLLED_GREED = "Greed Roll - %d for %s by %s"
  RANDOM_ROLL_RESULT = "%s rolls %d (%d-%d)"
  local function egg(ev, msg)
    now = now + 10; runTimers(now)
    ns.lastEggLine = nil
    fire(ev, msg)
    return ns.lastEggLine
  end
  local function isOne(line, key, n)
    for i = 1, n do if line == ns.T(key .. i, "Bob") then return true end end
    return false
  end
  local l = egg("CHAT_MSG_LOOT", "Need Roll - 100 for |cff1eff00|Hitem:1:0|h[Sword]|h|r by Bob")
  if not isOne(l, "EM_N100_", 2) then table.insert(errors, "need 100 gav fel egg: " .. tostring(l)) end
  print("  need 100: " .. tostring(l))
  l = egg("CHAT_MSG_LOOT", "Greed Roll - 100 for [Sword] by Bob")
  if not isOne(l, "EM_R100_", 2) then table.insert(errors, "greed 100 gav fel egg: " .. tostring(l)) end
  l = egg("CHAT_MSG_LOOT", "Greed Roll - 99 for [Sword] by Bob")
  if l then table.insert(errors, "greed 99 gav egg: " .. tostring(l)) end
  l = egg("CHAT_MSG_LOOT", "Need Roll - 67 for [Sword] by Bob")
  if l ~= ns.T("EM_67", "Bob") then table.insert(errors, "67 gav fel egg: " .. tostring(l)) end
  print("  67: " .. tostring(l))
  l = egg("CHAT_MSG_SYSTEM", "Bob rolls 100 (1-100)")
  if not isOne(l, "EM_R100_", 2) then table.insert(errors, "/roll 100 gav fel egg: " .. tostring(l)) end
  l = egg("CHAT_MSG_SYSTEM", "Bob rolls 100 (1-1000)")
  if l then table.insert(errors, "/roll 100 av 1000 gav egg") end
  l = egg("CHAT_MSG_SYSTEM", "Bob rolls 67 (1-100)")
  if l ~= ns.T("EM_67", "Bob") then table.insert(errors, "/roll 67 gav fel egg: " .. tostring(l)) end
  l = egg("CHAT_MSG_LOOT", "Greed Roll - 1 for [Sword] by Bob")
  if not isOne(l, "EM_R1_", 2) then table.insert(errors, "roll 1 gav fel egg: " .. tostring(l)) end
  print("  1: " .. tostring(l))
  l = egg("CHAT_MSG_SYSTEM", "Bob rolls 1 (1-100)")
  if not isOne(l, "EM_R1_", 2) then table.insert(errors, "/roll 1 gav fel egg: " .. tostring(l)) end
  -- a 100 straight after a 1 (no time passes in between) is a different roll: it still gets its egg
  ns.lastEggLine = nil
  fire("CHAT_MSG_SYSTEM", "Bob rolls 1 (1-100)")
  ns.lastEggLine = nil
  fire("CHAT_MSG_SYSTEM", "Bob rolls 100 (1-100)")
  if not isOne(ns.lastEggLine, "EM_R100_", 2) then table.insert(errors, "100 direkt efter en 1 gav fel egg: " .. tostring(ns.lastEggLine)) end
  -- the real client: item and player are links, with colour codes
  local item = "|cff9d9d9d|Hitem:3000:0|h[Ogre Loincloth]|h|r"
  local function plink(n) return "|cffc41f3b|Hplayer:" .. n .. "-Realm:123:LOOT|h[" .. n .. "]|h|r" end
  l = egg("CHAT_MSG_LOOT", "Need Roll - 1 for " .. item .. " by " .. plink("Adiliniel"))
  if l ~= ns.T("EM_R1_1", "Adiliniel") and l ~= ns.T("EM_R1_2", "Adiliniel") then table.insert(errors, "roll 1 med spelarlänk gav fel egg: " .. tostring(l)) end
  print("  1 (länkar): " .. tostring(l))
  l = egg("CHAT_MSG_LOOT", "Greed Roll - 67 for " .. item .. " by " .. plink("Adiliniel"))
  if l ~= ns.T("EM_67", "Adiliniel") then table.insert(errors, "67 med spelarlänk gav fel egg: " .. tostring(l)) end
  l = egg("CHAT_MSG_LOOT", "Need Roll - 1 for " .. item .. " by |Hplayer:Bob-Realm:5|h[Bob]|h")
  if not isOne(l, "EM_R1_", 2) then table.insert(errors, "roll 1 med enkel spelarlänk gav fel egg: " .. tostring(l)) end
  l = egg("CHAT_MSG_SYSTEM", "Bob rolls 1 (1-2)")
  if l then table.insert(errors, "/roll 1 av 2 gav egg") end
  egg("CHAT_MSG_SYSTEM", "Bob rolls 100 (1-100)")
  ns.lastEggLine = nil
  fire("CHAT_MSG_SYSTEM", "Bob rolls 100 (1-100)")
  if not ns.lastEggLine then table.insert(errors, "100-egg uteblev vid ny roll direkt efter en annan (ingen spärr ska finnas)") end
end

-- Fönster göms i strid (standard) och kommer tillbaka; med "visa i combat" står de kvar
do
  local n = #ns.combatWindows
  if n < 3 then table.insert(errors, "för få fönster registrerade för strid: " .. n) end
  local a, b, c = ns.combatWindows[1], ns.combatWindows[2], ns.combatWindows[3]
  a:Show(); b:Show(); c:Hide()
  fire("PLAYER_REGEN_DISABLED")
  if a:IsShown() or b:IsShown() then table.insert(errors, "fönster göms inte i strid") end
  fire("PLAYER_REGEN_ENABLED")
  if not a:IsShown() or not b:IsShown() then table.insert(errors, "fönster kom inte tillbaka efter strid") end
  if c:IsShown() then table.insert(errors, "stängt fönster dök upp efter strid") end
  -- opened during the fight: stays; closed by you during the fight: not brought back
  fire("PLAYER_REGEN_DISABLED")
  c:Show()
  b:Show(); b:Hide() -- reopened and closed again by you
  fire("PLAYER_REGEN_ENABLED")
  if not c:IsShown() then table.insert(errors, "fönster öppnat i strid försvann") end
  if b:IsShown() then table.insert(errors, "fönster som du stängde i strid kom tillbaka") end
  if not a:IsShown() then table.insert(errors, "fönster a kom inte tillbaka (andra striden)") end
  -- the toggle
  ns.db.combatShow = nil
  pcall(SlashCmdList[next(SlashCmdList)], "combatwin")
  if not ns.db.combatShow then table.insert(errors, "/mp combatwin slog inte på") end
  fire("PLAYER_REGEN_DISABLED")
  if not a:IsShown() or not c:IsShown() then table.insert(errors, "fönster göms i strid fast 'visa i combat' är på") end
  fire("PLAYER_REGEN_ENABLED")
  pcall(SlashCmdList[next(SlashCmdList)], "combatwin")
  if ns.db.combatShow then table.insert(errors, "/mp combatwin slog inte av") end
  a:Hide(); b:Hide(); c:Hide()
end

-- Easter egg: någon plockar blomma (alla, inte bara Faithlezz). Bara den egna addonen slår tärningen
-- (standard 10 %) och säger till gruppen (L:FLOWER); de andra visar bara när meddelandet kommer.
do
  local oldUN, oldGroup, oldRaid, oldCSpell, oldGII = UnitName, IsInGroup, IsInRaid, C_Spell, GetItemInfoInstant
  local me = "Faithlezz" -- the character the test is "playing"
  UnitName = function(u)
    if u == "player" then return me, nil elseif u == "party1" then return "Faithlezz", "Realm" end
    return oldUN(u)
  end
  IsInGroup = function() return true end
  IsInRaid = function() return false end
  LOOT_ITEM_SELF = "You receive loot: %s."
  GetItemInfoInstant = function(id) if id == 2449 then return id, "Trade Goods", "Herb", "", 1, 7, 9 end return id, "Trade Goods", "Cloth", "", 1, 7, 5 end
  local oldSend, sent = C_ChatInfo.SendAddonMessage, {}
  C_ChatInfo.SendAddonMessage = function(pfx, m, ch) if pfx == "ZodacPlan" and m == "L:FLOWER" then table.insert(sent, ch) end end
  local function step() now = now + 20; runTimers(now); ns.lastEggLine = nil end
  local function cast(unit, id) step(); fire("UNIT_SPELLCAST_START", unit, "guid", id); return ns.lastEggLine end
  local herb = "|cffffffff|Hitem:2449:0:0|h[Earthroot]|h|rx2"
  local function loot(text) step(); fire("CHAT_MSG_LOOT", text); return ns.lastEggLine end
  local function msg(text, sender, ch) step(); fire("CHAT_MSG_ADDON", "ZodacPlan", text, ch or "PARTY", sender); return ns.lastEggLine end
  local function isEgg(key, l, who)
    for i = 1, 3 do if l == ns.T(key .. "_" .. i, who or "Faithlezz") then return true end end
    return false
  end
  local function isFlower(l, who) return isEgg("EM_FLOWER", l, who) end
  -- default chance is 10 %
  ns.db.flowerChance = nil
  math.randomseed(7)
  local hits, picks = 0, 1000
  for i = 1, picks do if cast("player", 2366) then hits = hits + 1 end end
  print("  blomma standard-chans: " .. hits .. " av " .. picks)
  if hits < picks * 0.06 or hits > picks * 0.14 then table.insert(errors, "standardchansen (10%) gav " .. hits .. " av " .. picks) end
  -- 0 % never, 100 % always (and tells the group each time)
  ns.db.flowerChance = 0
  for i = 1, 20 do if cast("player", 2366) then table.insert(errors, "0% gav ändå ett flower-egg") end end
  ns.db.flowerChance = 100
  sent = {}
  local l = cast("player", 2366)
  if not isFlower(l) then table.insert(errors, "egen blomma gav inget egg: " .. tostring(l)) end
  print("  blomma: " .. tostring(l))
  if #sent ~= 1 or sent[1] ~= "PARTY" then table.insert(errors, "egen blomma skickade L:FLOWER fel: " .. table.concat(sent, ",")) end
  -- one pick, one roll, one message (10 s)
  ns.lastEggLine = nil
  now = now + 3; runTimers(now)
  fire("UNIT_SPELLCAST_START", "player", "guid", 2366)
  if ns.lastEggLine or #sent ~= 1 then table.insert(errors, "andra blomman inom 10 s gav nytt egg/meddelande") end
  fire("CHAT_MSG_LOOT", "You receive loot: " .. herb .. ".")
  if ns.lastEggLine or #sent ~= 1 then table.insert(errors, "loot-raden direkt efter casten gav dubbelt") end
  l = cast("player", 2366)
  if not isFlower(l) or #sent ~= 2 then table.insert(errors, "blomma efter 20 s gav inget egg/meddelande") end
  -- raid
  IsInRaid = function() return true end
  cast("player", 2366)
  if sent[#sent] ~= "RAID" then table.insert(errors, "blomma i raid skickades fel: " .. tostring(sent[#sent])) end
  IsInRaid = function() return false end
  -- not herbs, not you
  if cast("player", 7322) then table.insert(errors, "Frostbolt gav blom-egg") end
  if cast("target", 2366) then table.insert(errors, "casten på target gav egg") end
  if cast("party1", 2366) then table.insert(errors, "andras cast ska inte slå tärningen/visa egg") end
  -- the herb spell by its (translated) name
  C_Spell = { GetSpellName = function(id) if id == 2366 or id == 99366 then return "Kräuterkunde" end end }
  l = cast("player", 99366)
  if not isFlower(l) then table.insert(errors, "blomma via spellnamn gav inget egg: " .. tostring(l)) end
  C_Spell = oldCSpell
  -- channeled gathering too
  step(); fire("UNIT_SPELLCAST_CHANNEL_START", "player", "guid", 2366)
  if not isFlower(ns.lastEggLine) then table.insert(errors, "kanaliserad blomma gav inget egg") end
  -- a secret spell id: no egg, no error
  step()
  local oldIS = issecretvalue
  issecretvalue = function(v) return v == "SECRET" end
  fire("UNIT_SPELLCAST_START", "player", "guid", "SECRET")
  issecretvalue = oldIS
  if ns.lastEggLine then table.insert(errors, "hemligt spell-id gav egg") end
  -- your own loot line (when the cast wasn't seen): herbs only
  n = #sent
  l = loot("You receive loot: " .. herb .. ".")
  if not isFlower(l) or #sent ~= n + 1 then table.insert(errors, "egen herb-loot gav inget egg/meddelande: " .. tostring(l)) end
  l = loot("You receive loot: |Hitem:2589:0|h[Linen Cloth]|h.")
  if l then table.insert(errors, "eget tyg gav blom-egg") end
  l = loot("Faithlezz Nightwhisper receives loot: " .. herb .. ".")
  if l then table.insert(errors, "andras loot-rad ska inte ge egg (bara L:FLOWER)") end
  -- one pick, several signs, one roll: the cast loses, the loot line must not roll again
  ns.db.flowerChance = 0
  cast("player", 2366)
  ns.db.flowerChance = 100
  fire("CHAT_MSG_LOOT", "You receive loot: " .. herb .. ".")
  if ns.lastEggLine then table.insert(errors, "samma blomma slog tärningen två gånger") end
  ns.db.flowerChance = nil
  -- the others: they only show it when her message arrives (also from far away)
  me = "Bob"
  l = msg("L:FLOWER", "Faithlezz-Realm")
  if not isFlower(l) then table.insert(errors, "L:FLOWER från Faithlezz gav inget egg: " .. tostring(l)) end
  ns.lastEggLine = nil
  now = now + 3; runTimers(now)
  fire("CHAT_MSG_ADDON", "ZodacPlan", "L:FLOWER", "PARTY", "Faithlezz-Realm")
  if ns.lastEggLine then table.insert(errors, "L:FLOWER inom 10 s gav nytt egg") end
  -- anyone in the group, not only Faithlezz
  l = msg("L:FLOWER", "Dora-Realm")
  if not isFlower(l, "Dora") then table.insert(errors, "L:FLOWER från Dora gav inget egg: " .. tostring(l)) end
  l = msg("E:FLOWER", "Faithlezz-Realm", "WHISPER")
  if l then table.insert(errors, "E:FLOWER (som emote) gav egg") end
  ns.db.flowerChance = 100
  l = cast("party1", 2366)
  if l then table.insert(errors, "andra klienter ska inte slå egen tärning") end
  l = loot("Faithlezz Nightwhisper receives loot: " .. herb .. ".")
  if l then table.insert(errors, "andra klienter visade egg från loot-raden") end
  ns.db.flowerChance = nil
  -- your own herb cast as anyone (Bob) rolls and tells the group too
  ns.db.flowerChance = 100
  sent = {}
  l = cast("player", 2366)
  if not isFlower(l, "Bob") or #sent ~= 1 then table.insert(errors, "Bobs egen blomma gav inget egg/meddelande: " .. tostring(l)) end
  ns.db.flowerChance = nil
  -- it is you again, as Faithlezz: your own echo doesn't show twice
  me = "Faithlezz"
  l = msg("L:FLOWER", "Faithlezz-Realm")
  if l then table.insert(errors, "mitt eget L:FLOWER-eko gav egg") end
  -- Mining (10 %) and skinning (2 %): the same, with their own message and text.
  do
    local oreSent = {}
    local oldS = C_ChatInfo.SendAddonMessage
    C_ChatInfo.SendAddonMessage = function(pfx, m, ch) if pfx == "ZodacPlan" then table.insert(oreSent, m) end end
    math.randomseed(11)
    for _, t in ipairs({ { "ORE", 2575, "oreChance", 10, "EM_ORE" }, { "SKIN", 8613, "skinChance", 2, "EM_SKIN" } }) do
      local egg, spell, key, pct, text = t[1], t[2], t[3], t[4], t[5]
      ns.db[key] = nil
      -- the default chance, with the dice pinned: just under it hits, just over it misses
      local oldRandom = math.random
      local function roll(x) math.random = function() return x end; local r = cast("player", spell); math.random = oldRandom; return r end
      if not roll((pct - 0.5) / 100) then table.insert(errors, egg .. ": slag under standardchansen (" .. pct .. "%) gav inget egg") end
      if roll((pct + 0.5) / 100) then table.insert(errors, egg .. ": slag över standardchansen (" .. pct .. "%) gav ändå egg") end
      print(string.format("  %s standard-chans: %d%%", egg, pct))
      ns.db[key] = 100
      oreSent = {}
      l = cast("player", spell)
      if not isEgg(text, l, me) or oreSent[1] ~= "L:" .. egg then table.insert(errors, egg .. ": egen cast gav inget egg/meddelande: " .. tostring(l) .. " " .. tostring(oreSent[1])) end
      ns.db[key] = 0
      if cast("player", spell) then table.insert(errors, egg .. ": 0% gav ändå egg") end
      ns.db[key] = nil
      l = msg("L:" .. egg, "Carl-Realm")
      if not isEgg(text, l, "Carl") then table.insert(errors, egg .. ": L:" .. egg .. " från gruppen gav inget egg: " .. tostring(l)) end
    end
    -- ore from your own loot line counts, leather doesn't (it drops from normal loot too)
    GetItemInfoInstant = function(id)
      if id == 2770 then return id, "Trade Goods", "Metal & Stone", "", 1, 7, 7 end
      if id == 2318 then return id, "Trade Goods", "Leather", "", 1, 7, 6 end
      return id, "Trade Goods", "Cloth", "", 1, 7, 5
    end
    ns.db.oreChance, ns.db.skinChance = 100, 100
    l = loot("You receive loot: |Hitem:2770:0|h[Copper Ore]|h.")
    if not isEgg("EM_ORE", l, me) then table.insert(errors, "ORE: egen malm-loot gav inget egg: " .. tostring(l)) end
    l = loot("You receive loot: |Hitem:2318:0|h[Light Leather]|h.")
    if l then table.insert(errors, "SKIN: läder i loot-raden ska inte ge egg") end
    ns.db.oreChance, ns.db.skinChance = nil, nil
    -- the herb cast doesn't give an ore egg, and the other way round
    ns.db.oreChance, ns.db.flowerChance = 100, 0
    l = cast("player", 2366)
    if l then table.insert(errors, "örtcast gav malm-egg: " .. tostring(l)) end
    ns.db.oreChance, ns.db.flowerChance = nil, nil
    -- rare finds: always, to the group ("G:<id>"), and from the group; unknown ids are ignored
    local function isRare(l, who, item)
      for i = 1, 3 do if l == ns.T("EM_RARE_" .. i, who, item) then return true end end
      return false
    end
    ns.db.oreChance = 0
    oreSent = {}
    l = loot("You receive loot: |Hitem:13468:0|h[Black Lotus]|h.")
    if not isRare(l, me, "Black Lotus") then table.insert(errors, "RARE: egen Black Lotus gav inget egg: " .. tostring(l)) end
    if oreSent[1] ~= "G:13468" then table.insert(errors, "RARE: skickade fel meddelande: " .. tostring(oreSent[1])) end
    -- Two switches: emote eggs off leaves the gathering ones on, and the other way round.
    ns.db.eggsOff = true
    l = msg("G:13468", "Dora-Realm")
    if not isRare(l, "Dora", "Black Lotus") then table.insert(errors, "RARE: emote-ägg av stängde också insamlings-äggen") end
    ns.db.eggsOff, ns.db.gatherEggsOff = nil, true
    step(); ns.lastEggLine = nil
    l = msg("G:12363", "Eve-Realm")
    if l then table.insert(errors, "RARE: insamlings-äggen av men G: visades ändå") end
    ns.db.gatherEggsOff = nil
    l = loot("You receive loot: |Hitem:12363:0|h[Arcane Crystal]|h.")
    if not isRare(l, me, "Arcane Crystal") then table.insert(errors, "RARE: egen Arcane Crystal gav inget egg: " .. tostring(l)) end
    ns.db.oreChance = nil
    fire("CHAT_MSG_LOOT", "You receive loot: |Hitem:12363:0|h[Arcane Crystal]|h.")
    l = loot("Bob receives loot: |Hitem:13468:0|h[Black Lotus]|h.")
    if l then table.insert(errors, "RARE: andras loot-rad ska inte ge egg") end
    l = msg("G:13468", "Carl-Realm")
    if not isRare(l, "Carl", "Black Lotus") then table.insert(errors, "RARE: G:13468 från gruppen gav inget egg: " .. tostring(l)) end
    l = msg("G:2589", "Carl-Realm")
    if l then table.insert(errors, "RARE: okänt föremål i G: gav egg") end
    l = msg("G:13468", "Faithlezz-Realm")
    if l then table.insert(errors, "RARE: mitt eget G:-eko gav egg") end
    -- the preview takes turns, and each item shows its own picture
    local seen = {}
    for _, w in ipairs({ "egg rare", "egg rare", "egg lotus", "egg crystal" }) do
      step(); ns.lastEggLine = nil
      pcall(SlashCmdList.MAGEPLAN, w)
      seen[#seen + 1] = tostring(ns.lastRareIcon)
    end
    if seen[1] == seen[2] then table.insert(errors, "RARE: /egg rare två gånger gav samma bild: " .. seen[1]) end
    if not seen[3]:find("BlackLotus", 1, true) then table.insert(errors, "RARE: egg lotus gav fel bild: " .. seen[3]) end
    if not seen[4]:find("Topaz_01", 1, true) then table.insert(errors, "RARE: egg crystal gav fel bild: " .. seen[4]) end
    C_ChatInfo.SendAddonMessage = oldS
  end
  -- the command
  local slash = SlashCmdList and SlashCmdList[next(SlashCmdList)]
  if slash then
    slash("flowerchance 35"); if ns.db.flowerChance ~= 35 then table.insert(errors, "/flowerchance 35 satte " .. tostring(ns.db.flowerChance)) end
    slash("flowerchance 500"); if ns.db.flowerChance ~= 100 then table.insert(errors, "/flowerchance 500 klampades inte") end
    slash("orechance 20"); if ns.db.oreChance ~= 20 then table.insert(errors, "/orechance 20 satte " .. tostring(ns.db.oreChance)) end
    slash("skinchance 5"); if ns.db.skinChance ~= 5 then table.insert(errors, "/skinchance 5 satte " .. tostring(ns.db.skinChance)) end
    ns.db.flowerChance, ns.db.oreChance, ns.db.skinChance = nil, nil, nil
  end
  -- the hidden preview always shows
  UnitName = oldUN
  C_ChatInfo.SendAddonMessage = oldSend
  ns.lastEggLine = nil
  pcall(SlashCmdList[next(SlashCmdList)], "egg flower")
  if not isFlower(ns.lastEggLine, UnitName("player")) then table.insert(errors, "/mp egg flower visade inget: " .. tostring(ns.lastEggLine)) end
  for _, t in ipairs({ { "ore", "EM_ORE" }, { "malm", "EM_ORE" }, { "skin", "EM_SKIN" } }) do
    ns.lastEggLine = nil
    now = now + 5; runTimers(now)
    pcall(SlashCmdList[next(SlashCmdList)], "egg " .. t[1])
    if not isEgg(t[2], ns.lastEggLine, UnitName("player")) then table.insert(errors, "/mp egg " .. t[1] .. " visade inget: " .. tostring(ns.lastEggLine)) end
  end
  GetItemInfoInstant = oldGII
  IsInGroup, IsInRaid = oldGroup, oldRaid
end

-- Roll-egg: din egen addon säger till gruppen (L:<EGG>), de andras visar den även om de inte ser raden
do
  local oldGroup, oldRaid = IsInGroup, IsInRaid
  IsInGroup = function() return true end
  IsInRaid = function() return false end
  local sent = {}
  local oldSend = C_ChatInfo.SendAddonMessage
  C_ChatInfo.SendAddonMessage = function(pfx, m, ch) if pfx == "ZodacPlan" and m:find("^L:") then table.insert(sent, m .. ">" .. tostring(ch)) end end
  local function step() now = now + 20; runTimers(now); ns.lastEggLine = nil end
  -- you press Need (the button): egg for you, and the group is told
  step()
  RollOnLoot(5, 1)
  if not (ns.lastEggLine or ""):find("Me", 1, true) then table.insert(errors, "eget Need-klick gav inget egg: " .. tostring(ns.lastEggLine)) end
  if sent[1] ~= "L:NEED>PARTY" then table.insert(errors, "eget Need-klick skickade: " .. table.concat(sent, ",")) end
  -- the chat line for the same need a moment later: no second egg, no second message
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "You have selected Need for: [Axe]")
  if ns.lastEggLine or #sent ~= 1 then table.insert(errors, "Need-raden direkt efter klicket gav dubbelt egg/meddelande") end
  -- greed / pass do nothing
  step()
  RollOnLoot(5, 2); RollOnLoot(5, 0)
  if ns.lastEggLine then table.insert(errors, "greed/pass-klick gav egg") end
  -- your own 67 roll: egg + L:SIXSEVEN
  step()
  fire("CHAT_MSG_SYSTEM", "Me rolls 67 (1-100)")
  if not ns.lastEggLine or sent[#sent] ~= "L:SIXSEVEN>PARTY" then table.insert(errors, "egen 67 skickades inte: " .. tostring(sent[#sent])) end
  -- someone else's roll in chat: shown, never re-sent
  local n = #sent
  step()
  fire("CHAT_MSG_SYSTEM", "Bob rolls 100 (1-100)")
  if not ns.lastEggLine or #sent ~= n then table.insert(errors, "annans roll skickades vidare") end
  -- the message from the roller's addon: egg, once, even if the line is seen too
  local function msg(text, sender)
    step()
    fire("CHAT_MSG_ADDON", "ZodacPlan", text, "PARTY", sender)
    return ns.lastEggLine
  end
  local l = msg("L:NEED", "Bob-Realm")
  if not (l or ""):find("Bob", 1, true) then table.insert(errors, "L:NEED från Bob gav inget egg: " .. tostring(l)) end
  ns.lastEggLine = nil
  fire("CHAT_MSG_LOOT", "Bob has selected Need for: [Axe]")
  if ns.lastEggLine then table.insert(errors, "Bobs Need-rad efter L:NEED gav dubbelt egg") end
  l = msg("L:SIXSEVEN", "Cat-Realm")
  if l ~= ns.T("EM_67", "Cat") then table.insert(errors, "L:SIXSEVEN gav fel egg: " .. tostring(l)) end
  l = msg("L:NEED100", "Cat-Realm")
  if not l then table.insert(errors, "L:NEED100 gav inget egg") end
  l = msg("L:NEED", "Me-Realm")
  if l then table.insert(errors, "mitt eget L:NEED-eko gav egg") end
  l = msg("L:FLOWERX", "Cat-Realm")
  if l then table.insert(errors, "okänt L:-meddelande gav egg") end
  l = msg("L:PARTY", "Cat-Realm")
  if l then table.insert(errors, "L:PARTY (ej roll-egg) gav egg") end
  -- raid
  IsInRaid = function() return true end
  step(); RollOnLoot(6, 1)
  if sent[#sent] ~= "L:NEED>RAID" then table.insert(errors, "Need i raid skickades fel: " .. tostring(sent[#sent])) end
  -- alone: nothing is sent
  IsInGroup = function() return false end
  n = #sent
  step(); RollOnLoot(7, 1)
  if #sent ~= n then table.insert(errors, "Need utan grupp skickade") end
  -- eggs off: nothing
  ns.db.eggsOff = true
  IsInGroup = function() return true end
  step(); RollOnLoot(8, 1)
  l = msg("L:NEED", "Bob-Realm")
  ns.db.eggsOff = nil
  if ns.lastEggLine or #sent ~= n then table.insert(errors, "eggs off men roll-egg visades/skickades") end
  C_ChatInfo.SendAddonMessage = oldSend
  IsInGroup, IsInRaid = oldGroup, oldRaid
end

-- Lägereldsprat: knappen syns bara med lägerelds-buffen, ett klick /says en replik.
do
  local said = {}
  local oldSend, oldCI, oldUA = rawget(_G, "SendChatMessage"), C_ChatInfo, C_UnitAuras
  SendChatMessage = function(msg, chan) said[#said + 1] = { msg, chan } end
  C_ChatInfo = nil
  local fire = false
  C_UnitAuras = { GetAuraDataBySpellName = function(u, n) if fire and u == "player" and n == "Campfire Nearby" then return { name = n } end end,
    GetAuraDataByIndex = function() return nil end }
  local unlocked = ns.db.shatterUnlocked
  ns.db.shatterUnlocked = false
  ns.RefreshCampfire()
  local b = rawget(_G, "MagePlanCampfireButton")
  if not b then table.insert(errors, "lägereldsknappen finns inte")
  else
    if b.__shown then table.insert(errors, "lägereldsknappen syns utan eld") end
    fire = true
    ns.RefreshCampfire()
    if not b.__shown then table.insert(errors, "lägereldsknappen syns inte vid elden") end
    b.__scripts.OnClick(b, "LeftButton")
    b.__scripts.OnClick(b, "LeftButton") -- inom 6 s: ingen ny replik
    if #said ~= 1 or said[1][2] ~= "SAY" then table.insert(errors, "lägereldsklick sa inte exakt en /say: " .. #said) end
    print("  lägereld: " .. tostring(said[1] and said[1][1]))
    ns.db.campfireOff = true; ns.RefreshCampfire()
    if b.__shown then table.insert(errors, "lägereldsknappen syns fast avslagen") end
    ns.db.campfireOff = nil
  end
  -- Alla repliker: inga kvarlämnade %-platshållare, under 255 tecken, inget %target% utan mål.
  for i = 1, 400 do
    local t = ns.CampfireLine()
    if not t then table.insert(errors, "CampfireLine gav nil"); break end
    if t:find("%%%a+%%") then table.insert(errors, "platshållare kvar: " .. t); break end
    if #t > 255 then table.insert(errors, "för lång replik: " .. t); break end
    if t:find("friend, you look like") then table.insert(errors, "mål-replik utan mål: " .. t); break end
  end
  for _, c in ipairs({ "MAGE", "PRIEST", "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "WARLOCK", "SHAMAN", "DRUID" }) do
    if not (ns.CAMPFIRE_LINES.class[c] and #ns.CAMPFIRE_LINES.class[c] >= 5) then table.insert(errors, "klassrepliker saknas: " .. c) end
  end
  -- German client: German lines (and German fallback words), English when the player picks it.
  do
    local oldLoc, oldZone = GetLocale, GetZoneText
    local de = {}
    for _, list in pairs(ns.CAMPFIRE_LINES_deDE) do
      for k, v in pairs(list) do
        if type(v) == "string" then de[v] = true else for _, l in ipairs(v) do de[l] = true end end
      end
    end
    local function isDE(t)
      for l in pairs(de) do
        local parts = {}
        for piece in (l .. "%x%"):gmatch("(.-)%%%a+%%") do parts[#parts + 1] = (piece:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0")) end
        local p = "^" .. table.concat(parts, ".-") .. "$"
        if t:find(p) then return true end
      end
    end
    GetLocale = function() return "deDE" end
    GetZoneText = function() return "" end
    ns.db.campfireEnglish = nil
    local german, english = 0, 0
    for i = 1, 300 do
      local t = ns.CampfireLine()
      if not t then table.insert(errors, "tysk lägereld: nil"); break end
      if t:find("%%%a+%%") then table.insert(errors, "tysk lägereld, platshållare kvar: " .. t); break end
      if #t > 255 then table.insert(errors, "tysk lägereld, för lång: " .. t); break end
      if t:find("these lands", 1, true) then table.insert(errors, "tysk lägereld med engelskt reservord: " .. t); break end
      if isDE(t) then german = german + 1 else english = english + 1 end
    end
    if english > 0 or german == 0 then table.insert(errors, "tysk klient: " .. english .. " engelska och " .. german .. " tyska rader") end
    -- the mage jokes only in the mage list; the shared lists talk about armor, not robes
    for cat, list in pairs(ns.CAMPFIRE_LINES_deDE) do
      if cat ~= "class" then
        for _, l in ipairs(list) do
          if l:find("Magierin") or l:find("meine Robe") or l:find("Heldin") then table.insert(errors, "tysk delad rad för magiker: " .. l) end
        end
      end
    end
    for _, c in ipairs({ "MAGE", "PRIEST", "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "WARLOCK", "SHAMAN", "DRUID" }) do
      if not (ns.CAMPFIRE_LINES_deDE.class[c] and #ns.CAMPFIRE_LINES_deDE.class[c] >= 5) then table.insert(errors, "tyska klassrepliker saknas: " .. c) end
    end
    slash("campfire english")
    if not ns.db.campfireEnglish then table.insert(errors, "campfire english slog inte på engelska") end
    local t = ns.CampfireLine()
    if t and isDE(t) then table.insert(errors, "engelska valt men tysk rad: " .. t) end
    slash("campfire english")
    if ns.db.campfireEnglish then table.insert(errors, "campfire english slog inte av engelska") end
    GetLocale, GetZoneText = oldLoc, oldZone
  end
  SendChatMessage, C_ChatInfo, C_UnitAuras = oldSend, oldCI, oldUA
  ns.db.shatterUnlocked = unlocked
  ns.RefreshCampfire()
end
print("--- Vapenolja i buff-vakten ---")
do
  methods.SetAttribute = methods.SetAttribute or function(self, k, v) rawset(self, "__attr_" .. k, v) end
  methods.GetAttribute = methods.GetAttribute or function(self, k) return rawget(self, "__attr_" .. k) end
  local oldInv, oldW = GetInventoryItemLink, GetWeaponEnchantInfo
  local function Icons()
    ns.db.buffsOff = false; ns.db.shatterUnlocked = false; ns.db.buffHide = nil
    ns.RefreshBuffWatch()
    local out = {}
    for i = 1, 8 do
      local b = rawget(_G, "MagePlanBuff" .. i)
      if b and b.__shown and b.GetAttribute and tostring(b:GetAttribute("macrotext1")):find("^/use item:") then table.insert(out, b:GetAttribute("macrotext1")) end
    end
    return out
  end
  GetWeaponEnchantInfo = function() return false, 0, 0, 0, false, 0, 0, 0 end
  items[2210] = { "Gnarled Staff", 2, 20, "INVTYPE_2HWEAPON", 100, 2, nil, 0, 10 }
  items[20749] = { "Brilliant Wizard Oil", 1, 45, "", 10, 0, nil, 0, 8 }
  items[20746] = { "Lesser Wizard Oil", 1, 25, "", 10, 0, nil, 0, 8 }
  GetInventoryItemLink = function(u, slot) if slot == 16 then return "|Hitem:2210|h[Staff]|h" end return oldInv(u, slot) end
  local got = Icons()
  if #got ~= 0 then table.insert(errors, "olja visas utan olja i väskan") end
  bag[5] = 20746
  got = Icons()
  print("  olja: " .. table.concat(got, " | "))
  if #got ~= 1 or got[1] ~= "/use item:20746\n/use 16" then table.insert(errors, "fel oljemakro: " .. table.concat(got, "|")) end
  bag[6] = 20749
  got = Icons()
  if got[1] ~= "/use item:20749\n/use 16" then table.insert(errors, "bästa oljan väljs inte: " .. tostring(got[1])) end
  -- Bara i dungeons: ute i världen ingen ikon, inne i en dungeon syns den.
  local oldII = IsInInstance
  ns.RunCommand("oildungeon", "")
  IsInInstance = function() return false, "none" end
  if #Icons() ~= 0 then table.insert(errors, "olja visas ute i världen fast 'bara i dungeons' är på") end
  IsInInstance = function() return true, "party" end
  if #Icons() ~= 1 then table.insert(errors, "olja visas inte i en dungeon") end
  ns.RunCommand("oildungeon", "")
  IsInInstance = oldII
  if ns.db.oilInstance then table.insert(errors, "oildungeon slår inte av igen") end
  -- Manablade (mage-scroll) på vapnet: spelet säger "förstärkt", men oljan saknas ändå.
  local oldTI = C_TooltipInfo
  C_TooltipInfo = C_TooltipInfo or {}
  local wlines = { "Hypnotic Blade", "Main Hand", "Manablade (7 min)", "Durability 59 / 65" }
  C_TooltipInfo.GetInventoryItem = function() local o = {} for _, t in ipairs(wlines) do o[#o + 1] = { leftText = t } end return { lines = o } end
  GetWeaponEnchantInfo = function() return true, 420000, 0, 0, false, 0, 0, 0 end
  if #Icons() ~= 1 then table.insert(errors, "Manablade på vapnet döljer olje-ikonen") end
  wlines = { "Hypnotic Blade", "Manablade (7 min)", "Lesser Wizard Oil (25 min)" }
  if #Icons() ~= 0 then table.insert(errors, "olja + Manablade: ikonen visas fast oljan sitter på") end
  -- Another client language: the imbue's name is unknown, the oil is known by its item name.
  local oldEn = ns.IsEnglishClient
  ns.IsEnglishClient = function() return false end
  wlines = { "Hypnotic Blade", "Manaklinge (7 Min.)" }
  if #Icons() ~= 1 then table.insert(errors, "annat språk: okänd mage-imbue döljer olje-ikonen") end
  wlines = { "Hypnotic Blade", "Manaklinge (7 Min.)", "Lesser Wizard Oil (25 Min.)" }
  if #Icons() ~= 0 then table.insert(errors, "annat språk: oljan känns inte igen på sitt namn") end
  ns.IsEnglishClient = oldEn
  wlines = { "Hypnotic Blade", "(17.5 damage per second)", "(2) Set: whatever" }
  GetWeaponEnchantInfo = function() return false, 0, 0, 0, false, 0, 0, 0 end
  if #Icons() ~= 1 then table.insert(errors, "parentesrader i tooltipen räknas som olja") end
  C_TooltipInfo.GetInventoryItem = nil
  C_TooltipInfo = oldTI
  -- Redan olja på vapnet: ingen ikon.
  GetWeaponEnchantInfo = function() return true, 1500000, 0, 0, false, 0, 0, 0 end
  if #Icons() ~= 0 then table.insert(errors, "olja visas fast vapnet har olja") end
  bag[6] = nil
  bag[5] = nil
  GetInventoryItemLink, GetWeaponEnchantInfo = oldInv, oldW
end
print("--- Setbonus i uppgraderingskollen ---")
do
  ITEM_MOD_SPELL_POWER = ITEM_MOD_SPELL_POWER or "Erhöht Zaubermacht um %d."
  items[6100] = { "Set Gloves", 2, 22, "INVTYPE_HAND", 400, 4, 1, 2, 1, 20, 77 }
  items[6101] = { "Set Robe", 2, 22, "INVTYPE_CHEST", 400, 4, 1, 2, 1, 20, 77 }
  items[6102] = { "Plain Robe", 2, 22, "INVTYPE_CHEST", 400, 4, 1, 2, 1, 20 }
  TOOLTIP_TEXT[6100] = { "Set Gloves", "+1 Intellect", "Testset (1/2)", "(2) Set: Increases damage and healing done by magical spells and effects by up to 20." }
  TOOLTIP_TEXT[6101] = { "Set Robe", "+1 Intellect", "Testset (1/2)", "(2) Set: Increases damage and healing done by magical spells and effects by up to 20." }
  TOOLTIP_TEXT[6102] = { "Plain Robe", "+3 Intellect" }
  local oldInv = GetInventoryItemLink
  local worn = { [5] = "|Hitem:6101|h[Set Robe]|h" }
  GetInventoryItemLink = function(_, slot) return worn[slot] end
  local d = ns.CompareToEquipped("|Hitem:6100|h[Set Gloves]|h")
  print("  handskar som fullbordar setet: " .. tostring(d))
  if not (d and d > 20) then table.insert(errors, "setbonusen räknas inte när handskarna fullbordar setet: " .. tostring(d)) end
  local p = ns.CompareToEquipped("|Hitem:6100|h[Set Gloves]|h", ns.ItemPower)
  if p and p > 5 then table.insert(errors, "setbonus räknas i den enkla huvudstat-jämförelsen: " .. tostring(p)) end
  -- Wearing both: swapping the robe for a plain one loses the bonus.
  worn[10] = "|Hitem:6100|h[Set Gloves]|h"
  d = ns.CompareToEquipped("|Hitem:6102|h[Plain Robe]|h")
  print("  vanlig robe i stället för setroben: " .. tostring(d))
  if not (d and d < -15) then table.insert(errors, "förlorad setbonus räknas inte: " .. tostring(d)) end
  -- Bonus already on ("Set: ..." without a count, "(2/2)" in the set line): losing a piece loses it.
  TOOLTIP_TEXT[6101] = { "Set Robe", "+1 Intellect", "Testset (2/2)", "Set: Increases damage and healing done by magical spells and effects by up to 20." }
  TOOLTIP_TEXT[6100] = TOOLTIP_TEXT[6101]
  d = ns.CompareToEquipped("|Hitem:6102|h[Plain Robe]|h")
  if not (d and d < -15) then table.insert(errors, "aktiv setbonus (\"Set: ...\") räknas inte bort: " .. tostring(d)) end
  -- A bonus in another language, read with the game's own stat text.
  TOOLTIP_TEXT[6101] = { "Set Robe", "+1 Intellect", "Testset (1/2)", "(2) Set: Erhöht Zaubermacht um 25." }
  TOOLTIP_TEXT[6100] = TOOLTIP_TEXT[6101]
  worn = { [5] = "|Hitem:6101|h[Set Robe]|h" }
  d = ns.CompareToEquipped("|Hitem:6100|h[Set Gloves]|h")
  print("  tysk setbonus via spelets text: " .. tostring(d))
  if not (d and d > 20) then table.insert(errors, "setbonus på ett annat språk läses inte: " .. tostring(d)) end
  -- Without the rest of the set the bonus doesn't count.
  worn = {}
  d = ns.CompareToEquipped("|Hitem:6100|h[Set Gloves]|h")
  if not (d and d < 5) then table.insert(errors, "setbonus räknas fast setet inte blir helt: " .. tostring(d)) end
  GetInventoryItemLink = oldInv
end
print("--- Polymorph-längd per rank ---")
do
  local D = ns.PolyDuration
  local function eq(a, b, what) if a ~= b then table.insert(errors, "polymorph " .. what .. ": " .. tostring(a) .. " i stället för " .. tostring(b)) end end
  eq(D(12826), 50, "rank 4 (ID)")
  eq(D(12824), 30, "rank 2 (ID)")
  eq(D(28272), 50, "Pig")
  eq(D(118, { duration = 23 }), 23, "läsbar aura vinner")
  local oldKnown, oldLvl, oldSub = IsPlayerSpell, UnitLevel, GetSpellSubtext
  GetSpellSubtext = function() return nil end
  IsPlayerSpell = function(id) return id == 118 or id == 12824 or id == 12825 end
  eq(D(0), 40, "rank 3 från spellboken (combat log-ID 0)")
  IsPlayerSpell = nil
  UnitLevel = function() return 44 end
  eq(D(0), 40, "rank 3 från level 44")
  IsPlayerSpell, UnitLevel, GetSpellSubtext = oldKnown, oldLvl, oldSub
  print("  ok")
end
print("--- Mina karaktärer, yrkes-cooldowns, reparationsvarning, felfångare ---")
do
  local AN = ADDON_DIR:match("([^/]+)/?$")
  time = time or os.time
  GetRealmName = GetRealmName or function() return "Forever" end
  GetRealZoneText = GetRealZoneText or function() return "Elwynn Forest" end
  local hadCS = C_Spell
  C_Spell = C_Spell or {}
  local oldKnown, oldCD = IsPlayerSpell, C_Spell.GetSpellCooldown
  local nowT = GetTime()
  IsPlayerSpell = function(id) return id == 18560 end
  C_Spell.GetSpellCooldown = function(id)
    if id == 18560 then return { startTime = nowT - 3600, duration = 4 * 86400 } end
    return { startTime = 0, duration = 0 }
  end
  ns.RunCommand("alts", "")
  local w = ns.altsWindow
  local txt = w and w.text.__text or ""
  print((txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
  if not w or not w:IsShown() then table.insert(errors, "/acp alts öppnar inget fönster") end
  local me
  for k, c in pairs(_G[AN:match("^[^_]+") .. "Global"].chars or {}) do me = c end
  if not (me and me.level and me.class == "MAGE") then table.insert(errors, "karaktären sparas inte i altlistan") end
  if not (me and me.cds and me.cds.s18560 and me.cds.s18560.ready > time()) then table.insert(errors, "Mooncloth-cooldown sparas inte") end
  -- Another character whose transmute is ready: one message, once.
  _G[AN:match("^[^_]+") .. "Global"].chars["Alchy-Forever"] = { name = "Alchy", class = "PRIEST", level = 40, money = 123456,
    cds = { t = { name = "Transmute: Arcanite", ready = time() - 5 } } }
  local said = {}
  local oldPrint = ns.Print
  ns.Print = function(m) table.insert(said, m) end
  ns.TellCooldownsReady(); ns.TellCooldownsReady()
  ns.Print = oldPrint
  local n = 0
  for _, m in ipairs(said) do if m:find("Transmute: Arcanite", 1, true) and m:find("Alchy", 1, true) then n = n + 1 end end
  if n ~= 1 then table.insert(errors, "klar-meddelandet för cooldown kom " .. n .. " gånger") end
  local pop = rawget(_G, AN:match("^[^_]+") .. "CooldownPopup")
  if not (pop and pop.__shown) then table.insert(errors, "ingen popup när en cooldown är klar") end
  if pop then pop:Hide() end
  ns.RefreshAlts()
  txt = w.text.__text or ""
  if not (txt:find("Alchy", 1, true) and txt:find("12g", 1, true)) then table.insert(errors, "altfönstret visar inte den andra karaktären") end
  -- Classic profession window: Mooncloth known and ready (no cooldown running) is listed too.
  local o1, o2, o3 = GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillCooldown
  GetNumTradeSkills = function() return 1 end
  GetTradeSkillInfo = function() return "Mooncloth", "optimal" end
  GetTradeSkillCooldown = function() return nil end
  local G2 = _G[AN:match("^[^_]+") .. "Global"].chars
  for _, ch in pairs(G2) do if ch.cds then ch.cds.s18560 = nil end end
  ns.ScanTradeSkill()
  local listed
  for _, ch in pairs(G2) do if ch.cds and ch.cds.s18560 and ch.cds.s18560.ready == 0 then listed = true end end
  if not listed then table.insert(errors, "Mooncloth som är klar listas inte") end
  ns.RefreshMain()
  local mt = ns.mainFrame and ns.mainFrame.text.__text or ""
  if not mt:find("Mooncloth", 1, true) then table.insert(errors, "cooldown-raden syns inte i planfönstret") end
  GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillCooldown = o1, o2, o3
  -- The newer profession window: a recipe with a cooldown is picked up by its ID.
  local oldTS = C_TradeSkillUI
  C_TradeSkillUI = { GetAllRecipeIDs = function() return { 99001, 99002 } end,
    GetRecipeCooldown = function(id) if id == 99001 then return 3 * 86400 end return nil end,
    GetRecipeInfo = function(id) return { name = id == 99001 and "Transmute: Forever Gem" or "Something" } end }
  ns.ScanTradeSkill()
  local found
  for _, ch in pairs(_G[AN:match("^[^_]+") .. "Global"].chars) do
    for _, cd in pairs(ch.cds or {}) do if cd.name == "Transmute: Forever Gem" then found = true end end
  end
  C_TradeSkillUI = oldTS
  if not found then table.insert(errors, "cooldown från det nyare yrkesfönstret sparas inte") end
  ns.RunCommand("alts", "forget alchy")
  if _G[AN:match("^[^_]+") .. "Global"].chars["Alchy-Forever"] then table.insert(errors, "/acp alts forget glömmer inte") end
  ns.RunCommand("alts", "")
  IsPlayerSpell, C_Spell.GetSpellCooldown = oldKnown, oldCD
  C_Spell = hadCS

  -- Repair warning: 20% in a dungeon warns, 80% doesn't.
  local oldII, oldGII, oldDur = IsInInstance, GetInstanceInfo, GetInventoryItemDurability
  local pct = 20
  GetInventoryItemDurability = function(slot) if slot == 5 then return pct, 100 end return 100, 100 end
  IsInInstance = function() return true, "party" end
  local inst = 1
  GetInstanceInfo = function() return "x", "party", 1, "", 5, 0, false, inst end
  said = {}
  ns.Print = function(m) table.insert(said, m) end
  ns.CheckRepair()
  local warned = #said
  inst = 2; pct = 80; said = {}
  ns.CheckRepair()
  ns.Print = oldPrint
  if warned ~= 1 then table.insert(errors, "ingen reparationsvarning vid 20% i en dungeon") end
  if #said ~= 0 then table.insert(errors, "reparationsvarning vid 80%") end
  IsInInstance, GetInstanceInfo, GetInventoryItemDurability = oldII, oldGII, oldDur

  -- Error catcher: an error from our files is kept, others are not.
  debugstack = function() return "Interface/AddOns/" .. AN .. "/Buffs.lua:12: in function" end
  ns.RecordError("Interface/AddOns/" .. AN .. "/Buffs.lua:12: attempt to index a nil value")
  debugstack = function() return "Interface/AddOns/OtherAddon/x.lua:1" end
  ns.RecordError("Interface/AddOns/OtherAddon/x.lua:1: boom")
  local rep = ns.BugReport()
  print("  " .. rep:gsub("\n", "\n  "))
  if not rep:find("attempt to index a nil value", 1, true) then table.insert(errors, "felfångaren sparar inte vårt fel") end
  if rep:find("boom", 1, true) then table.insert(errors, "felfångaren sparar andras fel") end
  debugstack = nil
end
print("--- Okända globaler som lästes ---")
local names = {}
for k in pairs(missingGlobals) do table.insert(names, k) end
table.sort(names); print(table.concat(names, ", "))
print("--- FEL (" .. #errors .. ") ---")
for _, e in ipairs(errors) do print(e) end
