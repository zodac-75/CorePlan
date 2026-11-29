-- @ADDON@: shows the next talent in the plan and marks it in the talent window.
local _, ns = ...

local TREES = ns.TALENT_TREES
local glow, hint

-- WoW Forever uses Blizzard's modern talent system (C_Traits, the PlayerSpellsFrame
-- window) with the three classic trees drawn side by side. Each talent is a node with a
-- position; we split the nodes into trees by their x position (biggest gaps) and into
-- rows by their y position.
local function ActiveConfig()
  if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo) then return nil end
  local ok, configID = pcall(C_ClassTalents.GetActiveConfigID)
  if not ok or not configID then return nil end
  local okI, info = pcall(C_Traits.GetConfigInfo, configID)
  local treeIDs = okI and info and info.treeIDs
  if not treeIDs or not treeIDs[1] then return nil end
  return configID, treeIDs[1], treeIDs
end

local function TraitName(configID, nodeInfo)
  local entryID = (nodeInfo.activeEntry and nodeInfo.activeEntry.entryID) or (nodeInfo.entryIDs and nodeInfo.entryIDs[1])
  if not entryID then return nil end
  local okE, entry = pcall(C_Traits.GetEntryInfo, configID, entryID)
  if not okE or not entry or not entry.definitionID then return nil end
  local okD, def = pcall(C_Traits.GetDefinitionInfo, entry.definitionID)
  if not okD or not def then return nil end
  local spellID = def.spellID
  local name = def.overrideName
  if (not name or name == "") and spellID then
    if C_Spell and C_Spell.GetSpellName then
      local okN, n = pcall(C_Spell.GetSpellName, spellID); if okN then name = n end
    elseif GetSpellInfo then
      local okN, n = pcall(GetSpellInfo, spellID); if okN then name = n end
    end
  end
  local icon = def.overrideIcon
  if not icon and spellID then
    if C_Spell and C_Spell.GetSpellTexture then
      local okT, t = pcall(C_Spell.GetSpellTexture, spellID); if okT then icon = t end
    elseif GetSpellTexture then
      local okT, t = pcall(GetSpellTexture, spellID); if okT then icon = t end
    end
  end
  return name, icon, spellID
end

-- Splits sorted numbers into n groups at the n-1 biggest gaps; returns value -> group.
local function Cluster(values, n)
  table.sort(values)
  local gaps = {}
  for i = 2, #values do table.insert(gaps, { gap = values[i] - values[i - 1], at = i }) end
  table.sort(gaps, function(a, b) return a.gap > b.gap end)
  local cuts = {}
  for i = 1, math.min(n - 1, #gaps) do cuts[gaps[i].at] = true end
  local group, out = 1, {}
  for i, v in ipairs(values) do
    if cuts[i] then group = group + 1 end
    out[v] = group
  end
  return out
end

local function TraitMap()
  local configID, _, treeIDs = ActiveConfig()
  if not configID then return nil end
  -- One tree with all three side by side, or one tree each: both happen. Some clients give
  -- two (two specs in one, the third alone), so the game's split is only used when it has
  -- exactly one tree per spec; otherwise the trees come from where the talents sit.
  local separate = #treeIDs > 1 and #treeIDs == #(TREES or {})
  local list, xs, seenX = {}, {}, {}
  for treeIndex, treeID in ipairs(treeIDs) do
    local okN, nodes = pcall(C_Traits.GetTreeNodes, treeID)
    if okN and type(nodes) == "table" then
      for _, nodeID in ipairs(nodes) do
        local ok, info = pcall(C_Traits.GetNodeInfo, configID, nodeID)
        if ok and info and info.isVisible ~= false and info.posX and (info.maxRanks or 0) > 0 then
          local name, icon, spellID = TraitName(configID, info)
          if name then
            table.insert(list, { nodeID = nodeID, name = name, icon = icon, x = info.posX, y = info.posY or 0,
              rank = info.currentRank or info.ranksPurchased or 0, max = info.maxRanks, spellID = spellID,
              treeIndex = separate and treeIndex or nil })
            if not seenX[info.posX] then seenX[info.posX] = true; table.insert(xs, info.posX) end
          end
        end
      end
    end
  end
  if #list == 0 then return nil end
  local tabOf = Cluster(xs, math.max(1, #(TREES or {})))
  local ysByTab = {}
  for _, n in ipairs(list) do
    n.tab = n.treeIndex or tabOf[n.x] or 1
    ysByTab[n.tab] = ysByTab[n.tab] or {}
    ysByTab[n.tab][n.y] = true
  end
  local rowOf = {}
  for tab, set in pairs(ysByTab) do
    local ys = {}
    for y in pairs(set) do table.insert(ys, y) end
    table.sort(ys)
    rowOf[tab] = {}
    for i, y in ipairs(ys) do rowOf[tab][y] = i end
  end
  local map = {}
  for _, n in ipairs(list) do
    map[n.name] = { tab = n.tab, index = n.nodeID, nodeID = n.nodeID, tier = rowOf[n.tab][n.y], rank = n.rank,
      max = n.max, icon = n.icon, spellID = n.spellID, treeIndex = n.treeIndex, x = n.x, y = n.y }
  end
  return map
end

-- The plans name talents in English; on another client language the game gives them in
-- that language, so each talent is also filed under its English name (ns.Eng).
local function AddEnglish(map)
  local add = {}
  for name, v in pairs(map) do
    local en = ns.Eng(name)
    if en ~= name and not map[en] then add[en] = v end
  end
  for en, v in pairs(add) do map[en] = v end
  return map
end

-- All talents: name -> {tab, index, tier, rank, max, icon, nodeID}
local cachedMap, cachedAt = nil, -10
local function TalentMap()
  if cachedMap and GetTime() - cachedAt < 0.5 then return cachedMap end
  local map = TraitMap()
  if map then cachedMap, cachedAt = AddEnglish(map), GetTime(); return map end
  map = {}
  cachedMap, cachedAt = map, GetTime()
  if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then return map end
  local okT, tabs = pcall(GetNumTalentTabs)
  if not okT or not tabs then return map end
  for tab = 1, tabs do
    local okN, n = pcall(GetNumTalents, tab)
    if okN and n then
      for i = 1, n do
        local ok, name, icon, tier, column, rank, maxRank = pcall(GetTalentInfo, tab, i)
        if ok and name then
          map[name] = { tab = tab, index = i, tier = tier, column = column, rank = rank or 0, max = maxRank,
            icon = icon ~= "" and icon ~= 0 and icon or nil }
        end
      end
    end
  end
  return AddEnglish(map)
end

-- Talents you chose to skip in this plan (right-click the next talent, or /@SLASH@ skip):
-- for points you spent elsewhere, or a talent you don't want.
local function Skipped()
  ns.db.talentSkip = ns.db.talentSkip or {}
  local key = (ns.PlanChoice and ns.PlanChoice()) or "default"
  ns.db.talentSkip[key] = ns.db.talentSkip[key] or {}
  return ns.db.talentSkip[key]
end

-- A planned talent the game's tree doesn't list (renamed, moved or not shown yet). It stays
-- the next step instead of being passed over, which would point at a talent further down
-- the tree with its row still closed; its tree and row come from our own talent list.
local warnedMissing = {}
local function Missing(name)
  for _, d in pairs(ns.TALENT_IDS or {}) do
    if d[1] == name then
      return { tab = d[3], tier = d[4] + 1, max = d[2], rank = 0, missing = true }
    end
  end
  return { tab = 1, tier = 0, rank = 0, missing = true }
end

local hinted = {}
local function SkipHint(name, t, skipped, map)
  if not skipped then return end
  for _, s in ipairs(skipped) do
    local st = map[s]
    if st and st.tab == t.tab and (st.tier or 0) < (t.tier or 0) and (st.rank or 0) < (st.max or 0)
      and not hinted[s .. ">" .. name] then
      hinted[s .. ">" .. name] = true
      ns.Print(ns.T("TALENT_SKIP_HINT", s, name))
    end
  end
end

-- Returns name, talent info, wanted rank; "done" when the plan is complete.
function ns.NextTalent()
  local map = TalentMap()
  if not next(map) then return nil end
  local skip = Skipped()
  local skippedSeen
  for lvl = 10, 60 do
    local entry = ns.talents[lvl]
    if entry then
      local name, want = entry:match("^(.-)%s+(%d+)/%d+$")
      want = tonumber(want)
      if name and want and skip[name] then
        -- A skipped talent in a row above the next one can keep that row closed: say so once.
        skippedSeen = skippedSeen or {}
        skippedSeen[#skippedSeen + 1] = name
      end
      if name and want and not skip[name] then
        local t = map[name]
        if not t then
          if not warnedMissing[name] then
            warnedMissing[name] = true
            ns.Print(ns.T("TALENT_MISSING", name))
          end
          return name, Missing(name), want
        end
        if t.rank < want then
          SkipHint(name, t, skippedSeen, map)
          return name, t, want
        end
      end
    end
  end
  return "done"
end

-- Skip the next talent (all its ranks), or bring the skipped ones back with "reset".
function ns.SkipTalent(arg)
  local skip = Skipped()
  if arg and arg:lower():match("^%s*reset") then
    for k in pairs(skip) do skip[k] = nil end
    ns.Print(ns.T("TALENT_SKIP_RESET"))
  else
    local name = ns.NextTalent()
    if not name or name == "done" then ns.Print(ns.T("TALENT_SKIP_NONE")) return end
    skip[name] = true
    local nextName = ns.NextTalent()
    ns.Print(ns.T("TALENT_SKIPPED", name, (nextName == "done" or not nextName) and ns.T("PLAN_DONE") or nextName))
  end
  ns.RefreshMain()
  if ns.RefreshTalentGlow then ns.RefreshTalentGlow() end
end

-- Talent by name from the live tree (for its icon), or nil.
function ns.TalentInfo(name)
  return TalentMap()[name]
end

-- We don't open Blizzard's talent window ourselves: doing that from addon code taints
-- the game's window layout, which can then break action bars in combat.
local function OpenTalents()
  ns.Print(ns.T("PW_OPEN_TALENTS"))
end

local function Unspent()
  local configID, treeID = ActiveConfig()
  if configID and C_Traits.GetTreeCurrencyInfo then
    local ok, cur = pcall(C_Traits.GetTreeCurrencyInfo, configID, treeID, false)
    if ok and type(cur) == "table" and cur[1] and type(cur[1].quantity) == "number" then return cur[1].quantity end
  end
  if UnitCharacterPoints then
    local ok, p = pcall(UnitCharacterPoints, "player")
    if ok and type(p) == "number" then return p end
  end
  return nil
end

local function NextText()
  local name, t, want = ns.NextTalent()
  if not name then return nil end
  if name == "done" then
    local extra = ns.PlanDoneExtra and ns.PlanDoneExtra()
    return "|cffffd100" .. ns.T("PLAN_DONE") .. "|r" .. (extra and (" " .. extra) or "")
  end
  local tree = TREES[t.tab] or ns.T("TREE_N", t.tab)
  return "|cffffd100" .. ns.T("NEXT_TALENT") .. "|r " .. ns.T("NEXT_FMT", name, want, t.max or want, tree, t.tier or 0)
end

-- The talent window. WoW Forever has its own window with all three trees side by side,
-- so besides Blizzard's PlayerTalentFrame we look for any shown top-level frame with
-- "Talent" in its name, and find the talent's button by its icon.
local roots = {}

local function FindRoots()
  local found = {}
  if PlayerTalentFrame then found[PlayerTalentFrame] = true end
  if PlayerSpellsFrame then found[PlayerSpellsFrame] = true end
  if EnumerateFrames then
    local f = EnumerateFrames()
    while f do
      local ok, name = pcall(f.GetName, f)
      if ok and type(name) == "string" and name:find("Talent") and not name:find("^@ADDON@") then
        local okP, parent = pcall(f.GetParent, f)
        local okW, w = pcall(f.GetWidth, f)
        -- Only windows: skips micro buttons, alerts and other small frames.
        if okP and (parent == UIParent or parent == nil) and okW and type(w) == "number" and w >= 300
          and not name:find("Button") and not name:find("Dialog") then
          found[f] = true
        end
      end
      f = EnumerateFrames(f)
    end
  end
  return found
end

-- Shown AND drawn: replacement windows (Daylight UI) can leave Blizzard's talent frame
-- shown but at alpha 0, parked where it was. Marks anchored to those buttons stay behind
-- when you move the window you actually see.
local function Seen(f)
  local okV, vis = pcall(f.IsVisible, f)
  if not (okV and vis) then return false end
  local okA, a = pcall(f.GetEffectiveAlpha, f)
  return not (okA and type(a) == "number" and a < 0.05)
end

local function ShownRoot()
  local fallback
  for f in pairs(roots) do
    local ok, shown = pcall(f.IsShown, f)
    if ok and shown then
      if Seen(f) then return f end
      fallback = fallback or f
    end
  end
  return fallback
end

local function SameIcon(a, b)
  if a == nil or b == nil then return false end
  if a == b then return true end
  return tostring(a):lower():gsub("\\", "/") == tostring(b):lower():gsub("\\", "/")
end

-- The talent's icon both as the game gave it and as a file ID: a path and a number
-- mean the same picture, and a window may use either.
local probe
local function IconForms(icon)
  local forms = { icon }
  if icon and type(icon) == "string" then
    probe = probe or UIParent:CreateTexture(nil, "BACKGROUND")
    local ok = pcall(probe.SetTexture, probe, icon)
    if ok and probe.GetTextureFileID then
      local okF, id = pcall(probe.GetTextureFileID, probe)
      if okF and id then table.insert(forms, id) end
    end
  end
  return forms
end

local function TexMatches(tex, forms)
  for _, f in ipairs(forms) do if SameIcon(tex, f) then return true end end
  return false
end

-- A button some talent windows tag with the talent's place in the tree.
local function FieldsMatch(btn, t)
  if t.nodeID then
    local nodeID = rawget(btn, "nodeID")
    if nodeID then return nodeID == t.nodeID end
  end
  local tier = rawget(btn, "tier") or rawget(btn, "row")
  local col = rawget(btn, "column") or rawget(btn, "col")
  if tier and col and t.tier and t.column and tier == t.tier and col == t.column then
    local tab = rawget(btn, "tab") or rawget(btn, "talentTab") or rawget(btn, "tabIndex") or rawget(btn, "tree")
    return tab == nil or tab == t.tab
  end
  local idx = rawget(btn, "talentIndex")
  local tab = rawget(btn, "talentTab") or rawget(btn, "tabIndex")
  return idx ~= nil and idx == t.index and (tab == nil or tab == t.tab)
end

local function ButtonHasIcon(btn, forms)
  if btn.icon and type(btn.icon) == "table" and btn.icon.GetTexture and TexMatches(btn.icon:GetTexture(), forms) then
    return true
  end
  local regions = { btn:GetRegions() }
  for _, r in ipairs(regions) do
    if r.GetTexture and r:IsObjectType("Texture") then
      local ok, tex = pcall(r.GetTexture, r)
      if ok and TexMatches(tex, forms) then return true end
      if r.GetTextureFileID then
        local okF, id = pcall(r.GetTextureFileID, r)
        if okF and TexMatches(id, forms) then return true end
      end
    end
  end
  return false
end

-- Walks the window looking for the shown button that shows the talent's icon.
local function FindButton(root, t)
  if t.missing then return nil end -- not in the game's tree, so no button to light up
  local old = (root == PlayerTalentFrame) and _G["PlayerTalentFrameTalent" .. t.index]
  if old and old:IsShown() then return old end
  -- The modern window can give us the button for a node directly.
  local tf = rawget(root, "TalentsFrame") or root
  if t.nodeID and tf.GetTalentButtonByNodeID then
    local ok, btn = pcall(tf.GetTalentButtonByNodeID, tf, t.nodeID)
    if ok and btn and Seen(btn) then return btn end
  end
  local forms = IconForms(t.icon)
  local function walk(f, depth)
    if depth > 10 then return nil end
    for _, c in ipairs({ f:GetChildren() }) do
      local okS, shown = pcall(c.IsShown, c)
      local okA, a = pcall(c.GetAlpha, c)
      -- Skip invisible (alpha 0) parts: a hidden copy of the tree that doesn't move.
      if okS and shown and not (okA and type(a) == "number" and a < 0.05) then
        -- One odd frame must not stop the search.
        local okF, byFields = pcall(FieldsMatch, c, t)
        if okF and byFields then return c end
        if t.icon then
          local okI, isIt = pcall(ButtonHasIcon, c, forms)
          if okI and isIt then return c end
        end
        local hit = walk(c, depth + 1)
        if hit then return hit end
      end
    end
  end
  -- Search only the talent tree, never the Spellbook tabs next to it (their school
  -- icons can be the same picture as a talent's).
  local ok, btn = pcall(walk, tf, 0)
  return ok and btn or nil
end

-- The old window only has buttons for the tab you're looking at.
local function TabOk(root, t)
  if root ~= PlayerTalentFrame then return true end
  local sel
  if PanelTemplates_GetSelectedTab then
    local ok, s = pcall(PanelTemplates_GetSelectedTab, PlayerTalentFrame)
    if ok then sel = s end
  end
  sel = sel or PlayerTalentFrame.selectedTab
  return not (sel and sel ~= t.tab)
end

local function HideGlow()
  if glow then glow:Hide(); glow.btn = nil end
end

-- The rest of the plan: a yellow frame on every talent that is in the plan but not taken
-- yet (the next talent keeps its green frame and arrow). Same rules as the glow: our own
-- frames, only anchored to Blizzard's buttons.
local marks, checks = {}, {}

local function HideMarks(from, checkFrom)
  for i = from or 1, #marks do marks[i]:Hide(); marks[i].btn = nil end
  for i = checkFrom or 1, #checks do checks[i]:Hide(); checks[i].btn = nil end
end

-- A small green tick in the top right corner of a planned talent you have finished,
-- outside the icon so you still see which talent it is.
local function GetCheck(i)
  if checks[i] then return checks[i] end
  local c = CreateFrame("Frame", nil, UIParent)
  c:SetFrameStrata("FULLSCREEN_DIALOG")
  c:SetSize(14, 14)
  local tex = c:CreateTexture(nil, "OVERLAY")
  tex:SetAllPoints()
  tex:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  c:SetScript("OnUpdate", function(self)
    local b = self.btn
    if not b or not Seen(b) then self:Hide(); self.btn = nil end
  end)
  c:Hide()
  checks[i] = c
  return c
end

local function PlannedList()
  local map = TalentMap()
  if not next(map) then return {} end
  local skip = Skipped()
  local nextName = ns.NextTalent()
  local want, order = {}, {}
  for lvl = 10, 60 do
    local entry = ns.talents[lvl]
    local name, w
    if entry then name, w = entry:match("^(.-)%s+(%d+)/%d+$") end -- "a and f()" would keep only the first value
    w = tonumber(w)
    if name and w then
      if not want[name] then order[#order + 1] = name end
      if not want[name] or w > want[name] then want[name] = w end
    end
  end
  local out, done = {}, {}
  for _, name in ipairs(order) do
    local t = map[name]
    if t and (t.rank or 0) >= want[name] then
      done[#done + 1] = { name = name, t = t }
    elseif t and not skip[name] and name ~= nextName then
      out[#out + 1] = { name = name, t = t }
    end
  end
  return out, done
end

local function GetMark(i)
  if marks[i] then return marks[i] end
  local m = CreateFrame("Frame", nil, UIParent)
  m:SetFrameStrata("FULLSCREEN_DIALOG")
  if glow then m:SetFrameLevel(math.max(1, glow:GetFrameLevel() - 1)) end
  local Y = { 1, 0.82, 0 }
  local function Edge(p1, p2, w, h)
    local e = m:CreateTexture(nil, "OVERLAY")
    e:SetColorTexture(Y[1], Y[2], Y[3], 0.95)
    e:SetPoint(p1); e:SetPoint(p2)
    if w then e:SetWidth(w) end
    if h then e:SetHeight(h) end
  end
  Edge("TOPLEFT", "TOPRIGHT", nil, 2)
  Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
  Edge("TOPLEFT", "BOTTOMLEFT", 2, nil)
  Edge("TOPRIGHT", "BOTTOMRIGHT", 2, nil)
  local shine = m:CreateTexture(nil, "ARTWORK")
  shine:SetAllPoints()
  shine:SetColorTexture(Y[1], Y[2], Y[3], 0.12)
  -- Hide right away when the button scrolls away or the window closes.
  m:SetScript("OnUpdate", function(self)
    local b = self.btn
    if not b or not Seen(b) then self:Hide(); self.btn = nil end
  end)
  m:Hide()
  marks[i] = m
  return m
end

-- Replacement talent windows (Daylight UI and the like) draw their own window and leave
-- Blizzard's talent frame in place but invisible, so a search can also find buttons that
-- are nowhere near what you see. The window to mark is the one that holds the next talent's
-- button: its biggest ancestor that is clearly smaller than the screen.
local function WindowOf(btn)
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  local f, best = btn, nil
  for _ = 1, 20 do
    local okP, parent = pcall(f.GetParent, f)
    if not okP or not parent or parent == UIParent then break end
    f = parent
    local okR, _, _, w, h = pcall(f.GetRect, f)
    if okR and w and h and w * h < 0.7 * sw * sh then best = f end
  end
  return best
end

local function InWindow(win, btn)
  if not win then return true end
  local okC, bx, by = pcall(btn.GetCenter, btn)
  local okR, l, b, w, h = pcall(win.GetRect, win)
  if not (okC and okR and bx and by and l and w) then return true end
  local bs, ws = btn:GetEffectiveScale(), win:GetEffectiveScale()
  bx, by = bx * bs, by * bs
  l, b, w, h = l * ws, b * ws, w * ws, h * ws
  return bx >= l and bx <= l + w and by >= b and by <= b + h
end

local function UpdateMarks(root)
  if not root then HideMarks() return end
  local okL, list, done = pcall(PlannedList)
  if not okL then HideMarks() return end
  -- The window to mark: the one the next talent's button is in (when there is one).
  local win
  local nname, nt = ns.NextTalent()
  if nt and nname ~= "done" and TabOk(root, nt) then
    local okN, nb = pcall(FindButton, root, nt)
    if okN and nb then win = WindowOf(nb) end
  end
  -- One talent that can't be found (or errors) must not stop the rest, or the frames
  -- from the previous plan would stay up. The button is looked up fresh every time: the
  -- window reuses its buttons for other talents when it rebuilds.
  local function ButtonFor(p)
    local okB, btn = pcall(function()
      if not TabOk(root, p.t) then return nil end
      local b = FindButton(root, p.t)
      if b and Seen(b) and InWindow(win, b) then return b end
    end)
    return okB and btn or nil
  end
  local used = 0
  for _, p in ipairs(list) do
    local btn = ButtonFor(p)
    if btn then
      used = used + 1
      local m = GetMark(used)
      m.btn = btn
      m:ClearAllPoints()
      m:SetPoint("TOPLEFT", btn, "TOPLEFT", -3, 3)
      m:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 3, -3)
      m:Show()
    end
  end
  local ticks = 0
  for _, p in ipairs(done or {}) do
    local btn = ButtonFor(p)
    if btn then
      ticks = ticks + 1
      local c = GetCheck(ticks)
      c.btn = btn
      c:ClearAllPoints()
      c:SetPoint("CENTER", btn, "TOPRIGHT", 2, 2)
      c:Show()
    end
  end
  HideMarks(used + 1, ticks + 1)
end

local function UpdateGlow()
  if not glow then return end
  local root = ShownRoot()
  if not root then
    HideGlow()
    HideMarks()
    if hint then hint:Hide() end
    return
  end

  -- The spells window also holds the Spellbook: only mark talents while the Talents tab shows.
  local tf = rawget(root, "TalentsFrame")
  if tf and tf.IsVisible then
    local okV, vis = pcall(tf.IsVisible, tf)
    if okV and not vis then
      HideGlow()
      HideMarks()
      if hint then hint:Hide() end
      return
    end
  end

  pcall(UpdateMarks, root)

  local line = NextText()
  if hint and line then
    -- Never parented to Blizzard's window (that taints it): our own frame, anchored to it.
    hint:ClearAllPoints()
    -- Inside the window at the bottom, so it can't end up above the top of the screen.
    hint:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 24, 14)
    hint:SetText("@ADDON@: " .. line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    hint:Show()
  end

  local name, t = ns.NextTalent()
  if not t or name == "done" then HideGlow(); return end
  if not TabOk(root, t) then HideGlow(); return end

  local btn = FindButton(root, t)
  if not btn or not Seen(btn) then HideGlow(); return end
  if glow.btn == btn and glow:IsShown() then return end -- already there: don't restart the animation
  glow.btn = btn
  -- Our own frame on top of the window, only anchored to the button (not parented).
  glow:ClearAllPoints()
  glow:SetPoint("TOPLEFT", btn, "TOPLEFT", -5, 5)
  glow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 5, -5)
  glow:Show()
end

local function HookRoot(f)
  if roots[f] then return end
  roots[f] = true
  pcall(f.HookScript, f, "OnShow", function() C_Timer.After(0.1, function() pcall(UpdateGlow) end) end)
  pcall(f.HookScript, f, "OnHide", function() HideGlow() HideMarks() if hint then hint:Hide() end end)
end

local function ScanRoots()
  for f in pairs(FindRoots()) do HookRoot(f) end
  pcall(UpdateGlow) -- the window may already be open
end

local function SetupTalentUI()
  if glow then return end
  -- The marker: a thick green frame around the talent that pulses, and a big green
  -- arrow above it that bobs up and down.
  glow = CreateFrame("Frame", nil, UIParent)
  glow:SetFrameStrata("FULLSCREEN_DIALOG")
  -- Hide right away when the button scrolls away or the window closes.
  glow:SetScript("OnUpdate", function(self)
    local b = self.btn
    if not b or not Seen(b) then HideGlow() end
  end)
  local G = { 0.25, 1, 0.35 }
  local border = CreateFrame("Frame", nil, glow)
  border:SetAllPoints()
  local function Edge(p1, p2, w, h)
    local e = border:CreateTexture(nil, "OVERLAY")
    e:SetColorTexture(G[1], G[2], G[3], 1)
    e:SetPoint(p1); e:SetPoint(p2)
    if w then e:SetWidth(w) end
    if h then e:SetHeight(h) end
  end
  Edge("TOPLEFT", "TOPRIGHT", nil, 3)
  Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 3)
  Edge("TOPLEFT", "BOTTOMLEFT", 3, nil)
  Edge("TOPRIGHT", "BOTTOMRIGHT", 3, nil)
  local shine = border:CreateTexture(nil, "ARTWORK")
  shine:SetAllPoints()
  shine:SetColorTexture(G[1], G[2], G[3], 0.18)
  local pulse = border:CreateAnimationGroup()
  local a = pulse:CreateAnimation("Alpha")
  a:SetFromAlpha(1)
  a:SetToAlpha(0.45)
  a:SetDuration(0.7)
  pulse:SetLooping("BOUNCE")
  pulse:Play()

  -- The waypoint arrow from Media, turned to point down at the talent.
  local plus = glow:CreateTexture(nil, "OVERLAY")
  plus:SetTexture(ns.MEDIA .. "Arrow")
  plus:SetSize(34, 34)
  plus:SetRotation(math.pi)
  plus:SetVertexColor(G[1], G[2], G[3])
  plus:SetPoint("BOTTOM", glow, "TOP", 0, 0)
  local bob = plus:CreateAnimationGroup() -- only the plus moves
  local m = bob:CreateAnimation("Translation")
  m:SetOffset(0, 7)
  m:SetDuration(0.5)
  m:SetSmoothing("IN_OUT")
  bob:SetLooping("BOUNCE")
  glow:SetScript("OnShow", function() bob:Play(); pulse:Play() end)
  glow:Hide()

  local hintFrame = CreateFrame("Frame", nil, UIParent)
  hintFrame:SetFrameStrata("FULLSCREEN_DIALOG")
  hintFrame:SetAllPoints(UIParent)
  hint = hintFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  hint:Hide()

  if PlayerTalentFrame_Update then hooksecurefunc("PlayerTalentFrame_Update", function() pcall(UpdateGlow) end) end
  if PanelTemplates_SetTab then
    hooksecurefunc("PanelTemplates_SetTab", function(f)
      if roots[f] then C_Timer.After(0.05, function() pcall(UpdateGlow) end) end
    end)
  end
  pcall(ScanRoots)

  -- While a talent window is open, keep the glow on the right button: the modern
  -- window rebuilds its buttons when you click, search or switch loadouts.
  local acc = 0
  local ticker = CreateFrame("Frame")
  ticker:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + elapsed
    if acc < 1 then return end
    acc = 0
    if ShownRoot() then pcall(UpdateGlow) end
  end)
end

-- /@SLASH@ talentui: what the addon found, for when the glow doesn't show.
local function DebugTalentUI()
  pcall(ScanRoots)
  local names = {}
  for f in pairs(roots) do
    local ok, n = pcall(f.GetName, f)
    local okS, shown = pcall(f.IsShown, f)
    local okA, a = pcall(f.GetEffectiveAlpha, f)
    local okR, l, b = pcall(f.GetRect, f)
    table.insert(names, tostring(ok and n or "?") .. (okS and shown and (" (open, alpha " ..
      string.format("%.2f", okA and a or -1) .. (okR and l and string.format(", at %d,%d", l, b) or "") .. ")") or ""))
  end
  ns.Print("talent windows: " .. (#names > 0 and table.concat(names, ", ") or "none"))
  local name, t = ns.NextTalent()
  ns.Print("next talent: " .. tostring(name) .. (t and (" tab " .. t.tab .. " #" .. tostring(t.index) .. " icon " .. tostring(t.icon)) or ""))
  if t then ns.Print("  tier " .. tostring(t.tier) .. " column " .. tostring(t.column)) end
  -- For bug reports: planned talents the game's tree doesn't list, and every talent the
  -- addon found (tab, row, rank, spell, position), so a mismatch shows in one paste.
  local map = TalentMap()
  local planned, missing = {}, {}
  for lvl = 10, 60 do
    local entry = ns.talents and ns.talents[lvl]
    local pn = entry and entry:match("^(.-)%s+%d+/%d+$")
    if pn and not planned[pn] then planned[pn] = true; if not map[pn] then missing[#missing + 1] = pn end end
  end
  local sk = {}
  for k in pairs(Skipped()) do sk[#sk + 1] = k end
  ns.Print("skipped: " .. (#sk > 0 and table.concat(sk, ", ") or "none"))
  ns.Print("trees: " .. table.concat(TREES or {}, ", ") .. "  missing from the game: " ..
    (#missing > 0 and table.concat(missing, ", ") or "none"))
  local rows = {}
  for n, v in pairs(map) do
    if ns.Eng(n) == n then
      table.insert(rows, string.format("%s t%s/r%s %s/%s s%s x%s y%s", n, tostring(v.tab), tostring(v.tier),
        tostring(v.rank), tostring(v.max), tostring(v.spellID), tostring(v.x), tostring(v.y)))
    end
  end
  table.sort(rows)
  for _, r in ipairs(rows) do ns.Print("  " .. r) end
  local root = ShownRoot()
  ns.Print("open window: " .. tostring(root and (root:GetName() or "no name") or "none") ..
    "  PlayerSpellsFrame: " .. tostring(PlayerSpellsFrame ~= nil) ..
    (PlayerSpellsFrame and ("/" .. tostring(PlayerSpellsFrame:IsShown())) or ""))
  if root and t then
    local tf = rawget(root, "TalentsFrame")
    ns.Print("  TalentsFrame: " .. tostring(tf ~= nil) .. "  by node: " ..
      tostring(tf and tf.GetTalentButtonByNodeID ~= nil) .. "  nodeID: " .. tostring(t.nodeID))
    local btn = FindButton(root, t)
    ns.Print("button: " .. (btn and tostring(btn:GetName() or "found (no name)") or "not found"))
    if btn then
      -- Where the button sits and which window it belongs to: if this doesn't change when
      -- you drag the window, the button is in a copy the window doesn't move.
      local okR, l, b = pcall(btn.GetRect, btn)
      local okA, a = pcall(btn.GetEffectiveAlpha, btn)
      local chain, f = {}, btn
      for _ = 1, 12 do
        local okP, parent = pcall(f.GetParent, f)
        if not okP or not parent or parent == UIParent then break end
        f = parent
        local okN, n = pcall(f.GetName, f)
        if okN and n then table.insert(chain, n) end
      end
      ns.Print(string.format("  at %s, alpha %.2f, in %s", okR and l and string.format("%d,%d", l, b) or "?",
        okA and a or -1, #chain > 0 and table.concat(chain, " < ") or "?"))
    end
  else
    ns.Print("open the talent window and run this again.")
  end
  local ok, err = pcall(UpdateGlow)
  ns.Print("glow: " .. (ok and "ok" or ("error " .. tostring(err))) .. "  shown: " ..
    tostring(glow and glow:IsShown()) .. "  hint: " .. tostring(hint and hint:IsShown()))
  -- The yellow frames: how many talents are left in the plan, which ones have a button.
  local okP, list = pcall(PlannedList)
  if not okP then
    ns.Print("yellow: error in PlannedList: " .. tostring(list))
  else
    ns.Print("yellow: " .. #list .. " planned talents left")
    local okM, errM = pcall(UpdateMarks, root)
    local shown = 0
    for _, m in ipairs(marks) do if m:IsShown() then shown = shown + 1 end end
    ns.Print("  frames shown: " .. shown .. (okM and "" or ("  ERROR " .. tostring(errM))))
    local all = {}
    for _, p in ipairs(list) do all[#all + 1] = p.name .. "(" .. tostring(p.t.tab) .. ")" end
    for i = 1, #all, 6 do ns.Print("  plan: " .. table.concat(all, ", ", i, math.min(i + 5, #all))) end
    for i = 1, math.min(#list, 3) do
      local p = list[i]
      local okF, b = pcall(FindButton, root or UIParent, p.t)
      ns.Print(string.format("  %s (tab %s rank %s/%s): %s", p.name, tostring(p.t.tab), tostring(p.t.rank),
        tostring(p.t.max), okF and (b and (b:IsVisible() and "button visible" or "button hidden") or "no button") or ("error " .. tostring(b))))
    end
  end
  -- What's under the mouse: hover a talent in the window while you type the command.
  local focus
  if GetMouseFoci then
    local ok, list = pcall(GetMouseFoci)
    focus = ok and type(list) == "table" and list[1]
  elseif GetMouseFocus then
    local ok, f = pcall(GetMouseFocus)
    focus = ok and f
  end
  if focus and focus ~= WorldFrame then
    local chain, f = {}, focus
    for _ = 1, 6 do
      if not f then break end
      local ok, n = pcall(f.GetName, f)
      table.insert(chain, tostring(ok and n or "?"))
      local okP, p = pcall(f.GetParent, f)
      f = okP and p or nil
    end
    ns.Print("under mouse: " .. table.concat(chain, " < "))
    local fields = {}
    for k, v in pairs(focus) do
      if type(k) == "string" and (type(v) == "number" or type(v) == "string" or type(v) == "boolean") then
        table.insert(fields, k .. "=" .. tostring(v))
      end
    end
    table.sort(fields)
    ns.Print("  fields: " .. (#fields > 0 and table.concat(fields, ", ", 1, math.min(#fields, 25)) or "none"))
    local texs = {}
    for _, r in ipairs({ focus:GetRegions() }) do
      if r.IsObjectType and r:IsObjectType("Texture") then
        local ok, tex = pcall(r.GetTexture, r)
        if ok and tex then table.insert(texs, tostring(tex)) end
      end
    end
    ns.Print("  textures: " .. (#texs > 0 and table.concat(texs, ", ", 1, math.min(#texs, 6)) or "none"))
  end
end
ns.RegisterCommand("talentui", false, DebugTalentUI)

function ns.RefreshTalentGlow() pcall(UpdateGlow) end

-- Celebrate when the last talent of the plan goes in (not when you log in already done).
local wasDone
local function CheckPlanDone()
  local ok, name = pcall(ns.NextTalent)
  local done = ok and name == "done"
  if done and wasDone == false and ns.CelebratePlanDone then ns.CelebratePlanDone() end
  wasDone = done
end

local function OnPointsChanged()
  cachedMap = nil
  ns.RefreshMain()
  pcall(UpdateGlow)
  C_Timer.After(0.5, CheckPlanDone)
end

ns.RegisterModule(function()
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("ADDON_LOADED")
  ev:RegisterEvent("CHARACTER_POINTS_CHANGED")
  -- The modern talent system: points spent, staged or applied.
  for _, e in ipairs({ "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED", "TRAIT_TREE_CURRENCY_INFO_UPDATED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:RegisterEvent("PLAYER_LEVEL_UP")
  ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
      if type(arg1) == "string" and (arg1:find("Talent") or arg1:find("PlayerSpells")) then
        pcall(SetupTalentUI)
        C_Timer.After(0.5, function() pcall(ScanRoots) end)
      end
    else
      ns.Debounce("talents", 0.3, OnPointsChanged)
    end
  end)
  pcall(SetupTalentUI)
  -- Windows made after login (Forever's talent window can be one) are found a bit later,
  -- and again whenever the talent key may have created a new window.
  C_Timer.After(3, function() pcall(ScanRoots) end)
  if ToggleTalentFrame then
    hooksecurefunc("ToggleTalentFrame", function()
      C_Timer.After(0.1, function() pcall(ScanRoots); pcall(UpdateGlow) end)
    end)
  end

  ns.AddStatusProvider(function()
    local line = NextText()
    if not line then return nil end
    local name, t = ns.NextTalent()
    local icon = (t and t.icon) or "Interface\\Icons\\Ability_Marksmanship"
    local u = Unspent()
    if u and u > 0 and name ~= "done" then
      -- A point to spend goes under "Do this now"; clicking opens the talent window.
      return { action = true, icon = icon, click = OpenTalents, rclick = name ~= "done" and ns.SkipTalent or nil,
        tip = ns.T("PW_CLICK_TALENT"), text = line .. " |cff60ff60" .. ns.T("POINTS_TO_SPEND", u) .. "|r" }
    end
    return { icon = icon, text = line, click = OpenTalents, rclick = name ~= "done" and ns.SkipTalent or nil,
      tip = ns.T("PW_CLICK_TALENT") }
  end)

  C_Timer.After(5, function()
    local u = Unspent()
    local line = NextText()
    if u and u > 0 and line then
      ns.Print(ns.T("LOGIN_POINTS", u, line))
    end
  end)
end)

ns.RegisterCommand("skip", true, function(rest) ns.SkipTalent(rest) end)
