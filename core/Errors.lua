-- @ADDON@: catches Lua errors that come from this addon, so a bug report can carry the real
-- error text. The game's own error handling still runs (BugSack and the default popup work as
-- before); we only keep a copy of ours. /@SLASH@ bug opens a window with the text to copy.
local ADDON, ns = ...

local MAX = 10
local told

local function Version()
  local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if not f then return "?" end
  local ok, v = pcall(f, ADDON, "Version")
  return ok and v or "?"
end

local function Store()
  @ADDON@Global = @ADDON@Global or {}
  @ADDON@Global.errors = @ADDON@Global.errors or {}
  return @ADDON@Global.errors
end

local function Ours(msg, stack)
  local needle = "AddOns[\\/]" .. ADDON:gsub("%p", "%%%0")
  return (type(msg) == "string" and msg:find(needle)) or (type(stack) == "string" and stack:find(needle))
end

local function Clean(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("Interface[\\/]AddOns[\\/]", ""):gsub("|", "||"))
end

local function Record(msg)
  if issecretvalue and issecretvalue(msg) then return end
  msg = tostring(msg)
  local stack = debugstack and debugstack(3, 12, 0) or ""
  if not Ours(msg, stack) then return end
  local list = Store()
  for _, e in ipairs(list) do
    if e.msg == msg then
      e.count = (e.count or 1) + 1
      e.time = time and time() or 0
      return
    end
  end
  table.insert(list, 1, { msg = msg, stack = stack, count = 1, time = time and time() or 0,
    version = Version(), where = (GetRealZoneText and GetRealZoneText()) or "" })
  while #list > MAX do table.remove(list) end
  if not told and ns.Print and ns.T then
    told = true
    pcall(ns.Print, ns.T("BUG_CAUGHT"))
  end
end
ns.RecordError = Record -- for the tests

if geterrorhandler and seterrorhandler then
  local prev = geterrorhandler()
  seterrorhandler(function(msg, ...)
    pcall(Record, msg)
    if prev then return prev(msg, ...) end
  end)
end

-- The text for a bug report: addon version, client, class and level, then the errors.
function ns.BugReport()
  local class
  if UnitClass then class = select(2, UnitClass("player")) end
  local build = GetBuildInfo and select(1, GetBuildInfo()) or "?"
  local lines = {
    string.format("%s %s · client %s %s · %s %s", ADDON, tostring(Version()), tostring(build),
      GetLocale and GetLocale() or "?", tostring(class or "?"), tostring(UnitLevel and UnitLevel("player") or "?")),
  }
  local list = Store()
  if #list == 0 then
    table.insert(lines, ns.T("BUG_NONE"))
  else
    for i, e in ipairs(list) do
      table.insert(lines, "")
      table.insert(lines, string.format("#%d (x%d) %s", i, e.count or 1, Clean(e.msg)))
      for l in Clean(e.stack):gmatch("[^\n]+") do table.insert(lines, "  " .. l) end
    end
  end
  return table.concat(lines, "\n")
end

local box
local function Show()
  if not box then
    box = CreateFrame("Frame", "@ADDON@BugFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    box:SetSize(560, 360)
    box:SetPoint("CENTER")
    box:SetFrameStrata("DIALOG")
    box:EnableMouse(true)
    box:SetMovable(true)
    box:RegisterForDrag("LeftButton")
    box:SetScript("OnDragStart", box.StartMoving)
    box:SetScript("OnDragStop", box.StopMovingOrSizing)
    if box.SetBackdrop then
      box:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
      box:SetBackdropColor(0, 0, 0, 0.92)
    end
    local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText(ns.T("BUG_TITLE"))
    local close = CreateFrame("Button", nil, box, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    local sf = CreateFrame("ScrollFrame", "@ADDON@BugScroll", box, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -32)
    sf:SetPoint("BOTTOMRIGHT", -32, 40)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(ChatFontNormal)
    eb:SetWidth(500)
    eb:SetScript("OnEscapePressed", function() box:Hide() end)
    sf:SetScrollChild(eb)
    box.edit = eb
    local clear = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
    clear:SetSize(120, 22)
    clear:SetPoint("BOTTOMRIGHT", -12, 10)
    clear:SetText(ns.T("BUG_CLEAR"))
    clear:SetScript("OnClick", function()
      local l = Store(); for i = #l, 1, -1 do l[i] = nil end
      box.edit:SetText(ns.BugReport())
    end)
    local hint = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("BOTTOMLEFT", 12, 16)
    hint:SetText(ns.T("BUG_HINT"))
  end
  box.edit:SetText(ns.BugReport())
  box:Show()
  box.edit:SetFocus()
  box.edit:HighlightText()
end

ns.RegisterCommand("bug", true, function() Show() end)
