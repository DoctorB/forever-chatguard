-- Quarantine window (spec §4, §11): local, session-only, never re-sends text
-- to any chat channel. Chat text is rendered with every "|" escaped, so
-- colours, links and textures from other players are shown as plain text.
-- "Hidden" and "would hide" differ by their written tag, not only by colour.
local _, ns = ...

local Normalize = ns.Core.Normalize
local Commands = ns.UI.Commands
local Style = ns.UI.Style
local P = Style.PALETTE
local Place, TextWidth = Style.Place, Style.TextWidth

local Quarantine = {}
ns.UI.Quarantine = Quarantine

local ROWS = 5
local WIDTH = 700
local PAD = 18
local HEADER = 56
local CONTENT = WIDTH - 2 * PAD
local ROW_HEIGHT = 72
local LIST_TOP = HEADER + 14
local LIST_HEIGHT = ROWS * ROW_HEIGHT + 2
local FOOTER = 52
local HEIGHT = LIST_TOP + LIST_HEIGHT + 14 + FOOTER
local ROW_PAD = 14
local LINK_W, ALLOW_W = 84, 150
local TEXT_WIDTH = CONTENT - 2 - 2 * ROW_PAD - LINK_W - 4 - ALLOW_W - 14

local function newRow(list, index, runtime)
  local L = ns.L
  local row = CreateFrame("Frame", nil, list)
  row:SetSize(CONTENT - 2, ROW_HEIGHT)
  Place(row, list, 1, 1 + (index - 1) * ROW_HEIGHT)
  if index < ROWS then
    local divider = Style.Rect(row, P.line)
    divider:SetHeight(1)
    divider:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    divider:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
  end

  row.tag = CreateFrame("Frame", nil, row)
  row.tag:SetHeight(18)
  Style.Box(row.tag, P.goldShade, P.goldShade)
  row.tagText = Style.Label(row.tag, 10, P.goldLight, "CENTER")
  row.tagText:SetPoint("CENTER", row.tag, "CENTER", 0, 0)
  Place(row.tag, row, ROW_PAD, 10)

  row.author = Style.Label(row, 12, P.text)
  row.meta = Style.Label(row, 11, P.muted)
  row.text = Style.Label(row, 12, P.soft)
  row.text:SetWidth(TEXT_WIDTH)
  if row.text.SetMaxLines then row.text:SetMaxLines(1) end
  Place(row.text, row, ROW_PAD, 34)
  row.reason = Style.Label(row, 11, P.dim)
  row.reason:SetWidth(TEXT_WIDTH)
  Place(row.reason, row, ROW_PAD, 52)

  row.allow = Style.Button(row, L.PANEL_ALLOW_AUTHOR, ALLOW_W, 26, "secondary", function()
    if row.entry then
      Commands.Execute(runtime, "allowentry " .. row.entry.seq, ns.Print)
      Quarantine.Refresh()
    end
  end)
  Place(row.allow, row, CONTENT - 2 - ROW_PAD - ALLOW_W, math.floor((ROW_HEIGHT - 26) / 2))
  row.show = Style.Button(row, L.PANEL_SHOW_TEXT, LINK_W, 26, "link", function()
    if row.entry then
      Commands.Execute(runtime, "show " .. row.entry.seq, ns.Print)
    end
  end)
  Place(row.show, row, CONTENT - 2 - ROW_PAD - ALLOW_W - 4 - LINK_W, math.floor((ROW_HEIGHT - 26) / 2))
  return row
end

local function fillRow(row, entry)
  local L = ns.L
  row.entry = entry
  row.tagText:SetWidth(0) -- measure the natural width
  if entry.hidden then
    row.tag:SetBoxColors(P.goldShade, P.goldShade)
    row.tagText:SetTextColor(P.goldLight[1], P.goldLight[2], P.goldLight[3])
    row.tagText:SetText(L.QUARANTINE_TAG_HIDDEN)
  else
    row.tag:SetBoxColors(P.tag, P.buttonBorder)
    row.tagText:SetTextColor(P.muted[1], P.muted[2], P.muted[3])
    row.tagText:SetText(L.QUARANTINE_TAG_WOULD)
  end
  local tagW = TextWidth(row.tagText) + 14
  row.tag:SetWidth(tagW)
  row.tagText:SetWidth(tagW - 4)

  local x = ROW_PAD + tagW + 8
  row.author:SetWidth(0)
  row.author:SetText(Normalize.EscapeForDisplay(tostring(entry.authorLabel or "?")))
  local authorW = math.min(TextWidth(row.author), 180)
  row.author:SetWidth(authorW)
  Place(row.author, row, x, 12)
  x = x + authorW + 8
  row.meta:SetText(Normalize.EscapeForDisplay(tostring(entry.channelLabel or "?"))
    .. " \194\183 " .. (entry.receivedAt or "--:--:--"))
  row.meta:SetWidth(math.max(ROW_PAD + TEXT_WIDTH - x, 40))
  Place(row.meta, row, x, 13)

  row.text:SetText(Commands.PreviewText(entry))
  row.reason:SetText(Commands.FormatReason(entry) or "")
end

local function build(runtime)
  local L = ns.L
  local frame = Style.Window("ForeverChatGuardQuarantine", WIDTH, HEIGHT, HEADER)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", UIParent, "CENTER", 40, -40)
  Style.Tooltip(frame.closeButton, L.PANEL_CLOSE)

  frame.title = Style.Label(frame, 15, P.gold)
  frame.title:SetText(L.PANEL_QUARANTINE)
  Place(frame.title, frame, PAD, 21)
  frame.subtitle = Style.Label(frame, 12, P.muted)

  frame.list = CreateFrame("Frame", nil, frame)
  Style.Box(frame.list, P.card, P.border)
  frame.list:SetSize(CONTENT, LIST_HEIGHT)
  Place(frame.list, frame, PAD, LIST_TOP)

  frame.empty = Style.Label(frame.list, 12, P.dim, "CENTER")
  frame.empty:SetWidth(CONTENT - 40)
  Place(frame.empty, frame.list, 20, math.floor(LIST_HEIGHT / 2) - 8)
  frame.empty:SetText(L.QUARANTINE_EMPTY)

  frame.offset = 0
  frame.rows = {}
  for index = 1, ROWS do
    frame.rows[index] = newRow(frame.list, index, runtime)
  end

  local footerY = HEIGHT - FOOTER
  local rule = Style.Rect(frame, P.line)
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -footerY)
  rule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -footerY)
  frame.page = Style.Label(frame, 12, P.muted)
  frame.page:SetWidth(200)
  Place(frame.page, frame, PAD, footerY + 19)
  frame.next = Style.Button(frame, L.PANEL_NEXT, 100, 28, "secondary", function()
    frame.offset = frame.offset + ROWS
    Quarantine.Refresh()
  end)
  Place(frame.next, frame, WIDTH - PAD - 100, footerY + 12)
  frame.prev = Style.Button(frame, L.PANEL_PREV, 100, 28, "secondary", function()
    frame.offset = math.max(0, frame.offset - ROWS)
    Quarantine.Refresh()
  end)
  Place(frame.prev, frame, WIDTH - PAD - 100 - 8 - 100, footerY + 12)

  frame:SetScript("OnShow", Style.Safe(function() Quarantine.Refresh() end))
  Quarantine.frame, Quarantine.runtime = frame, runtime
  return frame
end

function Quarantine.Refresh()
  local frame, runtime = Quarantine.frame, Quarantine.runtime
  if not frame then return end
  local L = ns.L
  local entries = runtime.engine.quarantine:List(runtime.engine.clock())
  local total = #entries
  if frame.offset >= total then
    frame.offset = math.max(0, total - (total - 1) % ROWS - 1)
  end

  frame.subtitle:SetText(string.format(L.QUARANTINE_SUBTITLE, total))
  local subtitleX = PAD + TextWidth(frame.title) + 10
  frame.subtitle:SetWidth(WIDTH - subtitleX - 56)
  Place(frame.subtitle, frame, subtitleX, 23)

  for index = 1, ROWS do
    local row = frame.rows[index]
    local entry = entries[frame.offset + index]
    if entry then
      fillRow(row, entry)
      row:Show()
    else
      row.entry = nil
      row:Hide()
    end
  end
  if total == 0 then
    frame.empty:Show()
    frame.page:SetText("")
  else
    frame.empty:Hide()
    frame.page:SetText(string.format(L.QUARANTINE_PAGE, frame.offset + 1,
      math.min(frame.offset + ROWS, total), total))
  end
  frame.prev:SetActive(frame.offset > 0)
  frame.next:SetActive(frame.offset + ROWS < total)
end

-- Returns true when the window could be shown on this client.
-- A failed build is not retried (the window has a global name).
function Quarantine.Show(runtime)
  if not Quarantine.frame then
    local ok = not Quarantine.buildFailed and pcall(build, runtime)
    if not ok then
      Quarantine.frame = nil
      Quarantine.buildFailed = true
      return false
    end
  end
  Quarantine.frame:Show()
  Style.Safe(Quarantine.Refresh)()
  return true
end
