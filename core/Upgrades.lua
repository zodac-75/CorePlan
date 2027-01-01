-- @ADDON@: gear upgrade check. Adds a tooltip line comparing an item with what you
-- have equipped, scored with the class's leveling stat weights (ns.STATS in Data.lua).
local _, ns = ...

-- First matching pattern wins per tooltip line, so specific ones come first.
local PATTERNS = ns.STATS.patterns

local SLOTS = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CLOAK = { 15 },
  INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
  INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
  INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
  INVTYPE_WEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_2HWEAPON = { 16 },
  INVTYPE_HOLDABLE = { 17 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 },
  INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
}

local USABLE_ARMOR = ns.STATS.armor
local USABLE_WEAPON = ns.STATS.weapon

-- Armor types learned later (ns.STATS.armorFrom = { [subclass] = level }), e.g. plate at 40.
-- If the skill list shows the armor skill you know it; otherwise we go by your level
-- (a collapsed header in the skill list hides its lines, so "not listed" proves nothing).
local ARMOR_SKILL = { [3] = "Mail", [4] = "Plate Mail" }

local function KnowsSkill(name)
  if type(GetNumSkillLines) ~= "function" or type(GetSkillLineInfo) ~= "function" then return false end
  local ok, n = pcall(GetNumSkillLines)
  if not ok or type(n) ~= "number" then return false end
  for i = 1, n do
    local okLine, skillName, isHeader = pcall(GetSkillLineInfo, i)
    if okLine and not isHeader and (skillName == name or (ns.Loc and skillName == ns.Loc(name))) then return true end
  end
  return false
end

-- Level you can wear this armor type from, or nil when you already can.
local function WearLevel(classID, subclassID)
  local from = classID == 4 and ns.STATS.armorFrom and ns.STATS.armorFrom[subclassID]
  if not from or (UnitLevel("player") or 1) >= from then return nil end
  if ARMOR_SKILL[subclassID] and KnowsSkill(ARMOR_SKILL[subclassID]) then return nil end
  return from
end

local function IsWeapon(link)
  if not link then return false end
  local ok, _, _, _, _, _, _, _, _, _, _, _, classID = pcall(ns.ItemInfo, link)
  return ok and classID == 2
end

local scanTip
local cache = {}

local function TooltipLines(link)
  local out = {}
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if ok and type(data) == "table" and data.lines then
      for _, l in ipairs(data.lines) do
        if type(l.leftText) == "string" and not (issecretvalue and issecretvalue(l.leftText)) then table.insert(out, l.leftText) end
      end
      return out
    end
  end
  if not scanTip then
    scanTip = CreateFrame("GameTooltip", "@ADDON@ScanTooltip", UIParent, "GameTooltipTemplate")
  end
  scanTip:SetOwner(UIParent, "ANCHOR_NONE")
  scanTip:ClearLines()
  scanTip:SetHyperlink(link)
  for i = 1, (scanTip:NumLines() or 0) do
    local fs = _G["@ADDON@ScanTooltipTextLeft" .. i]
    local t = fs and fs:GetText()
    if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then table.insert(out, t) end
  end
  scanTip:Hide()
  return out
end

-- Other client languages: the game's own stat list (C_Item.GetItemStats), whose keys don't depend
-- on the language. It has the Equip: effects too ("healing 9 and damage 3" comes as two keys) and
-- leaves out Use:, procs and set bonuses. Keys we don't know are left out.
local STAT_KEYS = {
  ITEM_MOD_STRENGTH_SHORT = "str", ITEM_MOD_AGILITY_SHORT = "agi", ITEM_MOD_STAMINA_SHORT = "sta",
  ITEM_MOD_INTELLECT_SHORT = "int", ITEM_MOD_SPIRIT_SHORT = "spi",
  ITEM_MOD_ATTACK_POWER_SHORT = "ap", ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "rap",
  ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "dmgsp", ITEM_MOD_SPELL_HEALING_DONE_SHORT = "heal",
  ITEM_MOD_SPELL_POWER_SHORT = "sp",
  ITEM_MOD_MANA_REGENERATION_SHORT = "mp5", ITEM_MOD_POWER_REGEN0_SHORT = "mp5",
  ITEM_MOD_HIT_RATING_SHORT = "hit", ITEM_MOD_CRIT_RATING_SHORT = "crit",
  ITEM_MOD_HIT_MELEE_RATING_SHORT = "hit", ITEM_MOD_CRIT_MELEE_RATING_SHORT = "crit",
  ITEM_MOD_HIT_SPELL_RATING_SHORT = "shit", ITEM_MOD_CRIT_SPELL_RATING_SHORT = "scrit",
  ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "def", ITEM_MOD_DODGE_RATING_SHORT = "dodge",
  ITEM_MOD_PARRY_RATING_SHORT = "parry", ITEM_MOD_BLOCK_RATING_SHORT = "block",
  ITEM_MOD_BLOCK_VALUE_SHORT = "blockv", ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "wdps",
  RESISTANCE0_NAME = "armor",
}
ns.STAT_KEYS = STAT_KEYS

local function GameStats(link)
  local get = C_Item and C_Item.GetItemStats or GetItemStats
  if not get then return nil end
  local ok, t = pcall(get, link)
  if not ok or type(t) ~= "table" then return nil end
  local s = {}
  for key, v in pairs(t) do
    local k = STAT_KEYS[key]
    if k and type(v) == "number" then s[k] = (s[k] or 0) + v end
  end
  return s
end

local function Stats(link)
  if cache[link] then return cache[link] end
  if not ns.IsEnglishClient() then
    local s = GameStats(link)
    if s then cache[link] = s; return s end
    return {}
  end
  local lines = TooltipLines(link)
  if #lines == 0 then return {} end
  local s = {}
  for _, line in ipairs(lines) do
    local heal, dmg = line:match("healing done by up to (%d+) and damage done by up to (%d+) for all magical spells")
    if heal then
      -- "Increases healing done by up to 9 and damage done by up to 3 for all magical spells and
      -- effects": two separate numbers on one line. A healer cares about the first, the rest of
      -- the casters about the second.
      s.heal = (s.heal or 0) + tonumber(heal)
      s.dmgsp = (s.dmgsp or 0) + tonumber(dmg)
    elseif line:find("Set:") or line:find("^Use:") or line:find("^Chance on hit:")
        or line:find("when fighting") or line:find("done to ") then
      -- set bonuses only count with the full set; Use:/proc lines are temporary; "when fighting
      -- Undead" and "damage done to Undead" only apply against some mobs: none of them are stats
    else
      for _, p in ipairs(PATTERNS) do
        local v = line:match(p[1])
        if v then
          s[p[2]] = (s[p[2]] or 0) + (tonumber(v) or 0)
          break
        end
      end
    end
  end
  cache[link] = s
  return s
end

local function ScoreStats(stats)
  local total, weights = 0, ns.STATS.weights -- follows the chosen talent plan
  for k, v in pairs(stats) do
    local w = weights[k]
    if k == "dmgsp" then w = weights.heal and 0 or weights.sp end -- damage side of a healing + damage line
    total = total + v * (w or 0)
  end
  return total
end

function ns.ItemScore(link)
  if not link then return 0 end
  return ScoreStats(Stats(link))
end

local function Equipped(slot)
  if not GetInventoryItemLink then return nil end
  local ok, link = pcall(GetInventoryItemLink, "player", slot)
  return ok and link or nil
end

-- Set bonuses. A set piece counts for the bonuses it turns on (or off) with what you wear:
-- wearing 1 of a 2-piece set, the second piece also brings the "(2) Set:" bonus.
-- Bonus lines come from the tooltip: "(2) Set: ..." for bonuses not reached yet and "Set: ..."
-- for the ones already on. The line shapes and the stat texts come from the game's own
-- strings (ITEM_SET_BONUS, ITEM_MOD_*), so every client language works for the common stats;
-- the English stat patterns are tried as well.
local function Pattern(fmt)
  if type(fmt) ~= "string" or fmt == "" then return nil end
  local s = fmt:gsub("%%c", ""):gsub("%%%d?%$?[ds]", "\1"):gsub("%s*%.$", "")
  s = s:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
  return (s:gsub("\1", "(%%d+)"))
end

local setLine, setActive, countLine
local function LinePatterns()
  if setLine then return end
  local gray = Pattern(rawget(_G, "ITEM_SET_BONUS_GRAY") or "(%d) Set: %s") or "%((%d+)%) Set: (%d+)"
  local active = Pattern(rawget(_G, "ITEM_SET_BONUS") or "Set: %s") or "Set: (%d+)"
  -- The text part is free text, not a number.
  setLine = "^" .. gray:gsub("%(%%d%+%)$", "(.+)") .. "$"
  setActive = "^" .. active:gsub("%(%%d%+%)$", "(.+)") .. "$"
  countLine = "%((%d+)/(%d+)%)%s*$"
end

local gamePatterns
local function GamePatterns()
  if gamePatterns then return gamePatterns end
  gamePatterns = {}
  for key, stat in pairs(STAT_KEYS) do
    local long = rawget(_G, (key:gsub("_SHORT$", "")))
    local p = Pattern(long)
    if p and p:find("%(%%d%+%)") then table.insert(gamePatterns, { p, stat }) end
  end
  -- Longer texts first, so "damage and healing" wins over "damage".
  table.sort(gamePatterns, function(a, b) return #a[1] > #b[1] end)
  return gamePatterns
end

local function BonusStats(text)
  local st = {}
  local heal, dmg = text:match("healing done by up to (%d+) and damage done by up to (%d+)")
  if heal then
    st.heal, st.dmgsp = tonumber(heal), tonumber(dmg)
    return st
  end
  if text:find("when fighting") or text:find("done to ") or text:find("^Chance") then return st end
  for _, pat in ipairs(PATTERNS) do
    local v = text:match(pat[1])
    if v then st[pat[2]] = tonumber(v) or 0; return st end
  end
  for _, pat in ipairs(GamePatterns()) do
    local v = text:match(pat[1])
    if v then st[pat[2]] = tonumber(v) or 0; return st end
  end
  return st
end

local function SetOf(link)
  if not link then return nil end
  local ok, id = pcall(function() return select(16, ns.ItemInfo(link)) end)
  if ok and type(id) == "number" and id > 0 then return id end
end

-- { { n = pieces needed, stats = {...} }, ... } for the set link belongs to.
local function SetBonuses(link)
  LinePatterns()
  local out, active, worn = {}, {}, nil
  for _, line in ipairs(TooltipLines(link)) do
    local n, text = line:match(setLine)
    if n then
      table.insert(out, { n = tonumber(n), stats = BonusStats(text) })
    else
      local t = line:match(setActive)
      if t then
        table.insert(active, { stats = BonusStats(t) })
      elseif not worn then
        local k = line:match(countLine)
        if k then worn = tonumber(k) end
      end
    end
  end
  -- Bonuses already on show no piece count: they need at most what you wear now, and they
  -- come in order, so give them the counts just below that.
  local top = worn or #active
  for i, a in ipairs(active) do
    a.n = math.max(1, top - (#active - i))
    table.insert(out, a)
  end
  return out
end

-- Score change from set bonuses when link replaces the items in olds.
local function SetDelta(link, olds)
  local before, after, src = {}, {}, {}
  for slot = 1, 18 do
    local l = Equipped(slot)
    local id = SetOf(l)
    if id then
      before[id] = (before[id] or 0) + 1
      after[id] = (after[id] or 0) + 1
      src[id] = src[id] or l
    end
  end
  local nid = SetOf(link)
  if nid then after[nid] = (after[nid] or 0) + 1; src[nid] = src[nid] or link end
  for _, o in ipairs(olds) do
    local id = SetOf(o)
    if id and after[id] then after[id] = after[id] - 1 end
  end
  local delta = 0
  for id, from in pairs(src) do
    local b, a = before[id] or 0, after[id] or 0
    if a ~= b then
      for _, bonus in ipairs(SetBonuses(from)) do
        local was, now = bonus.n <= b, bonus.n <= a
        if now and not was then delta = delta + ScoreStats(bonus.stats)
        elseif was and not now then delta = delta - ScoreStats(bonus.stats) end
      end
    end
  end
  return delta
end

local function IsTwoHander(link)
  if not link then return false end
  local ok, _, _, _, _, _, _, _, _, equipLoc = pcall(ns.ItemInfo, link)
  return ok and equipLoc == "INVTYPE_2HWEAPON"
end

-- Can your class wear or wield this? Uses only item IDs and types, so it works on every
-- client language (the stat comparison below needs English tooltips).
function ns.CanWear(link)
  local ok, name, _, _, _, _, _, _, _, equipLoc, _, _, classID, subclassID = pcall(ns.ItemInfo, link)
  if not ok or not name or not equipLoc or not SLOTS[equipLoc] then return false end
  if classID == 4 then return USABLE_ARMOR[subclassID] and true or false end
  if classID == 2 then return USABLE_WEAPON[subclassID] and true or false end
  return false
end

-- The class's main power, unweighted: spell power (or the plan's school), healing or attack
-- power, whichever the chosen talent plan counts at full weight. nil when the plan has none
-- (a tank counts many stats about evenly).
local POWER_KEYS = { sp = true, dmgsp = true, heal = true, ap = true, school = true,
  frost = true, fire = true, arcane = true, shadow = true, nature = true, holy = true }
local function PowerKeys()
  local w, keys = ns.STATS.weights, {}
  for k in pairs(POWER_KEYS) do
    local wk = w[k]
    if k == "dmgsp" then wk = (not w.heal) and w.sp or nil end
    if wk and wk >= 0.9 then keys[k] = true end
  end
  return next(keys) and keys or nil
end
function ns.PowerLabel()
  local keys = PowerKeys()
  if not keys then return nil end
  if keys.heal then return "UP_LBL_HEAL" end
  if keys.ap then return "UP_LBL_AP" end
  return "UP_LBL_SP"
end
function ns.ItemPower(link)
  if not link then return 0 end
  local keys, total = PowerKeys(), 0
  if not keys then return 0 end
  for k, v in pairs(Stats(link)) do if keys[k] then total = total + v end end
  return total
end

-- Returns diff (or nil if not comparable) and the required level. score defaults to the
-- weighted ns.ItemScore; ns.ItemPower gives the plain main-stat change.
function ns.CompareToEquipped(link, score)
  local ok, name, _, _, _, minLevel, _, _, _, equipLoc, _, _, classID, subclassID = pcall(ns.ItemInfo, link)
  if not ok or not name or not equipLoc then return nil end
  local slots = SLOTS[equipLoc]
  if not slots then return nil end
  if classID == 4 and not USABLE_ARMOR[subclassID] then return nil end
  if classID == 2 and not USABLE_WEAPON[subclassID] then return nil end
  if classID ~= 2 and classID ~= 4 then return nil end

  local wear = WearLevel(classID, subclassID)
  if wear and (minLevel or 0) < wear then minLevel = wear end

  local Score = score or ns.ItemScore
  local newScore = Score(link)
  local oldScore, olds
  local function Weaker(a, b)
    local sa, sb = Score(a), Score(b)
    if sa <= sb then return sa, { a } end
    return sb, { b }
  end
  if equipLoc == "INVTYPE_2HWEAPON" then
    oldScore, olds = Score(Equipped(16)) + Score(Equipped(17)), { Equipped(16), Equipped(17) }
  elseif (equipLoc == "INVTYPE_HOLDABLE" or equipLoc == "INVTYPE_WEAPONOFFHAND" or equipLoc == "INVTYPE_SHIELD")
    and IsTwoHander(Equipped(16)) then
    return nil -- would need to swap out the two-hander as well
  elseif equipLoc == "INVTYPE_WEAPON" and IsWeapon(Equipped(17)) then
    -- Dual wielding: a one-hander can replace the weaker of the two weapons.
    local a, b = Equipped(16), Equipped(17)
    if link == a or link == b then return nil end
    oldScore, olds = Weaker(a, b)
  elseif #slots == 2 then
    local a, b = Equipped(slots[1]), Equipped(slots[2])
    if link == a or link == b then return nil end
    oldScore, olds = Weaker(a, b)
  else
    local cur = Equipped(slots[1])
    if link == cur then return nil end
    oldScore, olds = Score(cur), { cur }
  end
  local diff = newScore - oldScore
  if not score then
    local ok, d = pcall(SetDelta, link, olds)
    if ok and d then diff = diff + d end
  end
  return diff, minLevel
end

-- White gear has no stats, so the score above can't tell if it's worth wearing. Worth
-- keeping when you can use it and the slot is empty, or it has more armor (or weapon
-- damage per second) than what you wear there.
local function ArmorAndDps(link)
  local armor, dps = 0, 0
  if not ns.IsEnglishClient() then
    local s = Stats(link)
    return s.armor or 0, s.wdps or 0
  end
  for _, line in ipairs(TooltipLines(link)) do
    local a = line:match("^(%d+) Armor$")
    if a then armor = tonumber(a) or armor end
    local d = line:match("%((%d+%.?%d*) damage per second%)")
    if d then dps = tonumber(d) or dps end
  end
  return armor, dps
end

function ns.PlainGearBetter(link)
  local ok, name, _, _, _, _, _, _, _, equipLoc, _, _, classID, subclassID = pcall(ns.ItemInfo, link)
  if not ok or not name or not equipLoc then return false end
  local slots = SLOTS[equipLoc]
  if not slots then return false end
  if classID == 4 and not USABLE_ARMOR[subclassID] then return false end
  if classID == 2 and not USABLE_WEAPON[subclassID] then return false end
  if classID ~= 2 and classID ~= 4 then return false end
  -- An off-hand item is no use next to a two-hander.
  if slots[1] == 17 and IsTwoHander(Equipped(16)) then return false end
  local armor, dps = ArmorAndDps(link)
  for _, slot in ipairs(slots) do
    local cur = Equipped(slot)
    if not cur then return true end
    if cur ~= link then
      local curArmor, curDps = ArmorAndDps(cur)
      if classID == 4 and armor > curArmor then return true end
      if classID == 2 and dps > curDps then return true end
    end
  end
  return false
end

local function OnTooltip(tt)
  if ns.db and ns.db.upgradeOff then return end
  if not tt or tt == scanTip or not tt.GetItem then return end
  local ok, _, link = pcall(tt.GetItem, tt)
  if not ok or not link then return end
  local diff, minLevel = ns.CompareToEquipped(link)
  if not diff then return end
  local show = ns.db.upgradeShow or "both"
  local label = ns.PowerLabel()
  if not label then show = "all" end -- nothing counts at full weight: only the overall score
  local function Signed(v, fmt)
    local t = string.format(fmt, v)
    if v > 0 then t = "+" .. t end
    return t
  end
  local lines = {}
  if show ~= "all" then
    local p = ns.CompareToEquipped(link, ns.ItemPower) or 0
    p = (p >= 0) and math.floor(p + 0.5) or -math.floor(-p + 0.5)
    local col = p > 0 and "|cff60ff60" or (p < 0 and "|cffff6060" or "|cffaaaaaa")
    table.insert(lines, col .. ns.T("UP_POWER", ns.T(label), Signed(p, "%d")) .. "|r")
  end
  if show ~= "power" then
    local col = diff >= 0.5 and "|cff60ff60" or (diff <= -0.5 and "|cffff6060" or "|cffaaaaaa")
    local word = diff >= 0.5 and ns.T("UP_WORD_UP") or (diff <= -0.5 and ns.T("UP_WORD_DOWN") or ns.T("UP_WORD_SAME"))
    table.insert(lines, col .. ns.T("UP_ALL", word, Signed(math.floor(diff * 10 + (diff >= 0 and 0.5 or -0.5)) / 10, "%.1f")) .. "|r")
  end
  local level = UnitLevel("player") or 1
  if minLevel and minLevel > level then
    lines[#lines] = lines[#lines] .. " |cffaaaaaa" .. ns.T("UP_LEVEL", minLevel) .. "|r"
  end
  for _, l in ipairs(lines) do tt:AddLine("|cff@COLOR@@ADDON@:|r " .. l) end
end

ns.RegisterModule(function()
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt) pcall(OnTooltip, tt) end)
  elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", function(tt) pcall(OnTooltip, tt) end)
    if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipSetItem", function(tt) pcall(OnTooltip, tt) end) end
  end
  -- Gear changes don't change item stats, but a fresh cache keeps memory small.
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
  ev:SetScript("OnEvent", function()
    local n = 0
    for _ in pairs(cache) do n = n + 1 end
    if n > 500 then cache = {} end
  end)
end)

ns.RegisterCommand("upgrade", true, function()
  ns.db.upgradeOff = not ns.db.upgradeOff
  ns.Print(ns.db.upgradeOff and ns.T("UP_OFF") or ns.T("UP_ON"))
end)
