-- Flat dark style shared by the settings and quarantine windows: plain
-- colour textures (no backdrop templates), one gold accent, grey notes.
-- Every widget here is built from basic frames, so a client without the
-- usual templates still draws it.
local _, ns = ...

local Style = {}
ns.UI.Style = Style

Style.PALETTE = {
  window = { 0.082, 0.090, 0.106 }, card = { 0.106, 0.118, 0.137 }, border = { 0.169, 0.184, 0.212 },
  line = { 0.137, 0.149, 0.173 }, track = { 0.165, 0.180, 0.208 }, text = { 0.91, 0.90, 0.88 },
  soft = { 0.765, 0.776, 0.800 }, muted = { 0.608, 0.627, 0.659 }, dim = { 0.49, 0.51, 0.54 },
  gold = { 0.886, 0.706, 0.298 }, goldLight = { 0.941, 0.788, 0.416 }, goldDark = { 0.78, 0.60, 0.20 },
  goldShade = { 0.227, 0.165, 0.071 }, ink = { 0.10, 0.08, 0.02 }, green = { 0.435, 0.812, 0.592 },
  button = { 0.149, 0.165, 0.192 }, buttonBorder = { 0.227, 0.247, 0.282 }, tag = { 0.133, 0.149, 0.176 },
}

local CLOSE_TEXTURE = "Interface\\Buttons\\UI-StopButton"
local CHECK_TEXTURE = "Interface\\Buttons\\UI-CheckBox-Check"

local function paint(texture, color, alpha)
  texture:SetColorTexture(color[1], color[2], color[3], alpha or 1)
end
Style.Paint = paint

-- Wraps a click or refresh handler: an error prints one short chat line
-- instead of opening the client error window. Returns the wrapped function.
local ERROR_CHARS = 80
function Style.Safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok then
      local message = string.match(tostring(err), "^[^\n]*") or ""
      message = string.gsub(message, "^.-:%d+: ", "")
      local Normalize = ns.Core.Normalize
      if #message > ERROR_CHARS then
        message = Normalize.TruncateUTF8(message, ERROR_CHARS) .. "..."
      end
      ns.Print(string.format(ns.L.UI_ERROR, Normalize.EscapeForDisplay(message)))
    end
  end
end

-- Background and 1 px border on a frame. Box(frame, nil, border) draws the
-- border only. Recolour later with frame:SetBoxColors(background, border).
function Style.Box(frame, background, border)
  local P = Style.PALETTE
  frame.bg = frame:CreateTexture(nil, "BACKGROUND")
  frame.bg:SetAllPoints()
  frame.edges = {}
  for index, side in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil } }) do
    local edge = frame:CreateTexture(nil, "BORDER")
    edge:SetPoint(side[1], frame, side[1], 0, 0)
    edge:SetPoint(side[2], frame, side[2], 0, 0)
    if side[3] then edge:SetWidth(side[3]) else edge:SetHeight(side[4]) end
    frame.edges[index] = edge
  end
  function frame.SetBoxColors(self, fill, line)
    if fill then
      paint(self.bg, fill)
      self.bg:Show()
    else
      self.bg:Hide()
    end
    for _, edge in ipairs(self.edges) do paint(edge, line or P.border) end
  end
  frame:SetBoxColors(background == nil and P.card or background, border)
  return frame
end

-- A plain coloured rectangle (separators, dots, switch parts).
function Style.Rect(parent, color, layer)
  local texture = parent:CreateTexture(nil, layer or "ARTWORK")
  paint(texture, color)
  return texture
end

-- Text at a given size and colour in the game's font. Single line unless
-- wrapped with Style.Wrap.
function Style.Label(parent, size, color, justify)
  local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  if text.GetFont then
    local file, _, flags = text:GetFont()
    if file then text:SetFont(file, size or 12, flags) end
  end
  local c = color or Style.PALETTE.text
  text:SetTextColor(c[1], c[2], c[3])
  text:SetJustifyH(justify or "LEFT")
  text:SetJustifyV("TOP")
  if text.SetWordWrap then text:SetWordWrap(false) end
  return text
end

function Style.Wrap(text, width)
  text:SetWidth(width)
  if text.SetWordWrap then text:SetWordWrap(true) end
  if text.SetSpacing then text:SetSpacing(2) end
  return text
end

function Style.TextHeight(text)
  local value = text:GetText()
  if not value or value == "" then return 0 end
  return math.ceil(text:GetStringHeight())
end

function Style.TextWidth(text)
  local value = text:GetText()
  if not value or value == "" then return 0 end
  return math.ceil(text:GetStringWidth())
end

-- Tooltip on hover; text is a string or a function returning one.
function Style.Tooltip(frame, text)
  frame:SetScript("OnEnter", function(self)
    local value = type(text) == "function" and text(self) or text
    if type(GameTooltip) ~= "table" or not value or value == "" then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(value, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function()
    if type(GameTooltip) == "table" then GameTooltip:Hide() end
  end)
end

-- Flat button. kind: "primary" (gold), "secondary" (grey), "link" (text only).
-- SetActive(false) disables it and dims it.
function Style.Button(parent, label, width, height, kind, onClick)
  local P = Style.PALETTE
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width or 110, height or 30)
  button.kind = kind or "secondary"
  if button.kind ~= "link" then
    Style.Box(button, button.kind == "primary" and P.gold or P.button,
      button.kind == "primary" and P.goldDark or P.buttonBorder)
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.08)
  end
  local color = button.kind == "primary" and P.ink or (button.kind == "link" and P.muted or P.text)
  button.label = Style.Label(button, button.kind == "link" and 11 or 12, color, "CENTER")
  button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
  button.label:SetText(label or "")
  if button.kind == "link" then
    -- Underline so the link reads as clickable without relying on colour.
    button.underline = Style.Rect(button, P.muted)
    button.underline:SetHeight(1)
    button.underline:SetPoint("TOPLEFT", button.label, "BOTTOMLEFT", 0, -1)
    button.underline:SetPoint("TOPRIGHT", button.label, "BOTTOMRIGHT", 0, -1)
  end
  function button.SetLabel(self, text) self.label:SetText(text or "") end
  function button.SetActive(self, on)
    self:SetEnabled(on and true or false)
    self:SetAlpha(on and 1 or 0.45)
  end
  button:SetScript("OnClick", Style.Safe(function() if onClick then onClick(button) end end))
  return button
end

-- Small square button drawing the close cross.
function Style.CloseButton(parent, size, onClick)
  local button = Style.Button(parent, "", size, size, "secondary", onClick)
  local cross = button:CreateTexture(nil, "ARTWORK")
  local inner = math.floor(size * 0.57)
  cross:SetSize(inner, inner)
  cross:SetPoint("CENTER")
  cross:SetTexture(CLOSE_TEXTURE)
  button.cross = cross
  return button
end

-- Light knob on the gold track: on and off read at a glance (in game 2026-12-09
-- the dark knob was hard to see).
local KNOB_ON = { 0.98, 0.96, 0.90 }

-- On/off switch: 36x20 track with a 14x14 knob; gold when on, grey when off.
-- Drawn inside `parent` (usually a clickable row); SetOn(boolean) repaints.
function Style.Switch(parent)
  local P = Style.PALETTE
  local switch = CreateFrame("Frame", nil, parent)
  switch:SetSize(36, 20)
  switch.track = Style.Rect(switch, P.track, "ARTWORK")
  switch.track:SetAllPoints()
  switch.knob = switch:CreateTexture(nil, "OVERLAY")
  switch.knob:SetSize(16, 16)
  function switch.SetOn(self, on)
    self.on = on and true or false
    paint(self.track, self.on and P.gold or P.track)
    paint(self.knob, self.on and KNOB_ON or P.dim)
    self.knob:ClearAllPoints()
    if self.on then
      self.knob:SetPoint("RIGHT", self, "RIGHT", -2, 0)
    else
      self.knob:SetPoint("LEFT", self, "LEFT", 2, 0)
    end
  end
  switch:SetOn(false)
  return switch
end

-- Flat 16x16 check box: gold with a dark tick when on, outlined when off.
function Style.Check(parent)
  local P = Style.PALETTE
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(16, 16)
  Style.Box(box, P.card, P.buttonBorder)
  box.tick = box:CreateTexture(nil, "OVERLAY")
  box.tick:SetSize(18, 18)
  box.tick:SetPoint("CENTER", box, "CENTER", 0, 0)
  box.tick:SetTexture(CHECK_TEXTURE)
  box.tick:SetVertexColor(P.ink[1], P.ink[2], P.ink[3])
  function box.SetOn(self, on)
    self.on = on and true or false
    self:SetBoxColors(self.on and P.gold or P.card, self.on and P.goldDark or P.buttonBorder)
    if self.on then self.tick:Show() else self.tick:Hide() end
  end
  box:SetOn(false)
  return box
end

-- Template-less window: dark box, header with title and close button, a
-- line under the header, Escape closes, draggable. Returns the frame.
function Style.Window(name, width, height, header)
  local P = Style.PALETTE
  local frame = CreateFrame("Frame", name, UIParent)
  frame:Hide()
  Style.Box(frame, P.window, P.border)
  frame:SetSize(width, height)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  if type(UISpecialFrames) == "table" then
    local listed = false
    for index = 1, #UISpecialFrames do
      if UISpecialFrames[index] == name then listed = true break end
    end
    if not listed then
      table.insert(UISpecialFrames, name) -- Escape closes
    end
  end
  frame.closeButton = Style.CloseButton(frame, 28, function() frame:Hide() end)
  frame.closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -14)
  frame.headerRule = Style.Rect(frame, P.line)
  frame.headerRule:SetHeight(1)
  frame.headerRule:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -header)
  frame.headerRule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -header)
  return frame
end

-- Anchors a region by its top-left corner to the frame's top-left corner,
-- x to the right and y downwards.
function Style.Place(region, frame, x, y)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
end
