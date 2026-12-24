-- Classic UI: the page behind the Mods button. 0.5.3b had none, so it takes that version's colours and
-- lettering and is otherwise its own: a list, what is picked in it, and a strip that explains what the
-- mouse is on. What is on it and what a click does stay QuarterMaster's (QM.Page, QM.Menu, QM.Input): a
-- button here carries QuarterMaster's own id for it. The game's guide to mods keeps its layout
-- (K.theme.dress).
local K = require 'includes/classic_ui_kit'
local Mods = require 'includes/modsMenu'
local BLACK, WHITE, RED, GREY = K.BLACK, K.WHITE, K.RED, K.GREY
local L, R, TOP, BOTTOM, GAP, PAD, F = K.L, K.R, K.TOP, K.BOTTOM, K.GAP, K.PAD, K.F
local rect, plain, out, fit, wrapped = K.rect, K.plain, K.out, K.fit, K.wrapped
local word, slab, picture = K.word, K.slab, K.picture
local H = BOTTOM - TOP
-- The list down the left; right of it a header, the body, and the strip that explains.
local LIST = 270
local X = L + LIST + GAP
local W, HEAD, ROWS = R - X, 78, 8
local BODY, STRIP = TOP + HEAD + GAP, 556
local FAINT, DARK, PALE = { 170, 170, 170 }, { 58, 58, 58 }, { 214, 214, 214 }

local P, menu, input
local ids, runs, actions = {}, {}, {}
local game_activate
--- A button: its id, and what it does when QuarterMaster has none like it. Lit by the mouse, or by the
--- arrow keys, which walk through `actions`.
local function act(x, y, w, h, id, run)
  runs[id] = run
  if not run and not ids[id] then return false end
  actions[#actions + 1] = { id = id, x = x, y = y, w = w, h = h }
  return K.hit(x, y, w, h, id) or MainMenu.classic_ui.hover() == id
end
local function pager(id, x, y, page, pages) K.pager(x, y, page, pages, { id .. '-prev' }, { id .. '-next' }) end
local function pages_of(n, per) return math.max(1, math.ceil(n / per)) end
local function nothing(s, more)
  slab(L, TOP, R - L, H)
  out(s, L, TOP + 230, R - L, F(30), WHITE, 'center')
  plain(more, L, TOP + 280, R - L, F(20), BLACK, 'center')
end
--- What the strip says this frame: a title, a text and a note for its right end.
local told
local function tell(title, body, note) told = { title, body, note } end
local function strip(title, body)
  local t = told or { title, body }
  slab(X, STRIP, W, BOTTOM - STRIP)
  rect(X, STRIP, 5, BOTTOM - STRIP, told and K.BRIGHT or DARK)
  local note = t[3]
  local w = W - 2 * PAD - (note and 170 or 0)
  out(t[1], X + PAD, STRIP + 8, w, fit(t[1], w, 20))
  local text = K.flat(t[2])
  if text ~= '' then plain(text, X + PAD, STRIP + 34, w, K.sized({ text }, w, BOTTOM - STRIP - 40, F, 18, 12, 0, 1), BLACK) end
  if note then plain(note, R - PAD - 160, STRIP + 12, 160, fit(note, 158, 17), BLACK, 'right') end
end
--- A small button in a box; `off`: it does nothing now.
local function key_box(s, x, y, w, h, id, run, off)
  local on = not off and act(x, y, w, h, id, run)
  rect(x, y, w, h, on and RED or off and { 104, 104, 104 } or DARK)
  local f = fit(s, w - 10, 18)
  out(s, x, y + (h - f:getHeight()) / 2, w, f, off and FAINT or WHITE, 'center')
  return on
end
--- The list down the left: entries { name, line under it, id, run, chosen }, and its pages.
local function side_list(title, entries, page, pages, prev, next)
  slab(L, TOP, LIST, H)
  K.title(title, L, TOP, LIST, 20)
  for i, e in ipairs(entries) do
    local y = TOP + 44 + (i - 1) * 56
    local on = act(L + 8, y, LIST - 16, 52, e[3], e[4])
    rect(L + 8, y, LIST - 16, 52, (e[5] or on) and RED or BLACK, (e[5] or on) and 1 or .12)
    out(e[1], L + 20, y + 6, LIST - 60, fit(e[1], LIST - 62, 20))
    plain(e[2], L + 20, y + 30, LIST - 60, fit(e[2], LIST - 62, 15), (e[5] or on) and PALE or BLACK)
    if e[5] then out('>', L + LIST - 38, y + 13, 20, F(20), WHITE, 'right') end
  end
  K.pager(L + LIST - PAD, BOTTOM - 40, page, pages, prev, next)
end
--- The header over the body: the name of what is picked, and a line about it.
local function header(name, about, room)
  slab(X, TOP, W, HEAD)
  local w = W - 2 * PAD - (room or 0)
  out(name, X + PAD, TOP + 9, w, fit(name, w, 30))
  plain(about, X + PAD, TOP + 48, w, fit(about, w, 18), BLACK)
end

-- ---- what there is ----------------------------------------------------------------------------
local loaded
--- QuarterMaster's version and the mods running, in load order.
local function about()
  if not loaded then
    local ok, qm = pcall(require, 'qm')
    local read = ok and type(qm) == 'table' and type(qm.about) == 'string' and loadstring(qm.about, '=qm.about')
    local ran, info = pcall(read or error)
    loaded = ran and type(info) == 'table' and info or {}
    loaded.mods = loaded.mods or {}
  end
  return loaded
end
local function version_of(id)
  for _, m in ipairs(about().mods) do if m.id == id then return m.version end end
end
local function name_of(id)
  local o = menu and menu.optionsByMod[id]
  if o and o.name then return o.name end
  for _, m in ipairs(about().mods) do if m.id == id then return m.name or id end end
  return id or ''
end
--- The pages mods add, then the screens they draw, as QuarterMaster lists them.
local function page_list()
  local list, screens = {}, {}
  if not menu then return list end
  for _, d in ipairs(menu.pages or {}) do list[#list + 1] = { d.title or d.id, d.modId } end
  for n, s in pairs(menu.customPages or {}) do if not s.qmPage and s.draw then screens[#screens + 1] = { n, s } end end
  table.sort(screens, function(a, b) return a[1] < b[1] end)
  for _, s in ipairs(screens) do list[#list + 1] = { s[2].id or s[1], s[2].modId } end
  return list
end

-- ---- settings ---------------------------------------------------------------------------------
local first = 1 -- the page of the list of mods
local function done_typing() if menu.typing then menu.stopTyping(true) end end
local function shown_value(o, v)
  if type(o.labels) == 'table' and type(o.options) == 'table' then
    for i, c in ipairs(o.options) do if c == v and o.labels[i] then return tostring(o.labels[i]) end end
  end
  return v == nil and '' or tostring(v)
end
local function same(a, b)
  if type(a) == 'boolean' then a = a and 1 or 0 end
  if type(b) == 'boolean' then b = b and 1 or 0 end
  return a == b or tostring(a) == tostring(b)
end
--- Whether an option holds a value, and whether that is another than its own.
local function has_value(o)
  local kind = o.type or o.option_type or 'checkbox'
  return kind ~= 'button' and kind ~= 'submenu'
end
local function changed(mod, o) return has_value(o) and o.default ~= nil and not same(menu.getOptionValue(mod, o), o.default) end
--- How many settings a mod has now, or one submenu of it with all below, and how many are changed.
local function tally(mod, sub)
  local n, moved = 0, 0
  for _, o in ipairs(menu.optionsByMod[mod].options or {}) do
    if o.submenu == sub and menu.isOptionShown(mod, o) then
      if has_value(o) then n, moved = n + 1, moved + (changed(mod, o) and 1 or 0)
      elseif o.id ~= sub and (o.type or o.option_type) == 'submenu' then
        local a, b = tally(mod, o.id)
        n, moved = n + a, moved + b
      end
    end
  end
  return n, moved
end
local function plural(n, one) return n .. ' ' .. one .. (n == 1 and '' or 's') end
--- A switch, its right end at x.
local function switch(x, y, on, dim)
  rect(x - 54, y, 54, 24, BLACK)
  rect(x - 53, y + 1, 52, 22, on and (dim and { 80, 40, 40 } or RED) or DARK)
  rect(on and x - 24 or x - 52, y + 2, 22, 20, dim and FAINT or on and WHITE or GREY)
  plain(on and 'ON' or 'OFF', on and x - 52 or x - 30, y + 3, 28, F(14), on and WHITE or GREY, 'center')
end
local ROW = 49
--- One option on its line: a switch, a scale for a number of a few steps, a value between arrows, a text
--- field or a button.
local function option(mod, o, n, x, y, w)
  local kind = o.type or o.option_type or 'checkbox'
  local label = tostring(o.label or o.id):upper()
  local locked, value, id = menu.isOptionLocked(mod, o), menu.getOptionValue(mod, o), 'qmm-opt-' .. n
  local list = type(o.options) == 'table' and o.options or {}
  local right, cy = x + w - 14, y + ROW / 2
  local whole = kind == 'checkbox' or kind == 'bool' or kind == 'text' or kind == 'button' or kind == 'submenu'
  local lit = whole and act(x, y, w, ROW - 3, id)
  local pointed = lit or K.inside(x, y, w, ROW - 3)
  local back, room = pointed and .3 or .12, 76
  rect(x, y, w, ROW - 3, BLACK, back)
  if changed(mod, o) then rect(x, y, 4, ROW - 3, K.BRIGHT) end

  if kind == 'checkbox' or kind == 'bool' then switch(right, cy - 14, value == true or value == 1, locked)
  elseif kind == 'cycle' or kind == 'stepper' then
    local at, numbers = 1, #list > 1
    for i, c in ipairs(list) do
      if c == value then at = i end
      numbers = numbers and type(c) == 'number'
    end
    local s = shown_value(o, value)
    room = 206
    if numbers and #list <= 12 then
      -- A scale: a click on a step sets it.
      local sw = 128 / #list
      for i = 1, #list do
        local sx = right - 128 + (i - 1) * sw
        local over = not locked and act(sx, y + 6, sw, ROW - 15, id .. '-' .. i, function() done_typing() menu.setOptionValue(mod, o, list[i]) end)
        rect(sx + 1, cy - 10, sw - 2, 16, BLACK)
        rect(sx + 2, cy - 9, sw - 4, 14, over and WHITE or i <= at and (locked and FAINT or K.BRIGHT) or DARK)
        pointed = pointed or over
      end
      out(s, right - 196, cy - 13, 60, fit(s, 58, 18), locked and FAINT or WHITE, 'right')
    else
      rect(right - 186, cy - 16, 186, 30, BLACK)
      rect(right - 185, cy - 15, 184, 28, DARK)
      out(s, right - 156, cy - 12, 126, fit(s, 124, 18), locked and FAINT or WHITE, 'center')
      for i, arrow in ipairs({ '<', '>' }) do
        local bx = i == 1 and right - 186 or right - 30
        if not locked then
          if act(bx, cy - 16, 30, 30, id .. (i == 1 and '-prev' or '-next')) then rect(bx, cy - 16, 30, 30, RED) pointed = true end
          out(arrow, bx, cy - 13, 30, F(20), WHITE, 'center')
        end
      end
    end
  elseif kind == 'text' then
    room = 206
    local typing = menu.typing and menu.typing.opt == o
    local bx = right - 186
    rect(bx, cy - 16, 186, 30, typing and WHITE or BLACK)
    rect(bx + 1, cy - 15, 184, 28, BLACK)
    local s = typing and menu.typing.text .. '_' or value ~= nil and tostring(value) or ''
    local empty = s == ''
    if empty then s = tostring(o.placeholder or '') end
    plain(menu.fitLine(F(18), s, 170, typing), bx + 8, cy - 12, 170, F(18), (locked or empty) and { 150, 150, 150 } or WHITE)
  elseif kind == 'button' then
    room = 136
    local s = tostring(o.button_text or o.buttonText or 'RUN'):upper()
    rect(right - 116, cy - 16, 116, 30, lit and not locked and RED or DARK)
    out(s, right - 116, cy - 12, 116, fit(s, 108, 18), locked and FAINT or WHITE, 'center')
  elseif kind == 'submenu' then
    room = 130
    local count = tally(mod, o.id)
    out('>', right - 20, cy - 15, 20, F(22), WHITE, 'right')
    plain(count > 0 and count or '', right - 70, cy - 12, 44, F(18), BLACK, 'right')
  end
  local free = w - 28 - room
  local f = fit(label, free, 20, 15)
  local _, lines = f:getWrap(label, free)
  if #lines > 1 then f = K.sized({ label }, free, ROW - 8, F, 16, 9, 0, 1) end
  _, lines = f:getWrap(label, free)
  out(label, x + 14, cy - 2 - #lines * f:getHeight() / 2, #lines > 1 and free or w, f, locked and FAINT or WHITE)
  if pointed then
    local note
    if has_value(o) and o.default ~= nil then
      local d = shown_value(o, o.default)
      if kind == 'checkbox' or kind == 'bool' then d = same(o.default, true) and 'on' or 'off' end
      note = d ~= '' and 'Default: ' .. d or nil
    end
    local body = o.description or ''
    if locked then body = 'Locked for now. ' .. body end
    if body == '' then body = kind == 'submenu' and 'Opens a page of its own.' or 'This mod says nothing more about it.' end
    tell(tostring(o.label or o.id), body, note)
  end
end

local resetting -- the mod whose settings are about to go back to their defaults
local function to_defaults(mod)
  done_typing()
  for _, o in ipairs(menu.optionsByMod[mod].options or {}) do
    if changed(mod, o) and not menu.isOptionLocked(mod, o) then menu.setOptionValue(mod, o, o.default) end
  end
end
local function mod_pages() return pages_of(#(menu and menu.modList or {}), ROWS) end
local function settings()
  local list = menu and menu.modList or {}
  if #list == 0 then return nothing('NO SETTINGS', 'No mod running has any.') end
  if not list[menu.activeModIndex] then menu.activeModIndex = 1 end
  local pages, entries = mod_pages(), {}
  first = math.max(1, math.min(pages, first))
  for k = 1, ROWS do
    local i = (first - 1) * ROWS + k
    local mod = list[i]
    if not mod then break end
    local n, moved = tally(mod)
    entries[k] = { name_of(mod):upper(), plural(n, 'setting') .. (moved > 0 and ', ' .. moved .. ' changed' or ''), 'classic_ui_mod' .. i, function()
      done_typing()
      menu.activeModIndex, menu.openSubmenu[mod] = i, nil
    end, i == menu.activeModIndex }
  end
  side_list('YOUR MODS', entries, first, pages, { nil, { run = function() first = first - 1 end } }, { nil, { run = function() first = first + 1 end } })

  local mod = list[menu.activeModIndex]
  local rows, page, count = menu.getPagedOptions(mod)
  local _, moved = tally(mod)
  -- The header: whose settings, and where among them.
  local path, at = {}, menu.currentSubmenu(mod)
  while at and #path < 16 do
    local sub
    for _, o in ipairs(menu.optionsByMod[mod].options or {}) do if o.id == at then sub = o end end
    if not sub then break end
    table.insert(path, 1, tostring(sub.label or sub.id))
    at = sub.submenu
  end
  local version = version_of(mod)
  header(name_of(mod):upper(), #path > 0 and table.concat(path, '  >  ') or version and 'Version ' .. version or 'Settings', 330)
  key_box('DEFAULTS', R - PAD - 110, TOP + 10, 110, 30, 'classic_ui_defaults', function() resetting = mod end, moved == 0)
  if ids['qmm-up'] then key_box('UP', R - PAD - 200, TOP + 10, 80, 30, 'qmm-up') end
  pager('qmm-opts', R - PAD, TOP + 43, page, count)

  slab(X, BODY, W, STRIP - GAP - BODY)
  local per, w = menu.OPTION_ROWS or 7, (W - 24 - GAP) / 2
  if #rows == 0 then plain('Nothing to set here now.', X + PAD, BODY + PAD, W, F(20), BLACK) end
  for n, o in ipairs(rows) do option(mod, o, n, X + 12 + math.floor((n - 1) / per) * (w + GAP), BODY + 6 + (n - 1) % per * ROW, w) end
  strip('What does it do?', 'Point at a setting to read about it here. A red edge marks one you have changed.')
end

-- ---- operations: posters, as the main menu has its modes ---------------------------------------
local function operations()
  local cards = menu and menu.menuButtons or {}
  if #cards == 0 then return nothing('NO OPERATIONS', 'No mod running adds a game mode or an operation.') end
  local per = 4
  local pages = pages_of(#cards, per)
  local w, h = (R - L - 3 * GAP) / per, STRIP - GAP - TOP
  for k = 1, per do
    local c = cards[(P.cardPage - 1) * per + k]
    if c then
      local x = L + (k - 1) * (w + GAP)
      local on = act(x, TOP, w, h, 'qmm-card-' .. k)
      slab(x, TOP, w, h, on)
      local ph = h - 24
      -- One without a picture gets the clerk's, darker.
      local im = c.iconImage or classic_ui_supply_clerk
      picture(im, x + K.INSET, TOP + K.INSET, w - 24, ph, not c.iconImage and { 0, 2, 1 } or nil)
      -- The title on a dark band across the foot of the picture.
      local by = TOP + K.INSET + ph - 84
      rect(x + 13, by, w - 26, 83, BLACK, .78)
      local title = tostring(c.title or c.id):upper()
      out(title, x + 13, by + 12, w - 26, fit(title, w - 50, 28), WHITE, 'center')
      if c.subtitle then plain(c.subtitle, x + 18, by + 50, w - 36, fit(c.subtitle, w - 40, 18), PALE, 'center') end
      if on then tell(title, c.description or 'Click to start.', 'From ' .. name_of(c.modId)) end
    end
  end
  local was = X
  X, W = L, R - L
  strip('Game modes and operations of your mods', 'Point at one to read about it here, and click to start it.')
  X, W = was, R - was
  pager('qmm-cards', R - PAD, BOTTOM - 40, P.cardPage, pages)
end

-- ---- controls: the groups down the left, the picked one's keys ----------------------------------
local function controls()
  if not input then return nothing('NO KEYS', 'No mod running has a key to set.') end
  local groups, per, entries = input.getVisibleTabs(), 6, {}
  local count = {}
  for _, a in ipairs(input.actions) do count[a.tab] = (count[a.tab] or 0) + 1 end
  for k = 1, per do
    local key = groups[(P.kbTabPage - 1) * per + k]
    if not key then break end
    entries[k] = { tostring(input.tabNames[key] or key):upper(), plural(count[key] or 0, 'action'), 'qmm-kbtab-' .. k, nil, key == input.activeTab }
  end
  side_list('GROUPS', entries, P.kbTabPage, pages_of(#groups, per), { 'qmm-kbtabs-prev' }, { 'qmm-kbtabs-next' })

  local list, rows = {}, 9
  for _, a in ipairs(input.actions) do if a.tab == input.activeTab then list[#list + 1] = a end end
  local kx, kw = { X + 450, X + 620 }, 160
  header(tostring(input.tabNames[input.activeTab] or input.activeTab or ''):upper(), 'Click a key, then press the new one, alone or with Ctrl, Shift or Alt.', 330)
  key_box('RESET THIS GROUP', R - PAD - 170, TOP + 10, 170, 30, 'qmm-kb-reset')
  pager('qmm-kbrows', R - PAD, TOP + 43, input.pageIndex, pages_of(#list, rows))
  slab(X, BODY, W, BOTTOM - BODY)
  plain('Action', X + PAD, BODY + 5, 200, F(16), BLACK)
  plain('First key', kx[1], BODY + 5, kw, F(16), BLACK, 'center')
  plain('Second key', kx[2], BODY + 5, kw, F(16), BLACK, 'center')
  for r = 1, rows do
    local a = list[(input.pageIndex - 1) * rows + r]
    if not a then break end
    local y = BODY + 28 + (r - 1) * 47
    rect(X + 12, y, W - 24, 44, BLACK, K.inside(X + 12, y, W - 24, 44) and .3 or .12)
    out(a.name or a.id, X + PAD + 4, y + 10, 286, fit(a.name or a.id, 282, 20))
    local kind = tostring(a.category or '') .. (a.overrideConflict and ', shared' or '')
    plain(kind, X + 314, y + 13, 130, fit(kind, 126, 15), BLACK)
    for slot = 1, 2 do
      local taking = input.capturingAction == a.id and input.capturingSlot == slot
      local s = input.formatKey(slot == 1 and a.primaryKey or a.secondaryKey)
      if taking then
        s = input.waitingForRelease and #input.capturedCombo > 0 and 'LET GO: ' .. input.formatKey(input.buildComboString(input.capturedCombo)) or 'PRESS KEYS'
      end
      local on = act(kx[slot], y + 6, kw, 32, 'qmm-bind' .. slot .. '-' .. r)
      -- A key cap.
      rect(kx[slot], y + 6, kw, 32, BLACK)
      rect(kx[slot] + 1, y + 7, kw - 2, 27, (on or taking) and RED or { 92, 92, 92 })
      out(s, kx[slot], y + 10, kw, fit(s, kw - 12, 18), WHITE, 'center')
    end
    key_box('RESET', R - 12 - 88, y + 6, 80, 32, 'qmm-kbreset-' .. r)
  end
end
--- A key that is taken: whose it is, and three ways out.
local function conflict()
  local c = input.pendingConflict
  local mine, other = input.actionMap[c.actionId], input.actionMap[c.conflictingId]
  K.cover()
  local w, h = 640, 210
  local x, y = (1280 - w) / 2, (720 - h) / 2
  K.theme.tip(x, y, w, h)
  plain('KEY ALREADY IN USE', x, y + 24, w, F(30), WHITE, 'center')
  wrapped(string.format('%s is already set for %s. Use it for %s instead, keep it for both, or leave it?', input.formatKey(c.newKey), other and other.name or 'another action',
    mine and mine.name or 'this action'), x + 40, y + 72, w - 80, F(20), { 200, 200, 200 }, 'center')
  word('LEAVE IT', x + 40, 'left', y + h - 52, 25, 'qmm-conf-cancel')
  word('KEEP BOTH', x + w / 2, 'center', y + h - 52, 25, 'qmm-conf-both')
  word('USE IT HERE', x + w - 40, 'right', y + h - 52, 25, 'qmm-conf-replace')
end

-- ---- pages of mods, and what is running -------------------------------------------------------
local LINES = 7 -- as QuarterMaster pages them
local function list_of_pages()
  local list = page_list()
  if #list == 0 then return nothing('NO PAGES', 'No mod running adds one.') end
  slab(L, TOP, R - L, H)
  K.title('PAGES OF YOUR MODS', L, TOP, R - L)
  for k = 1, LINES do
    local e = list[(P.listPage - 1) * LINES + k]
    if not e then break end
    local y = TOP + 52 + (k - 1) * 62
    local on = act(L + 12, y, R - L - 24, 58, 'qmm-pg-' .. k)
    rect(L + 12, y, R - L - 24, 58, on and RED or BLACK, on and 1 or .12)
    out(tostring(e[1]):upper(), L + 30, y + 6, 800, fit(tostring(e[1]):upper(), 796, 22))
    plain(name_of(e[2]), L + 30, y + 34, 800, F(16), on and PALE or BLACK)
    out('OPEN  >', L, y + 17, R - L - 34, F(20), WHITE, 'right')
  end
  pager('qmm-pgs', R - PAD, BOTTOM - 40, P.listPage, pages_of(#list, LINES))
end
local function view(page)
  slab(L, TOP, R - L, H)
  local s = tostring(page.content or '')
  wrapped(s, L + PAD, TOP + PAD, R - L - 2 * PAD, K.sized({ s }, R - L - 2 * PAD, H - 2 * PAD, F, 20, 12, 0, 1.06), BLACK)
  if page.action_label then word(tostring(page.action_label):upper(), R, 'right', K.low(28), 28, 'qmm-page-action', nil, not ids['qmm-page-action'] and 'off' or nil) end
end
local function running()
  local list, w = about().mods, 760
  slab(L, TOP, w, H)
  K.title(#list == 0 and 'NO MODS RUNNING' or #list .. (#list == 1 and ' MOD' or ' MODS') .. ' RUNNING, IN LOAD ORDER', L, TOP, w)
  if #list == 0 then plain('The game as it ships.', L, TOP + 54, w, F(20), BLACK, 'center') end
  local cols = #list > 14 and 2 or 1
  local per, cw = math.ceil(#list / cols), (w - 24 - (cols - 1) * 8) / cols
  local step = math.min(38, (H - 62) / math.max(1, per))
  for i, m in ipairs(list) do
    local x, y = L + 12 + math.floor((i - 1) / per) * (cw + 8), TOP + 50 + (i - 1) % per * step
    local size = step >= 28 and 20 or math.max(11, math.floor(step * .68))
    local ty = y + (step - 3 - F(size):getHeight()) / 2
    rect(x, y, cw, step - 3, BLACK, .12)
    plain(i, x + 4, ty, 30, F(size), BLACK, 'right')
    out(m.name or m.id, x + 46, ty, cw - 130, fit(m.name or m.id, cw - 134, size))
    plain(m.version or '', x + cw - 90, ty, 80, fit(m.version or '', 78, size), BLACK, 'right')
  end
  local x = L + w + GAP
  local rw = R - x
  slab(x, TOP, rw, 190)
  out('QUARTERMASTER', x, TOP + 18, rw, F(30), WHITE, 'center')
  plain('Version ' .. (about().version or '?'), x, TOP + 58, rw, F(20), BLACK, 'center')
  wrapped('Mods are installed, updated and turned on there, outside the game.', x + PAD, TOP + 100, rw - 2 * PAD, F(20), BLACK, 'center')
  local y = TOP + 190 + GAP
  slab(x, y, rw, 180)
  K.title('NEW TO MODDING?', x, y, rw)
  wrapped("The game's guide explains everything you need to know about QuarterMaster.", x + PAD, y + 48, rw - 2 * PAD, F(20), BLACK, 'center')
  local on = act(x + PAD, y + 114, rw - 2 * PAD, 46, 'qmm-guide')
  rect(x + PAD, y + 114, rw - 2 * PAD, 46, on and RED or DARK)
  out('OPEN THE GUIDE', x + PAD, y + 124, rw - 2 * PAD, F(20), WHITE, 'center')
  y = y + 180 + GAP
  slab(x, y, rw, BOTTOM - y)
  K.title('ACHIEVEMENTS', x, y, rw)
  wrapped("Modded runs don't count toward Steam achievements or leaderboards.", x + PAD, y + 50, rw - 2 * PAD, F(20), BLACK, 'center')
end

-- ---- the page -----------------------------------------------------------------------------------
local tabs = { { 'settings', 'SETTINGS', settings }, { 'operations', 'OPERATIONS', operations }, { 'controls', 'CONTROLS', controls },
  { 'pages', 'MOD PAGES', list_of_pages }, { 'about', 'ABOUT', running } }
local there = {} -- the tabs with something in them
local function page()
  if P.view then
    K.frame(tostring(P.view.title or P.view.id):upper(), 'qmm-page-close')
    return view(P.view)
  end
  told = nil
  K.frame('MODS', 'menu_closeMods')
  local names, more, open, draw = {}, {}, nil, running
  for _, t in ipairs(tabs) do
    -- While a question is open QuarterMaster names none.
    if not (input and input.pendingConflict) then there[t[1]] = ids['qmm-tab-' .. t[1]] end
    if there[t[1]] then
      names[#names + 1], more[#more + 1] = t[2], { id = 'qmm-tab-' .. t[1] }
      if P.tab == t[1] then open, draw = #names, t[3] end
    end
  end
  K.tabs('MODS', names, open, more)
  draw()
end
QM.UI.replace('classic_ui', 'mods', function()
  P, menu, input = QM.Page, QM.Menu, QM.Input
  runs, ids = {}, {}
  if P.guide then return false end
  if not game_activate then
    game_activate = Mods.activate
    Mods.activate = function(id)
      if runs[id] then return runs[id]() end
      return game_activate(id)
    end
  end
  -- QuarterMaster lays its page out for this list; that also keeps its page numbers in range.
  for _, id in ipairs(P.ids()) do ids[id] = true end
  actions = {}
  if input and input.pendingConflict then
    K.behind(page)
    conflict()
  elseif resetting then
    local mod = resetting
    K.behind(page)
    actions = {}
    K.ask('BACK TO THE DEFAULTS?', 'Every setting of ' .. name_of(mod) .. ' goes back to what it was at first.', { 'KEEP THEM', nil, { run = function() resetting = nil end } },
      { 'RESET', nil, { run = function() resetting = nil to_defaults(mod) end } })
  else page() end
  for _, id in ipairs({ 'menu_closeMods', 'qmm-page-close' }) do if ids[id] then actions[#actions + 1] = { id = id, x = L, y = 668, w = 80, h = 40 } end end
  Mods.actions = actions
end, {
  -- The wheel over the list turns the list; elsewhere it is QuarterMaster's.
  wheel = function(_, dy)
    if P and P.tab == 'settings' and not P.view and mod_pages() > 1 and dy ~= 0 and K.inside(L, TOP, LIST, H) then
      first = math.max(1, math.min(mod_pages(), first + (dy < 0 and 1 or -1)))
      return true
    end
  end,
  key = function(key)
    if resetting and (key == 'escape' or key == 'backspace') then resetting = nil return true end
  end,
})
