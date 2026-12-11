-- Settings panel (spec §11). Built lazily on /fcg config from basic frames
-- only (no templates, no protected actions), so it is safe to open in combat.
-- Every switch goes through Config.Store, the single validation path.
--
-- Layout: one column of cards inside PAD; layout() places every element
-- with a running vertical cursor using the measured height of its text, so
-- wrapped lines can never overlap the next row or leave the frame.
local _, ns = ...

local Normalize = ns.Core.Normalize
local Commands = ns.UI.Commands
local Style = ns.UI.Style
local P = Style.PALETTE
local Place, TextHeight, TextWidth = Style.Place, Style.TextHeight, Style.TextWidth
local Safe = Style.Safe

local Panel = {}
ns.UI.Panel = Panel

local WIDTH = 560
local PAD = 18
local HEADER = 56
local CONTENT = WIDTH - 2 * PAD
local INSET = 16               -- horizontal padding inside a card
local SECTION_GAP = 14
local SWITCH_W, SWITCH_H = 36, 20
local QUARANTINE_W = 124
local ADD_W = 80
local CHIP_H = 24
local MAX_CHANNELS = 12
local CHANNEL_COLUMNS = 2
local CHANNEL_ROW = 26

local function displayList(keys)
  local L = ns.L
  local shown = {}
  for index = 1, #keys do
    shown[index] = Normalize.EscapeForDisplay(keys[index])
  end
  return #shown > 0 and table.concat(shown, ", ") or L.NONE
end

local function sortedKeys(map)
  local keys = {}
  for key in pairs(map) do keys[#keys + 1] = key end
  table.sort(keys)
  return keys
end

local function card(frame)
  local holder = CreateFrame("Frame", nil, frame)
  Style.Box(holder, P.card, P.border)
  return holder
end

local function sectionHeader(frame, text)
  local label = Style.Label(frame, 11, P.muted)
  label:SetText(string.upper(text))
  return label
end

local function hover(button)
  local light = button:CreateTexture(nil, "HIGHLIGHT")
  light:SetAllPoints()
  light:SetColorTexture(1, 1, 1, 0.04)
end

-- One removable chip per custom word; created on demand, reused afterwards.
local function newChip(frame, runtime)
  local L = ns.L
  local chip = CreateFrame("Frame", nil, frame)
  Style.Box(chip, P.button, P.buttonBorder)
  chip:SetHeight(CHIP_H)
  chip.label = Style.Label(chip, 12, P.text)
  chip.label:SetPoint("TOPLEFT", chip, "TOPLEFT", 10, -6)
  chip.remove = CreateFrame("Button", nil, chip)
  chip.remove:SetSize(16, 16)
  hover(chip.remove)
  local cross = chip.remove:CreateTexture(nil, "ARTWORK")
  cross:SetSize(10, 10)
  cross:SetPoint("CENTER")
  cross:SetTexture("Interface\\Buttons\\UI-StopButton")
  Style.Tooltip(chip.remove, function()
    return string.format(L.PANEL_TERM_REMOVE, chip.label:GetText() or "")
  end)
  chip.remove:SetScript("OnClick", Safe(function()
    if chip.termId then
      Commands.Execute(runtime, "term remove " .. chip.termId, ns.Print)
      Panel.Refresh()
    end
  end))
  return chip
end

function Panel.Build(runtime)
  local L = ns.L
  local store, db = runtime.store, runtime.db
  local frame = Style.Window("ForeverChatGuardPanel", WIDTH, 600, HEADER)
  local w = {}
  frame.widgets = w

  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -18)
  icon:SetTexture("Interface\\AddOns\\ForeverChatGuard\\Media\\icon")
  w.title = Style.Label(frame, 15, P.gold)
  w.title:SetText(L.ADDON_TITLE)
  Place(w.title, frame, PAD + 30, 21)
  Style.Tooltip(frame.closeButton, L.PANEL_CLOSE)

  -- Status card: plain sentence, session counters, warnings, quarantine.
  w.statusCard = card(frame)
  w.dot = Style.Rect(w.statusCard, P.dim)
  w.dot:SetSize(10, 10)
  local textWidth = CONTENT - 2 * INSET - 24 - QUARANTINE_W - 12
  w.state = Style.Wrap(Style.Label(w.statusCard, 14, P.text), textWidth)
  w.session = Style.Wrap(Style.Label(w.statusCard, 12, P.muted), textWidth)
  w.notes = Style.Wrap(Style.Label(w.statusCard, 11, P.goldLight), textWidth)
  w.quarantine = Style.Button(w.statusCard, L.PANEL_QUARANTINE, QUARANTINE_W, 30, "secondary", function()
    if ns.UI.Quarantine then ns.UI.Quarantine.Show(runtime) end
  end)

  -- Rules: label, grey explanation, switch. The whole row is clickable.
  w.rulesHeader = sectionHeader(frame, L.PANEL_RULES)
  w.rulesCard = card(frame)
  local toggles = {
    { L.PANEL_ENABLED, L.PANEL_ENABLED_HELP,
      function() return db.enabled end,
      function(v) if v then runtime.engine:ResetBreaker() end store:SetEnabled(v) end },
    { L.PANEL_FILTER, L.PANEL_FILTER_HELP,
      function() return db.mode == "filter" end,
      function(v)
        if v and not runtime.adapter.caps.filter then
          ns.Print(L.STATUS_FILTER_NEEDS_CAPABILITY)
          return
        end
        store:SetMode(v and "filter" or "observe")
      end },
    { L.PANEL_DUP, L.PANEL_DUP_HELP,
      function() return db.duplicate.enabled end,
      function(v) store:SetDuplicate(v, nil) end },
    { L.PANEL_FLOOD, L.PANEL_FLOOD_HELP,
      function() return db.flood.enabled end,
      function(v) store:SetFlood(v, nil, nil) end },
    { L.PANEL_TERMS, L.PANEL_TERMS_HELP,
      function() return db.customTerms.enabled end,
      function(v) store:SetTermsEnabled(v) end },
  }
  local labelWidth = CONTENT - 2 * INSET - SWITCH_W - 16
  w.toggles = {}
  for index = 1, #toggles do
    local spec = toggles[index]
    local row = CreateFrame("Button", nil, w.rulesCard)
    hover(row)
    local label = Style.Wrap(Style.Label(row, 13, P.text), labelWidth)
    label:SetText(spec[1])
    local help = Style.Wrap(Style.Label(row, 11, P.muted), labelWidth)
    help:SetText(spec[2])
    local switch = Style.Switch(row)
    local divider = Style.Rect(w.rulesCard, P.line)
    divider:SetHeight(1)
    row:SetScript("OnClick", Safe(function()
      spec[4](not spec[3]())
      Panel.Refresh()
    end))
    w.toggles[index] = { row = row, label = label, help = help, switch = switch, divider = divider, get = spec[3] }
  end

  -- My words: removable chips, input and Add button (Enter adds too).
  w.termsHeader = sectionHeader(frame, L.PANEL_MY_TERMS)
  w.termsCard = card(frame)
  w.termsEmpty = Style.Label(w.termsCard, 12, P.dim)
  w.termsEmpty:SetText(L.PANEL_TERMS_EMPTY)
  w.chips = {}
  w.termBox = CreateFrame("EditBox", nil, w.termsCard)
  w.termBox:SetAutoFocus(false)
  w.termBox:SetFontObject("GameFontHighlight")
  w.termBox:SetTextInsets(10, 10, 0, 0)
  w.termBox:SetMaxBytes(ns.Core.Defaults.LIMITS.maxRuleBytes + 1)
  w.termBox:EnableMouse(true)
  Style.Box(w.termBox, P.window, P.buttonBorder)
  w.termBox:SetSize(CONTENT - 2 * INSET - ADD_W - 8, 28)
  w.placeholder = Style.Label(w.termBox, 12, P.dim)
  w.placeholder:SetPoint("LEFT", w.termBox, "LEFT", 10, 0)
  w.placeholder:SetText(L.PANEL_TERM_PLACEHOLDER)
  local function updatePlaceholder()
    local empty = (w.termBox:GetText() or "") == ""
    if empty and not w.termBox:HasFocus() then w.placeholder:Show() else w.placeholder:Hide() end
  end
  w.addTerm = Style.Button(w.termsCard, L.PANEL_TERM_ADD, ADD_W, 28, "secondary", function()
    Commands.Execute(runtime, "term add " .. (w.termBox:GetText() or ""), ns.Print)
    w.termBox:SetText("")
    w.termBox:ClearFocus()
    updatePlaceholder()
    Panel.Refresh()
  end)
  w.termBox:SetScript("OnEnterPressed", function() w.addTerm:Click() end)
  w.termBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  w.termBox:SetScript("OnEditFocusGained", updatePlaceholder)
  w.termBox:SetScript("OnEditFocusLost", updatePlaceholder)
  w.termBox:SetScript("OnTextChanged", updatePlaceholder)
  Style.Tooltip(w.termBox, L.TERM_NOTE)

  -- Channels to watch: flat check boxes in two columns.
  w.channelsHeader = sectionHeader(frame, L.PANEL_CHANNELS)
  w.channelsCard = card(frame)
  w.channelsEmpty = Style.Wrap(Style.Label(w.channelsCard, 12, P.dim), CONTENT - 2 * INSET)
  w.channelsEmpty:SetText(L.PANEL_CHANNELS_EMPTY)
  w.channels = {}
  local columnWidth = (CONTENT - 2 * INSET) / CHANNEL_COLUMNS
  for index = 1, MAX_CHANNELS do
    local slot = CreateFrame("Button", nil, w.channelsCard)
    slot:SetSize(columnWidth - 8, 18)
    hover(slot)
    slot.check = Style.Check(slot)
    slot.check:SetPoint("TOPLEFT", slot, "TOPLEFT", 0, -1)
    slot.label = Style.Label(slot, 13, P.text)
    slot.label:SetWidth(columnWidth - 8 - 24)
    slot.label:SetPoint("TOPLEFT", slot, "TOPLEFT", 24, -2)
    slot:SetScript("OnClick", Safe(function(self)
      local item = self.item
      if not item then return end
      if item.selected then
        store:UnselectChannel(item.key)
      else
        store:SelectChannel(item.key, item.label)
      end
      Panel.Refresh()
    end))
    w.channels[index] = slot
  end

  -- Footer: author lists (edited with slash commands).
  w.footerRule = Style.Rect(frame, P.line)
  w.footerRule:SetHeight(1)
  w.authors = Style.Wrap(Style.Label(frame, 11, P.dim), CONTENT)

  frame:SetScript("OnShow", Safe(function() Panel.Refresh() end))
  -- Never keep keyboard focus once the panel is closed.
  frame:SetScript("OnHide", function() w.termBox:ClearFocus() end)
  store:OnChange(Safe(function()
    if Panel.frame == frame and frame:IsShown() then Panel.Refresh() end
  end))
  Panel.frame = frame
  Panel.runtime = runtime
  return frame
end

-- Positions every element from the top with a running cursor.
local function layout(frame)
  local w = frame.widgets
  local y = HEADER + 16

  -- Status card.
  local textX = INSET + 24
  local inner = 14
  Place(w.state, w.statusCard, textX, inner)
  inner = inner + TextHeight(w.state) + 3
  Place(w.session, w.statusCard, textX, inner)
  inner = inner + TextHeight(w.session)
  if TextHeight(w.notes) > 0 then
    inner = inner + 6
    Place(w.notes, w.statusCard, textX, inner)
    inner = inner + TextHeight(w.notes)
  end
  local statusH = math.max(inner + 14, 58)
  w.statusCard:SetSize(CONTENT, statusH)
  Place(w.statusCard, frame, PAD, y)
  Place(w.dot, w.statusCard, INSET, 18)
  Place(w.quarantine, w.statusCard, CONTENT - INSET - QUARANTINE_W, math.floor((statusH - 30) / 2))
  y = y + statusH + SECTION_GAP

  -- Rules.
  Place(w.rulesHeader, frame, PAD + 2, y)
  y = y + TextHeight(w.rulesHeader) + 6
  local rowY = 6
  for index = 1, #w.toggles do
    local t = w.toggles[index]
    local labelH, helpH = TextHeight(t.label), TextHeight(t.help)
    local rowH = math.max(9 + labelH + 2 + helpH + 9, SWITCH_H + 18)
    t.row:SetSize(CONTENT - 2, rowH)
    Place(t.row, w.rulesCard, 1, rowY)
    Place(t.label, t.row, INSET - 1, 9)
    Place(t.help, t.row, INSET - 1, 9 + labelH + 2)
    Place(t.switch, t.row, CONTENT - 2 - INSET + 1 - SWITCH_W, math.floor((rowH - SWITCH_H) / 2))
    rowY = rowY + rowH
    if index < #w.toggles then
      t.divider:ClearAllPoints()
      t.divider:SetPoint("TOPLEFT", w.rulesCard, "TOPLEFT", INSET, -rowY)
      t.divider:SetPoint("TOPRIGHT", w.rulesCard, "TOPRIGHT", -INSET, -rowY)
      t.divider:Show()
    else
      t.divider:Hide()
    end
  end
  w.rulesCard:SetSize(CONTENT, rowY + 6)
  Place(w.rulesCard, frame, PAD, y)
  y = y + rowY + 6 + SECTION_GAP

  -- My words: chips flow left to right and wrap.
  Place(w.termsHeader, frame, PAD + 2, y)
  y = y + TextHeight(w.termsHeader) + 6
  local inside = 12
  local chipX, chipRows, maxX = INSET, 0, CONTENT - INSET
  local anyChip = false
  for index = 1, #w.chips do
    local chip = w.chips[index]
    if chip.termId then
      if not anyChip then chipRows = 1 end
      local width = chip:GetWidth()
      if anyChip and chipX + width > maxX then
        chipX = INSET
        chipRows = chipRows + 1
      end
      Place(chip, w.termsCard, chipX, inside + (chipRows - 1) * (CHIP_H + 6))
      chipX = chipX + width + 6
      anyChip = true
    end
  end
  if anyChip then
    w.termsEmpty:Hide()
    inside = inside + chipRows * (CHIP_H + 6) - 6 + 10
  else
    w.termsEmpty:Show()
    Place(w.termsEmpty, w.termsCard, INSET, inside)
    inside = inside + TextHeight(w.termsEmpty) + 10
  end
  Place(w.termBox, w.termsCard, INSET, inside)
  Place(w.addTerm, w.termsCard, CONTENT - INSET - ADD_W, inside)
  inside = inside + 28 + 12
  w.termsCard:SetSize(CONTENT, inside)
  Place(w.termsCard, frame, PAD, y)
  y = y + inside + SECTION_GAP

  -- Channels to watch.
  Place(w.channelsHeader, frame, PAD + 2, y)
  y = y + TextHeight(w.channelsHeader) + 6
  local columnWidth = (CONTENT - 2 * INSET) / CHANNEL_COLUMNS
  local shown = 0
  for index = 1, #w.channels do
    local slot = w.channels[index]
    if slot.item then
      local column = shown % CHANNEL_COLUMNS
      Place(slot, w.channelsCard, INSET + column * columnWidth, 12 + math.floor(shown / CHANNEL_COLUMNS) * CHANNEL_ROW)
      shown = shown + 1
    end
  end
  local channelsH = 12 + math.ceil(shown / CHANNEL_COLUMNS) * CHANNEL_ROW - (CHANNEL_ROW - 18) + 12
  -- Say and Yell are always listed; until a public channel is seen, say so.
  if w.onlyLocalChannels then
    w.channelsEmpty:Show()
    Place(w.channelsEmpty, w.channelsCard, INSET, channelsH - 2)
    channelsH = channelsH - 2 + TextHeight(w.channelsEmpty) + 12
  else
    w.channelsEmpty:Hide()
  end
  w.channelsCard:SetSize(CONTENT, channelsH)
  Place(w.channelsCard, frame, PAD, y)
  y = y + channelsH + 16

  -- Footer.
  w.footerRule:ClearAllPoints()
  w.footerRule:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -y)
  w.footerRule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -y)
  y = y + 12
  Place(w.authors, frame, PAD, y)
  y = y + TextHeight(w.authors) + 12

  frame:SetHeight(y)
end

-- Plain sentence for the status card and the colour of its dot.
local function stateText(runtime)
  local L = ns.L
  local db = runtime.db
  local channels = 0
  for _ in pairs(db.channels) do channels = channels + 1 end
  if not db.enabled then
    return L.PANEL_STATE_OFF, P.dim, false
  elseif channels == 0 then
    return L.PANEL_STATE_NO_CHANNELS, P.dim, false
  elseif db.mode == "filter" and runtime.adapter.caps.filter then
    return channels == 1 and L.PANEL_STATE_FILTER_ONE or string.format(L.PANEL_STATE_FILTER, channels), P.green, true
  end
  return channels == 1 and L.PANEL_STATE_OBSERVE_ONE or string.format(L.PANEL_STATE_OBSERVE, channels), P.gold, false
end

local function refreshChips(frame, runtime)
  local w = frame.widgets
  local list = runtime.db.customTerms.list
  for index = 1, math.max(#list, #w.chips) do
    local entry, chip = list[index], w.chips[index]
    if entry and not chip then
      chip = newChip(w.termsCard, runtime)
      w.chips[index] = chip
    end
    if entry then
      chip.termId = entry.id
      chip.label:SetWidth(0) -- measure the natural width
      chip.label:SetText(Normalize.EscapeForDisplay(entry.text))
      local textW = math.min(TextWidth(chip.label), CONTENT - 2 * INSET - 34)
      chip.label:SetWidth(textW)
      chip:SetWidth(10 + textW + 6 + 16 + 6)
      Place(chip.remove, chip, 10 + textW + 6, 4)
      chip:SetAlpha(entry.enabled and 1 or 0.6)
      chip:Show()
    elseif chip then
      chip.termId = nil
      chip:Hide()
    end
  end
end

function Panel.Refresh()
  local frame, runtime = Panel.frame, Panel.runtime
  if not frame then return end
  local L = ns.L
  local w = frame.widgets
  local db, engine = runtime.db, runtime.engine

  local text, dot, filtering = stateText(runtime)
  w.state:SetText(text)
  Style.Paint(w.dot, dot)
  local c = engine.counters
  w.session:SetText(filtering and string.format(L.PANEL_SESSION_HIDDEN, c.evaluated, c.suppressed)
    or string.format(L.PANEL_SESSION_WOULD, c.evaluated, c.wouldSuppress))
  local notes = Commands.StatusNotes(runtime)
  if runtime.adapter:CompatibilityLabel() ~= L.COMPAT_VERIFIED then
    table.insert(notes, 1, string.format(L.PANEL_COMPAT, runtime.adapter:CompatibilityLabel()))
  end
  w.notes:SetText(table.concat(notes, "\n"))
  w.quarantine:SetLabel(string.format(L.PANEL_QUARANTINE_COUNT, #engine.quarantine:List(engine.clock())))

  for index = 1, #w.toggles do
    local row = w.toggles[index]
    row.switch:SetOn(row.get())
  end

  refreshChips(frame, runtime)

  local items = runtime.adapter:ChannelList()
  w.onlyLocalChannels = true
  for index = 1, math.min(#items, #w.channels) do
    local key = items[index].key
    if key ~= "say" and key ~= "yell" then w.onlyLocalChannels = false end
  end
  for index = 1, #w.channels do
    local slot, item = w.channels[index], items[index]
    slot.item = item
    if item then
      slot.label:SetText(Normalize.EscapeForDisplay(item.label or item.key))
      slot.check:SetOn(item.selected)
      slot:Show()
    else
      slot:Hide()
    end
  end

  w.authors:SetText(string.format(L.PANEL_AUTHORS_LINE,
    displayList(sortedKeys(db.allowlist)), displayList(sortedKeys(db.blocklist))))

  layout(frame)
end

function Panel.Toggle(runtime)
  if not Panel.frame then
    -- A failed build is not retried: the window has a global name and a
    -- second attempt would create a duplicate frame.
    local ok = not Panel.buildFailed and pcall(Panel.Build, runtime)
    if not ok then
      -- Missing widget API on this client: fall back to text output.
      Panel.frame = nil
      Panel.buildFailed = true
      Commands.Execute(runtime, "status", ns.Print)
      return
    end
  end
  if Panel.frame:IsShown() then
    Panel.frame:Hide()
  else
    Panel.frame:Show()
  end
end
