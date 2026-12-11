-- Geometry and behaviour of the settings and quarantine windows against a
-- mock widget API. Text size is estimated from the font size (average glyph
-- width), so these checks prove the layout rules (column alignment, no
-- overlap, inside the frame), not pixels.

local function newUI()
  local ui = { regions = {} }
  local function region(kind, parent, template)
    local r = { kind = kind, parent = parent, template = template, w = 0, h = 0, shown = true, scripts = {},
      enabled = true, alpha = 1 }
    ui.regions[#ui.regions + 1] = r
    function r:SetSize(w, h) self.w, self.h = w, h end
    function r:SetWidth(w) self.w = w end
    function r:SetHeight(h) self.h = h end
    function r:GetWidth() return self.w end
    function r:GetHeight() return self.h end
    function r:ClearAllPoints() self.point = nil end
    function r:SetPoint(p, rel, relP, x, y)
      if type(rel) == "number" then rel, relP, x, y = parent, p, rel, relP end
      self.point = { p, rel or parent, relP or p, x or 0, y or 0 }
    end
    function r:SetAllPoints() self.point = { "TOPLEFT", parent, "TOPLEFT", 0, 0 } end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:GetScript(name) return self.scripts[name] end
    function r:Click() if self.scripts.OnClick then self.scripts.OnClick(self) end end
    function r:SetEnabled(on) self.enabled = on end
    function r:SetAlpha(a) self.alpha = a end
    function r:SetFont(_, size) self.fontSize = size end
    function r:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
    function r:HasFocus() return false end
    local function metrics(self)
      local size = self.fontSize or ((self.template or ""):find("Small") and 10 or 12)
      return size * 0.55, size + 3
    end
    function r:GetStringWidth()
      local glyph = metrics(self)
      local widest = 0
      for piece in ((self.text or "") .. "\n"):gmatch("([^\n]*)\n") do
        widest = math.max(widest, #piece * glyph)
      end
      return widest
    end
    function r:GetStringHeight()
      local glyph, line = metrics(self)
      local lines = 0
      for piece in ((self.text or "") .. "\n"):gmatch("([^\n]*)\n") do
        if self.w > 0 and self.wrap then
          lines = lines + math.max(1, math.ceil(#piece * glyph / self.w))
        else
          lines = lines + 1
        end
      end
      return lines * line
    end
    function r:SetWordWrap(on) self.wrap = on end
    function r:CreateFontString(_, _, tpl) return region("FontString", self, tpl) end
    function r:CreateTexture() return region("Texture", self) end
    for _, name in ipairs({ "SetJustifyH", "SetJustifyV", "SetSpacing", "SetMaxLines",
      "SetClampedToScreen", "SetMovable", "EnableMouse", "RegisterForDrag", "SetFrameStrata",
      "SetAutoFocus", "SetMaxBytes", "ClearFocus", "StartMoving", "StopMovingOrSizing",
      "SetColorTexture", "SetTexture", "SetTexCoord", "SetVertexColor", "SetTextColor",
      "SetFontObject", "SetTextInsets" }) do
      r[name] = r[name] or function() end
    end
    return r
  end
  ui.CreateFrame = function(kind, _, parent, template)
    return region(kind, parent, template)
  end
  return ui
end

-- Width and height as drawn: a font string without a width takes its text's.
local function size(r)
  if r.kind == "FontString" then
    return (r.w > 0 and r.w or r:GetStringWidth()), r:GetStringHeight()
  end
  return r.w, r.h
end

local function horizontal(point)
  return point:find("LEFT") and 0 or (point:find("RIGHT") and 1 or 0.5)
end

local function vertical(point)
  return point:find("TOP") and 0 or (point:find("BOTTOM") and 1 or 0.5)
end

-- Absolute TOPLEFT (x right, y down) of a region inside its top frame.
local function absolute(r, frame)
  if r == frame or not r.point then return 0, 0 end
  local p, rel, relP, x, y = unpack(r.point)
  local rx, ry = absolute(rel, frame)
  local relW, relH = size(rel)
  local w, h = size(r)
  return rx + horizontal(relP) * relW + x - horizontal(p) * w,
    ry + vertical(relP) * relH - y - vertical(p) * h
end

local function visible(r, frame)
  local node = r
  while node and node ~= frame do
    if not node.shown then return false end
    node = node.parent
  end
  return true
end

local function within(a, b)
  local node = a.parent
  while node do
    if node == b then return true end
    node = node.parent
  end
  return false
end

-- Visible, placed regions other than textures; containers (plain frames)
-- are kept for the inside-the-window check but skipped for overlaps.
local function boxes(ui, frame)
  local list = {}
  for _, r in ipairs(ui.regions) do
    if r ~= frame and r.kind ~= "Texture" and r.point and visible(r, frame)
      and (r.kind ~= "FontString" or (r.text or "") ~= "") then
      local x, y = absolute(r, frame)
      local w, h = size(r)
      list[#list + 1] = { r = r, x = x, y = y, w = w, h = h }
    end
  end
  return list
end

local function overlaps(a, b)
  if a.r.kind == "Frame" or b.r.kind == "Frame" or within(a.r, b.r) or within(b.r, a.r) then
    return false
  end
  return a.x < b.x + b.w - 0.5 and b.x < a.x + a.w - 0.5 and a.y < b.y + b.h - 0.5 and b.y < a.y + a.h - 0.5
end

local function describe(b)
  return string.format("%s %q at %.0f,%.0f %.0fx%.0f", b.r.kind, tostring(b.r.text or b.r.template), b.x, b.y, b.w, b.h)
end

local function checkGeometry(ui, frame)
  local list = boxes(ui, frame)
  for _, b in ipairs(list) do
    T.Ok(b.x >= 8 and b.x + b.w <= frame.w - 8, "outside horizontally: " .. describe(b))
    T.Ok(b.y >= 8 and b.y + b.h <= frame.h - 8, "outside vertically: " .. describe(b))
  end
  for i = 1, #list do
    for j = i + 1, #list do
      T.NotOk(overlaps(list[i], list[j]), "overlap: " .. describe(list[i]) .. " / " .. describe(list[j]))
    end
  end
  return list
end

local function runtimeWith(ns, configure)
  local env = {
    GetTime = function() return 10 end,
    GetNormalizedRealmName = function() return "Realm" end,
    UnitName = function() return "Me" end,
    CreateFrame = function() return { RegisterEvent = function() end, UnregisterEvent = function() end, SetScript = function() end } end,
    SlashCmdList = {},
  }
  local runtime = ns.Adapters.Forever.Start(env)
  if configure then configure(runtime) end
  return runtime
end

-- Runs fn with the mock UI installed as the client globals.
local function withUI(ui, fn)
  local saved = { CreateFrame = CreateFrame, UIParent = UIParent, UISpecialFrames = UISpecialFrames }
  CreateFrame, UIParent, UISpecialFrames = ui.CreateFrame, { w = 1920, h = 1080, shown = true }, {}
  local ok, err = pcall(fn)
  CreateFrame, UIParent, UISpecialFrames = saved.CreateFrame, saved.UIParent, saved.UISpecialFrames
  T.Ok(ok, tostring(err))
end

local function buildPanel(locale, configure)
  local ui = newUI()
  local ns = T.LoadAddon({ locale = locale })
  local runtime = runtimeWith(ns, configure)
  withUI(ui, function()
    ns.UI.Panel.Build(runtime)
    ns.UI.Panel.frame:Show() -- the store refreshes a shown panel on change
    ns.UI.Panel.Refresh()
  end)
  return ui, ns, runtime, ns.UI.Panel.frame
end

local function checkLayout(locale, configure)
  local ui, _, _, frame = buildPanel(locale, configure)
  local list = checkGeometry(ui, frame)
  T.Ok(#list > 20, "panel populated")
  -- Every rule switch and label sits in one column (no staircase).
  local switchColumn, labelColumn
  for _, toggle in ipairs(frame.widgets.toggles) do
    local x = absolute(toggle.switch, frame)
    local lx = absolute(toggle.label, frame)
    switchColumn, labelColumn = switchColumn or x, labelColumn or lx
    T.Eq(x, switchColumn, "rule switches aligned")
    T.Eq(lx, labelColumn, "rule labels aligned")
  end
  return frame
end

T.Case("settings panel: aligned, inside the frame, no overlap (English)", function()
  checkLayout(nil)
end)

T.Case("settings panel: same guarantees with Italian strings", function()
  local frame = checkLayout("itIT", function(runtime)
    runtime.adapter:RememberChannel("custom:trade", "Commercio")
    runtime.store:AddTerm("oro")
  end)
  T.Eq(frame.widgets.toggles[1].label.text, "ChatGuard attivo")
end)

T.Case("settings panel grows with channels, words and authors", function()
  local small = checkLayout(nil).h
  local big = checkLayout(nil, function(runtime)
    for index = 1, 10 do runtime.adapter:RememberChannel("custom:c" .. index, "Channel number " .. index) end
    for index = 1, 15 do runtime.store:AddTerm("term number " .. index) end
    for index = 1, 12 do runtime.store:SetListed("allowlist", "Player" .. index .. "-Realm", true) end
  end)
  T.Ok(big.h > small, "frame height follows content")
end)

T.Case("settings panel: status says plainly what ChatGuard is doing", function()
  local _, ns, runtime, frame = buildPanel(nil, function(rt)
    rt.store:SelectChannel("say", "Say")
    rt.store:SelectChannel("yell", "Yell")
  end)
  local w = frame.widgets
  T.Eq(w.state.text, "Observing 2 channels: nothing is hidden")
  T.Eq(w.session.text, "This session: 0 checked, 0 would be hidden.")
  T.Eq(w.quarantine.label.text, "Quarantine (0)")
  runtime.store:SetEnabled(false)
  T.Eq(w.state.text, "Off: every message passes unchanged")
  runtime.store:SetEnabled(true)
  runtime.store:UnselectChannel("say")
  runtime.store:UnselectChannel("yell")
  T.Eq(w.state.text, "No channel selected: nothing is checked")
  T.Ok(ns.UI.Panel.frame == frame)
end)

T.Case("settings panel: rows toggle through the store", function()
  local _, _, runtime, frame = buildPanel(nil)
  local dup = frame.widgets.toggles[3]
  local before = runtime.db.duplicate.enabled
  T.Eq(dup.switch.on, before)
  dup.row:Click()
  T.Eq(runtime.db.duplicate.enabled, not before)
  T.Eq(dup.switch.on, not before)
end)

T.Case("settings panel: words are added with Enter and removed with their chip", function()
  local ui, _, runtime, frame = buildPanel(nil, function(rt)
    rt.store:AddTerm("wts gold")
  end)
  local w = frame.widgets
  T.NotOk(w.termsEmpty.shown, "no empty notice with a word")
  withUI(ui, function()
    w.termBox:SetText("boost")
    w.termBox.scripts.OnEnterPressed(w.termBox)
  end)
  T.Eq(#runtime.db.customTerms.list, 2)
  T.Eq(runtime.db.customTerms.list[2].text, "boost")
  T.Eq(w.chips[2].label.text, "boost")
  T.Eq(w.termBox.text, "")
  checkGeometry(ui, frame)
  w.chips[1].remove:Click()
  T.Eq(#runtime.db.customTerms.list, 1)
  T.Eq(runtime.db.customTerms.list[1].text, "boost")
  T.Eq(w.chips[1].label.text, "boost")
  T.NotOk(w.chips[2].shown, "removed chip hidden")
  w.chips[1].remove:Click()
  T.Eq(#runtime.db.customTerms.list, 0)
  T.Ok(w.termsEmpty.shown, "empty notice once every word is gone")
end)

T.Case("settings panel: channels note, then flat check boxes", function()
  local ui, ns, runtime, frame = buildPanel(nil)
  local w = frame.widgets
  T.Ok(w.channelsEmpty.shown, "note while only Say and Yell are known")
  T.Eq(w.channels[1].label.text, "Say")
  checkGeometry(ui, frame)
  runtime.adapter:RememberChannel("custom:trade", "Trade")
  ns.UI.Panel.Refresh()
  T.NotOk(w.channelsEmpty.shown, "note gone once a public channel is seen")
  local slot
  for _, candidate in ipairs(w.channels) do
    if candidate.item and candidate.item.key == "custom:trade" then slot = candidate end
  end
  T.Ok(slot, "Trade listed")
  T.NotOk(slot.check.on)
  slot:Click()
  T.Ok(runtime.db.channels["custom:trade"], "selected through the store")
  T.Ok(slot.check.on)
  checkGeometry(ui, frame)
end)

T.Case("quarantine window: tags, safe text, paging, empty notice", function()
  local ui = newUI()
  local ns = T.LoadAddon()
  local runtime = runtimeWith(ns, function(rt)
    rt.store:SelectChannel("say", "Say")
    rt.store:SetListed("blocklist", "Bob-Realm", true)
  end)
  withUI(ui, function()
    T.Ok(ns.UI.Quarantine.Show(runtime))
    T.Ok(ns.UI.Quarantine.frame.empty.shown, "empty notice")
    for index = 1, 11 do
      runtime.engine:Deliver({ authorKey = "Bob-Realm", authorLabel = "Bob|cff", channelKey = "say", channelLabel = "Say",
        text = string.rep("long |Hitem:1|h[message]|h " .. index .. " ", 20), now = 10, eligible = true,
        receivedAt = "12:00:00" })
    end
    ns.UI.Quarantine.Refresh()
  end)
  local frame = ns.UI.Quarantine.frame
  T.NotOk(frame.empty.shown)
  T.Eq(frame.page.text, "1-5 of 11")
  T.Eq(frame.subtitle.text, "11 messages this session \194\183 nothing is ever sent again")
  T.NotOk(frame.prev.enabled, "Previous disabled on the first page")
  T.Eq(frame.prev.alpha, 0.45)
  T.Ok(frame.next.enabled)
  local row = frame.rows[1]
  T.Eq(row.tagText.text, "WOULD HIDE")
  T.Eq(row.reason.text, "Author is on your local block list")
  for _, text in ipairs({ row.text.text, row.author.text }) do
    T.NotOk(text:gsub("||", ""):find("|", 1, true), "unescaped bar in " .. text)
  end
  checkGeometry(ui, frame)
  frame.next:Click()
  frame.next:Click()
  T.Eq(frame.page.text, "11-11 of 11")
  T.NotOk(frame.next.enabled)
  T.NotOk(frame.rows[2].shown)
  checkGeometry(ui, frame)
end)

T.Case("quarantine window: hidden entries carry their own tag", function()
  local ui = newUI()
  local ns = T.LoadAddon({ locale = "itIT" })
  local runtime = runtimeWith(ns, function(rt)
    rt.store:SelectChannel("say", "Say")
    rt.store:SetListed("blocklist", "Bob-Realm", true)
  end)
  withUI(ui, function()
    ns.UI.Quarantine.Show(runtime)
    runtime.engine:Deliver({ authorKey = "Bob-Realm", authorLabel = "Bob", channelKey = "say", channelLabel = "Say",
      text = "hello", now = 10, eligible = true, receivedAt = "12:00:00" })
    local entry = runtime.engine.quarantine:List(10)[1]
    entry.hidden = true
    ns.UI.Quarantine.Refresh()
  end)
  local frame = ns.UI.Quarantine.frame
  T.Eq(frame.rows[1].tagText.text, "NASCOSTO")
  T.Eq(frame.page.text, "1-1 di 1")
  checkGeometry(ui, frame)
end)

T.Case("window click errors print one line instead of raising", function()
  local _, ns, runtime, frame = buildPanel(nil)
  runtime.store.SetDuplicate = function() error("boom") end
  local before = #ns.printed
  frame.widgets.toggles[3].row:Click()
  T.Eq(#ns.printed, before + 1, "one line printed")
  T.Ok(ns.printed[#ns.printed]:find("boom", 1, true), "short reason shown")
  local ui = newUI()
  local runtime2 = runtimeWith(ns)
  withUI(ui, function()
    T.Ok(ns.UI.Quarantine.Show(runtime2))
    ns.UI.Quarantine.frame.rows[1].entry = { seq = 1 }
    ns.UI.Quarantine.Refresh = function() error("refresh failed") end
    ns.UI.Quarantine.frame.rows[1].allow:Click()
  end)
  T.Ok(ns.printed[#ns.printed]:find("refresh failed", 1, true))
end)

T.Case("a window that fails to build is not built twice", function()
  local ui = newUI()
  local ns = T.LoadAddon()
  local runtime = runtimeWith(ns)
  local create = ui.CreateFrame
  local named = 0
  ui.CreateFrame = function(kind, name, parent, template)
    if name == "ForeverChatGuardPanel" then named = named + 1 end
    if kind == "EditBox" then error("no edit boxes on this client") end
    return create(kind, name, parent, template)
  end
  withUI(ui, function()
    ns.UI.Panel.Toggle(runtime)
    ns.UI.Panel.Toggle(runtime)
    local listed = 0
    for _, name in ipairs(UISpecialFrames) do
      if name == "ForeverChatGuardPanel" then listed = listed + 1 end
    end
    T.Eq(listed, 1, "Escape list entry added once")
  end)
  T.Eq(named, 1, "named frame created once")
  T.Eq(ns.UI.Panel.frame, nil)
  runtime.store:SetEnabled(false) -- the half-built window never refreshes
end)
