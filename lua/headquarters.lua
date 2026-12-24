-- Classic UI: the main menu, Career, Squad, Options, and the page behind the Mods button.
local g = love.graphics
local K = require 'includes/classic_ui_kit'
local UI, Chrome = require 'includes/trenchUI', require 'includes/menuChrome'
local BLACK, WHITE, RED, BRIGHT, WORD, GREY = K.BLACK, K.WHITE, K.RED, K.BRIGHT, K.WORD, K.GREY
local L, R, TOP, BOTTOM, GAP, F = K.L, K.R, K.TOP, K.BOTTOM, K.GAP, K.F
local set, rect, plain, out, fit, wrapped = K.set, K.rect, K.plain, K.out, K.fit, K.wrapped
local centred, icon, picture, bar, row, face = K.centred, K.icon, K.picture, K.bar, K.row, K.face
local inside, hit, word, slab, box, say, img = K.inside, K.hit, K.word, K.slab, K.box, K.say, K.img
local H = BOTTOM - TOP
local inert = { inert = true }
local Mods = require 'includes/modsMenu'

-- ---- main menu -------------------------------------------------------------------------------
-- The game keeps its own list of the menu's buttons, for the mouse and the arrow keys. They get
-- their new places here, and the page is drawn from them.
local menu = MainMenu.classic_ui
local entries = {}
do
  local top, tall, side, mid = TOP, H, 184, 188
  local small = (tall - GAP) / 2
  local function place(t, x, y, w, h, label, look)
    t.x, t.y, t.w, t.h = x, y, w, h
    entries[#entries + 1] = { t = t, label = label, look = look }
  end
  local tools, modes = menu.tools, menu.modes
  -- 0.5.3b's order: you on the left, the game in the middle, the rest on the right.
  -- The Career picture is a dark painting: its levels bring it to the other photos' brightness.
  place(tools[1], L, top, side, small, 40, { 'ui/profileIcon1.png', levels = { 0, .42, .5 } })
  place(tools[2], L, top + small + GAP, side, small, 40, { 'ui/squadIcon1.png', .8 })
  local looks = { { 'ui/campaingIcon1.png' }, { 'ui/classicIcon1.png' }, { 'ui/menuCampaign.jpg', .52 }, { 'ui/menuTrench.jpg', .93, .5, 1.06 } }
  for i, m in ipairs(modes) do place(m, L + side + GAP + (i - 1) * (mid + GAP), top, mid, tall, 48, looks[i]) end
  place(tools[3], R - side, top, side, small, 40, { 'classic_ui_supply_clerk', levels = { 0, 1, 1 } })
  place(tools[4], R - side, top + small + GAP, side, small, 40, { 'ui/optionsIcon1.png', .5, .3 })
  -- The words at the foot: their boxes are the words' own, a little wider.
  local function foot(t, x, size)
    local f = F(size)
    t.x, t.y, t.w, t.h, t.size, t.at = x - 12, K.low(size) - 5, f:getWidth(t.title) + 24, f:getHeight() + 10, size, x
  end
  foot(menu.quit, L, 25)
  foot(menu.store, L, 25)
  foot(menu.footer[2], 956, 20)
  foot(menu.footer[1], 1062, 20)
  local a = menu.acknowledge
  a.w, a.h = F(28):getWidth('UNDERSTOOD') + 28, F(28):getHeight() + 10
  a.x, a.y = 640 - a.w / 2, K.low(28) - 5
end

--- The war so far, in the game's own words: the sector, the day, and how the schedule stands.
function K.war(p)
  local _, _, status = MainMenu.progress(p)
  return sectorTell2(), 'D-DAY + ' .. p.dayz, status
end

local function promotion()
  local a = promoAlpha / 255
  if a <= 0 then return end
  local badge, title, name
  if ribDisplayNbr ~= 0 then badge, title, name = _G['rib' .. ribDisplayNbr], 'RIBBON EARNED', _G['ribName_' .. ribDisplayNbr]
  elseif mnb2RankDisplayNbr ~= 0 then badge, title, name = _G['command_' .. mnb2RankDisplayNbr], 'PROMOTED', mnb2RankTell(mnb2RankDisplayNbr)
  else badge, title, name = _G['playerRank' .. player.lastRankTold], 'PROMOTED', rankTell(player.lastRankTold) end
  a = math.min(1, a * 2)
  rect(460, 230, 360, 240, K.SLAB, a)
  rect(462, 232, 356, 236, BLACK, a)
  g.setColor(1, 1, 1, a)
  if badge then centred(badge, 640, 300) end
  g.setFont(F(35))
  g.printf(title, 460, 350, 360, 'center')
  g.setColor(.69, .69, .69, a)
  g.setFont(fit(name or '', 330, 25))
  g.printf(name or '', 460, 400, 360, 'center')
end

--- The buttons other mods add to the main menu, by making and drawing them after the game's. This page
--- stands in for the game's, so theirs are asked for alone, and become words here.
local game_draw, game_buttons, alone, told = MainMenu.draw, MainMenu.buttons, false, false
function MainMenu.draw(...) if not alone then return game_draw(...) end end
function MainMenu.buttons(...) if not alone then return game_buttons(...) end end
local function only_theirs(f)
  alone = true
  local ok, err = pcall(f)
  alone = false
  if not ok and not told then told = true print('[Classic UI] what a mod adds to the main menu failed: ' .. tostring(err)) end
end
--- A click on the word: the button a mod made at that place, now or when it was the game's turn.
local function press(x, y)
  local made, new, was = {}, Button.new, buttons
  buttons = {}
  Button.new = function(...) made[#made + 1] = new(...) return made[#made] end
  only_theirs(function() MainMenu.buttons(0) end)
  Button.new, buttons = new, was
  for i = #was, 1, -1 do made[#made + 1] = was[i] end
  for _, b in ipairs(made) do
    if x > b.X and x < b.X + b.width and y > b.Y and y < b.Y + b.height then return MainMenu.activate(b.label) end
  end
end
function K.added()
  local list, draw_button = {}, UI.button
  UI.button = function(x, y, w, h, label)
    list[#list + 1] = { label = tostring(label), run = function() press(x + w / 2, y + h / 2) end }
  end
  g.push('all')
  local depth = g.getStackDepth()
  only_theirs(function() MainMenu.draw() end)
  while g.getStackDepth() > depth do g.pop() end
  g.pop()
  UI.button = draw_button
  return list
end

local function main()
  K.frame()
  local x = L
  for _, s in ipairs({ K.war(player) }) do
    plain(s, x, K.head(25), 600, F(25), GREY)
    x = x + F(25):getWidth(s) + 24
  end
  -- 1.0's photos and Classic's way with the mouse: the frame turns red. Or 0.5.3b's: red photos, and
  -- the one under the mouse shows as it is.
  local focus, red = menu.hover(), K.on('red_photos')
  for _, e in ipairs(entries) do
    local t, on = e.t, focus == e.t.id
    slab(t.x, t.y, t.w, t.h, on and not red)
    local px, py, pw, ph = t.x + 12, t.y + 12, t.w - 24, t.h - 24 - e.label
    local file = e.look[1]
    -- The mod's own picture is a global, there once the game has loaded.
    local im = _G[file] or file:find('/', 1, true) and img(file) or img('sprites/supplyCrate.png')
    local photo = e.look.levels or (file:find('jpg') or file:find('squad')) and 'grey' or nil
    if red and not on then photo = true end
    picture(im, px, py, pw, ph, photo, e.look[2], e.look[3], e.look[4])
    local f = F(e.label > 44 and 28 or 25)
    out(t.title, t.x, t.y + t.h - 12 - e.label + (e.label + 12 - f:getHeight()) / 2, t.w, f, WHITE, 'center')
  end
  for _, t in ipairs(menu.footer) do
    local on = focus == t.id
    if on then rect(t.x, t.y, t.w, t.h, RED) end
    plain(t.title, t.at, K.low(t.size), t.w, F(t.size), on and WHITE or WORD)
  end
  local x = 150
  for _, b in ipairs(K.added()) do
    local _, _, w = word(b.label, x, 'left', K.low(20), 20, nil, { run = b.run })
    x = x + w + 10
  end
  plain('MNB ' .. require('includes/menuDispatch').version, 1130, K.low(16), R - 1130, F(16), { 128, 128, 128 }, 'right')
  local problem = menu.warning()
  if problem then plain(problem, 220, K.low(20), 700, fit(problem, 700, 20), { 225, 90, 80 }, 'center') end
  promotion()
end

local function first_visit()
  K.frame()
  slab(328, TOP, 624, 287)
  picture(header, 340, TOP + 12, 600, 263)
  plain(warningTxt:upper(), 0, 396, 1280, F(35), WHITE, 'center')
  wrapped(brutalityTips, 190, 454, 900, F(22), { 214, 214, 214 }, 'center', 1.1)
  local a = menu.acknowledge
  if inside(a.x, a.y, a.w, a.h) then rect(a.x, a.y, a.w, a.h, RED) end
  plain('UNDERSTOOD', a.x, K.low(28), a.w, F(28), inside(a.x, a.y, a.w, a.h) and WHITE or WORD, 'center')
end

-- ---- the game's guide to mods, and pages other mods draw ------------------------------------------
-- The guide draws with the game's kit (lua/mods.lua has the rest of the Mods page). While it does, that
-- kit is this one: grey panels, Impact, black for what is read and outlined white for what names it.
-- It stands 11 pixels lower and 2 wider on each side than this menu's pages, so it is moved there.
local UP = 11
--- Draws `f` where it would be without that move.
local function unmoved(f, ...)
  g.push()
  g.translate(0, UP)
  f(...)
  g.pop()
end
local panels, small, bare = {}, nil, false
local function dress_rect(x, y, w, h, c, a)
  rect(x, y, w, h, c or BLACK, a and a / 255 or c and c[4] and c[4] / 255 or 1)
end
local plain_kit = {
  fade = function() end,
  rivet = function() end,
  rect = dress_rect,
  panel = function(x, y, w, h)
    -- Its own edges, not those of the small box in a picture.
    if x == 38 then x, w = L, w - (L - x) end
    if x + w == 1242 then w = R - x end
    panels[#panels + 1] = { x, y, w, h }
    rect(x, y, w, h, K.SLAB)
  end,
  -- Its two buttons: the one in the header a word, as the tabs are.
  button = function(x, y, w, h, title)
    local place -- not on the first frame: the page before it still has its own buttons listed
    for _, a in ipairs(Mods.actions) do if a.x == x and a.y == y then place = a end end
    unmoved(function()
      if y < 77 then
        local s = title:gsub('[<>]', ''):match('^%s*(.-)%s*$')
        local tw = F(20):getWidth(s)
        local bx, by, bw, bh = R - tw - 10, K.head(20) - 5, tw + 20, F(20):getHeight() + 10
        if place then QM.UI.place(place, bx, by, bw, bh) end
        local on = inside(bx, by, bw, bh)
        if on then rect(bx, by, bw, bh, RED) end
        return plain(s, R - tw, K.head(20), tw + 4, F(20), on and WHITE or WORD)
      end
      if place then QM.UI.place(place, R - w, TOP, w, h) end
      rect(R - w, TOP, w, h, inside(R - w, TOP, w, h) and RED or { 78, 78, 78 })
      bare = true
      out(title, R - w, TOP + 12, w, fit(title, w - 60, 25), WHITE, 'center')
      bare = false
    end)
  end,
}
local colors = { brass = WHITE, cream = WHITE, muted = { 150, 150, 150 }, edge = { 84, 84, 84 }, ink = { 150, 150, 150 }, rust = WHITE, olive = { 60, 60, 60 }, red = RED }
--- Every text of the page passes here: small print becomes Impact, black on a panel.
local function dress_printf(printf)
  return function(s, x, y, w, ...)
    if bare or type(x) ~= 'number' then return printf(s, x, y, w, ...) end
    if y > 656 then
      bare = true
      unmoved(K.foot, s, 300, R - 300)
      bare = false
      return
    end
    if x == 38 or x == 39 then x = L end
    local f, r, gr, b, a = g.getFont(), g.getColor()
    local on
    for _, p in ipairs(panels) do if x >= p[1] - 2 and x < p[1] + p[3] and y >= p[2] and y < p[2] + p[4] then on = true end end
    if small[f] then g.setFont(F(small[f] + 1)) end
    if type(s) == 'table' then
      -- The guide's sentences, with the words to look for in another color.
      local t = {}
      for i, v in ipairs(s) do t[i] = type(v) ~= 'table' and v or v[3] and v[3] < .6 and { 1, 1, 1 } or { 0, 0, 0 } end
      s = t
    elseif on and (small[f] or r < .7) then g.setColor(0, 0, 0, a)
    elseif on then
      g.setColor(0, 0, 0, a)
      for i = -1, 1, 2 do printf(s, x + i, y, w, ...) printf(s, x, y + i, w, ...) end
      g.setColor(r, gr, b, a)
    end
    printf(s, x, y, w, ...)
    g.setFont(f)
    g.setColor(r, gr, b, a)
  end
end
local function dressed(f, ...)
  if not small then
    small = {}
    for n = 10, 24 do small[UI.font(n, true)] = n end
  end
  local was, tints, printf = {}, {}, g.printf
  panels, bare = {}, false
  for k, v in pairs(plain_kit) do was[k], UI[k] = UI[k], v end
  for k, c in pairs(colors) do tints[k] = { unpack(UI[k]) } for i = 1, 3 do UI[k][i] = c[i] end end
  g.printf = dress_printf(printf)
  local ok, err = pcall(f, ...)
  g.printf = printf
  for k in pairs(plain_kit) do UI[k] = was[k] end
  for k, c in pairs(tints) do for i = 1, 3 do UI[k][i] = c[i] end end
  if not ok then error(err, 0) end
end
local function backdrop() rect(0, 0, 1280, 720, BLACK) end
--- The guide has a button where the wordmark would be.
local function guide_header(title)
  unmoved(function()
    rect(0, 0, 1280, 720, BLACK)
    plain(title, L, K.head(35), 400, F(35))
    rect(25, 76, 1230, 1, RED)
    rect(25, 656, 1230, 1, RED)
  end)
end
local function back_word(label)
  unmoved(function()
    local on, s = inside(38, 673, 208, 39), 'BACK'
    if on then rect(L - 14, 668, F(25):getWidth(s) + 28, F(25):getHeight() + 10, RED) end
    bare = true
    plain(s, L, 673, 400, F(25), on and WHITE or WORD)
    bare = false
  end)
  return false
end

--- The game's own drawing in this look: the guide in full, a screen of another mod only behind what it
--- draws.
K.theme.pages = { 'mods', 'screens' }
function K.theme.dress(draw, page)
  local was, guide = { MainMenu.panelBackdrop, Chrome.header, Chrome.back, UI.hint }, page == 'mods'
  MainMenu.panelBackdrop, Chrome.header, Chrome.back = backdrop, guide and guide_header or K.frame, back_word
  UI.hint = function(s) unmoved(K.foot, s, 300, R - 300) end
  if guide then g.translate(0, -UP) end
  local ok, err = pcall(guide and dressed or draw, draw)
  MainMenu.panelBackdrop, Chrome.header, Chrome.back, UI.hint = was[1], was[2], was[3], was[4]
  if not ok then error(err, 0) end
end
QM.UI.theme('classic_ui', K.theme)
K.page('main', function() K.first_options() return main() end)
K.page('first_visit', first_visit)

-- ---- career ----------------------------------------------------------------------------------
K.grades = { { 'Maneuver', 'maneuveringCareer', 'maneuverDetailsTxt', 'assess_maneuver' }, { 'Aggression', 'aggressionCareer', 'aggressionDetailsTxt', 'assess_aggression' },
  { 'Fire', 'fireCareer', 'fireDetailsTxt', 'assess_fire' }, { 'Tactics', 'tacticCareer', 'tacticsDetailsTxt', 'assess_tactics' } }

--- How far a rank is: the part of the bar, and the words for it.
function K.rank_progress(level, xp)
  if level >= 13 then return 1, math.floor(xp) .. ' XP. This is the highest rank.' end
  local from, to = nextLevel(level - 1), nextLevel(level)
  local at = math.max(0, math.floor(xp - from))
  return at / (to - from), at .. ' of ' .. to - from .. ' XP to the next rank.'
end
local function rank(cx, y, badge, name, level, xp, label)
  icon(badge, cx, y + 32, 150, 64)
  out(name, cx - 93, y + 66, 186, fit(name, 180, 18), WHITE, 'center')
  local part, words = K.rank_progress(level, xp)
  bar(cx - 75, y + 93, 150, 8, part)
  if hit(cx - 90, y, 180, 104, 'menu_xpBar', { inert = true }) then say(label .. ' rank ' .. level, words) end
end

--- A command ability as the battle shows it, round. `i` is its place.
local function skill(s, x, y)
  local cooling = s.timer > 0
  icon(_G['playerSkillIcon' .. s.id], x, y, 56, 52, cooling and .42)
  set(WHITE)
  local star = _G['rarity' .. s.rarity]
  if star then centred(star, x, y + 21, .7) end
  if cooling then out(UI.clock(math.ceil(s.timer)), x - 30, y - 13, 60, F(20), WHITE, 'center') end
end
--- What an ability does, without its name in front.
function K.ability_text(id)
  local s, name = K.flat(_G['playerSkillText_' .. id]), _G['skillText_' .. id] or ''
  if s:sub(1, #name + 1):lower() == (name .. ':'):lower() then s = s:sub(#name + 2):gsub('^ ', '') end
  return s
end
local function skill_tip(s)
  local rows = {}
  if s.timer > 0 then rows[1] = { 'Ready in', UI.clock(math.ceil(s.timer)) }
  elseif s.id == 10 or s.id == 12 then rows[1] = { 'Uses left', s.rarity - s.use .. ' of ' .. s.rarity } end
  say(_G['skillText_' .. s.id] .. ', tier ' .. s.rarity, K.ability_text(s.id), rows)
end
--- One of the twelve places: an ability, the free place a promotion fills, or an empty circle.
function K.ability(i, x, y, free, id, owned)
  local s = player.skill[i]
  if s.id > 0 then
    if hit(x - 28, y - 26, 56, 58, owned and owned .. i, inert) then skill_tip(s) end
    skill(s, x, y)
  elseif i == free then
    local on = hit(x - 26, y - 26, 52, 52, id .. (id == 'menu_skill' and i or ''), {})
    set(on and BRIGHT or RED)
    g.circle('fill', x, y, 25)
    set(WHITE)
    g.setLineWidth(2)
    g.circle('line', x, y, 25)
    g.setLineWidth(1)
    out('+', x - 26, y - 23, 52, F(36), WHITE, 'center')
    if on then say('New command ability', 'Choose one of three. You earn one with each Campaign promotion.') end
  else
    g.setColor(0, 0, 0, .16)
    g.circle('fill', x, y, 24)
  end
end

local function career()
  K.frame('CAREER', true)
  -- Who you are.
  slab(L, TOP, 190, 408)
  local cx = L + 95
  face(player, L + 20, TOP + 20, 2)
  rank(cx, TOP + 164, _G['playerRank' .. player.rank], rankTell(player.rank), player.rank, player.experience, 'Campaign')
  rank(cx, TOP + 290, _G['command_' .. player.mnb2Rank], mnb2RankTell(player.mnb2Rank), player.mnb2Rank, player.mnb2Experience, 'Classic')
  -- The wings are the Airborne challenge's button.
  local wings, tries = player.wings, player.paraChallengeCredit
  local ready, y = wings > 0 or tries > 0, TOP + 408 + GAP
  local on = hit(L, y, 190, BOTTOM - y, 'paraChallenge', { inert = not ready })
  slab(L, y, 190, BOTTOM - y, on and ready)
  icon(_G['wings' .. wings], cx, y + 42, 140, 66)
  local jumps = wings > 0 and (player.paraFight == 1 and '1 jump' or player.paraFight .. ' jumps') or tries == 1 and '1 attempt left' or tries .. ' attempts left'
  out(ready and jumps or 'No attempts left', L, y + 88, 190, F(18), WHITE, 'center')
  if on then
    local text = ready and _G['paraChallengeTxt' .. wings] or paraChallengeTxtNoCred
    if ready and wings == 0 then text = text .. tries elseif wings == 2 then text = text .. player.paraFight end
    say('Airborne challenge', text)
  end

  -- What you have earned: every ribbon at its own size, and room for all of them.
  local x, w = L + 190 + GAP, 648
  slab(x, TOP, w, H)
  K.title('RIBBONS', x, TOP, w)
  local n = #player.ribs
  -- The game has 101. With a mod's on top the grid gets finer.
  local cols, rows = 8, 13
  while cols * rows < n do cols, rows = cols + 1, rows + 1 end
  local sw, sh = 632 / cols, 491 / rows
  for i = 1, cols * rows do
    local rx, ry = x + 8 + (i - 1) % cols * sw + 2, math.floor(TOP + 50 + math.floor((i - 1) / cols) * sh)
    local rw, rh = math.floor(sw - 4), math.min(28, math.floor(sh - 8))
    local id = player.ribs[i]
    if id then
      local ribbon = _G['rib' .. id]
      local lit = hit(rx, ry, rw, rh, 'menu_rib', inert)
      if lit then rect(rx - 2, ry - 2, rw + 4, rh + 4, WHITE) say(_G['ribName_' .. id], _G['ribDesc_' .. id]) end
      rect(rx - 1, ry - 1, rw + 2, rh + 2, BLACK)
      icon(ribbon, rx + rw / 2, ry + rh / 2, rw, rh)
    else
      rect(rx, ry, rw, rh, BLACK, .12)
    end
  end

  -- What you can do, and how you fight.
  x = x + w + GAP
  w = R - x
  slab(x, TOP, w, 316)
  K.title('COMMAND ABILITIES', x, TOP, w)
  local free = skillSpot > 0 and skillSpot or nil
  for i = 1, 12 do K.ability(i, x + w / 2 + ((i - 1) % 4 - 1.5) * 74, TOP + 90 + math.floor((i - 1) / 4) * 86, free, 'menu_skill', 'menu_skill') end
  if CampaignMemorial.available(player) then
    local half = (w - GAP) / 2
    box('MEMORIAL', x, TOP + 332, half, 64, 20, 'memorial')
    -- The game opens the stats on the press, from this place.
    local b = K.records.careerStats
    QM.UI.place(b, x + half + GAP, TOP + 332, half, 64)
    box('CLASSIC STATS', b.x, b.y, b.w, b.h, 20, 'careerStats', inert)
  end
  local gw = (w - 3 * GAP) / 4
  for i, a in ipairs(K.grades) do
    local bx, by = x + (i - 1) * (gw + GAP), TOP + 412
    slab(bx, by, gw, BOTTOM - by)
    out(K.known(a[1]), bx - 4, by + 10, gw + 8, fit(K.known(a[1]), gw, 15), WHITE, 'center')
    out(doAverage(player[a[2]]), bx - 5, by + 42, gw + 10, F(60), RED, 'center')
    if hit(bx, by, gw, BOTTOM - by, a[4], inert) then say(a[1], _G[a[3]]) end
  end
end
K.page('career', career)

-- ---- squad -------------------------------------------------------------------------------------
local Squad = require 'includes/squadMenu'
local weapons = require 'includes/weaponNames'
local roles = Squad.classic_ui.roles
--- A rack of round or hanging pictures, closer together the more there are, and in two rows when
-- each would have less than `least`.
local function rack(list, x, y, w, step, tall, least, draw)
  local lines = w / math.max(1, #list) < least and 2 or 1
  local per = math.ceil(#list / lines)
  local gap = math.min(step, w / math.max(1, per))
  for i, item in ipairs(list) do
    local n = math.floor((i - 1) / per)
    local count = n == lines - 1 and #list - per * (lines - 1) or per
    draw(item, i, x + w / 2 + ((i - 1) % per - (count - 1) / 2) * gap, y + (n - (lines - 1) / 2) * tall / 2, gap, lines == 1 and tall or tall / 2)
  end
end
local function squad()
  K.frame('SQUAD', true)
  local chosen = soldierHighLight
  if not chosen or chosen < 1 or chosen > 6 or not player.deployedTroops[chosen] then chosen = 1 end
  for i = 1, 6 do
    local s = player.deployedTroops[i]
    if s then
      local x, y = L + (i - 1) % 2 * 206, TOP + math.floor((i - 1) / 2) * 188
      local on = hit(x, y, 190, 172, 'squadSelect' .. i)
      local dead = s.dead == 1 or s.health <= 0
      slab(x, y, 190, 172, i == chosen or on)
      face(s, x + 20, y + 9, 2, dead and K.TINT)
      if s.spec and s.spec ~= '' then icon(_G['spec_' .. s.spec], x + 156, y + 118, 34, 34) end
      bar(x + 20, y + 136, 150, 7, s.health / math.max(1, s.maxHealth))
      out(s.name, x + 4, y + 145, 182, fit(s.name, 180, 20), WHITE, 'center')
      if dead then out('KIA', x + 20, y + 58, 150, F(30), WHITE, 'center') end
    end
  end
  local s = player.deployedTroops[chosen]
  if not s then return end
  local draft = changeName and changeName ~= 0 and Squad.classic_ui.draft()
  local x, w = 452, 452
  slab(x, TOP, w, H)
  if draft then
    rect(x + 14, TOP + 8, w - 28, 38, BLACK)
    local f = F(26)
    g.setScissor(x + 20, TOP + 8, w - 40, 38)
    local shift = math.min(0, w - 50 - f:getWidth(draft))
    plain(draft, x + 20 + shift, TOP + 11, 2000, f)
    if love.timer.getTime() % 1 < .65 then rect(x + 22 + shift + f:getWidth(draft), TOP + 13, 2, 28, WHITE) end
    g.setScissor()
  else
    out(s.name, x + 20, TOP + 10, w - 40, fit(s.name, w - 44, 30))
  end
  plain(soldierRankTell(s), x + 20, TOP + 48, 300, F(20), BLACK)
  out(math.floor(s.xp or 0) .. ' XP', x, TOP + 48, w - 20, F(20), WHITE, 'right')
  local half = (w - 60) / 2
  for i, m in ipairs({ { 'Health', s.health, s.maxHealth }, { 'Morale', s.morale or 0, 100 } }) do
    local bx = x + 20 + (i - 1) * (half + 20)
    row(m[1], math.max(0, math.floor(m[2])), bx, TOP + 84, half, 18)
    bar(bx, TOP + 110, half, 9, m[2] / math.max(1, m[3]))
  end
  local rows = require('includes/soldierStats').rows(s)
  local per = math.ceil(#rows / 2)
  for i, r in ipairs(rows) do
    -- The game's recruit starts with one hit before his first shot.
    if r[1] == 'Hits' and s.shots == 0 and s.hits == 1 then r[2] = '0' end
    row(r[1], r[2], x + 20 + math.floor((i - 1) / per) * (half + 20), TOP + 140 + (i - 1) % per * math.min(36, 400 / per), half, 18)
  end

  x, w = 920, R - 920
  local role = roles[s.spec or ''] or s.spec
  local on = hit(x, TOP, w, 152)
  slab(x, TOP, w, 152, on)
  local has = s.spec and s.spec ~= '' and _G['classFrame_' .. s.spec]
  picture(has or img('ui/squadIcon1.png'), x + 12, TOP + 12, w - 24, 96, 'grey', .5, .3)
  out(role:upper(), x, TOP + 114, w, fit(role:upper(), w - 20, 25), WHITE, 'center')
  if on then say(role, _G['specTxt_' .. (s.spec or '')] or 'No specialty yet. He gets one with experience.') end
  local y, gun = TOP + 168, s.weapon or {}
  on = hit(x, y, w, 152)
  slab(x, y, w, 152, on)
  local side = _G['side_' .. tostring(gun.tag)]
  if side then
    g.setScissor(x + 12, y + 6, w - 24, 104)
    set(WHITE)
    local k = side:getWidth() * 2 <= w - 24 and 2 or (w - 24) / side:getWidth()
    Chrome.sprite(side, math.floor(x + w / 2 - side:getWidth() * k / 2), math.floor(y + 60 - side:getHeight() * k / 2), k)
    g.setScissor()
  end
  local name = weapons[gun.tag] or gun.tag or 'Unarmed'
  out(name:upper(), x, y + 114, w, fit(name:upper(), w - 20, 25), WHITE, 'center')
  if on and gun.tag then
    local rate = gun.action
    if rate == 'auto' and (gun.rofTime or 0) > 0 then rate = math.ceil(60 / gun.rofTime) .. ' RPM' end
    say(name, _G['weaponText_' .. gun.tag], { { 'Range', gun.range or '-' }, { 'Damage', gun.damage or '-' }, { gun.action == 'auto' and 'Rate of fire' or 'Action', rate or '-' },
      { 'Bulk', gun.bulk or '-' }, { 'Capacity', gun.maxAmmo or '-' }, { 'Recoil', gun.recoil or '-' }, { 'Jam chance', (gun.jam or 0) .. '%' } })
  end
  y = TOP + 336
  slab(x, y, w, BOTTOM - y)
  K.title('PERKS', x, y, w, 20)
  if #(s.perks or {}) == 0 then plain('None yet', x, y + 50, w, F(18), BLACK, 'center') end
  rack(s.perks or {}, x + 10, y + 62, w - 20, 62, 48, 24, function(p, i, px, py, pw, ph)
    icon(_G['perk_' .. p], px, py, pw, ph)
    if hit(px - pw / 2, py - ph / 2, pw, ph, 'squadPerk' .. i) then
      local t = K.flat(_G['perkText' .. p])
      say(t:match('^[^:]+') or 'Perk', t:match(':%s*(.*)') or '')
    end
  end)
  out('AWARDS', x, y + 100, w, F(20), WHITE, 'center')
  if #(s.awards or {}) == 0 then plain('None yet', x, y + 150, w, F(18), BLACK, 'center') end
  rack(s.awards or {}, x + 10, y + 166, w - 20, 50, 72, 15, function(a, i, px, py, pw, ph)
    icon(_G['award' .. a.icon], px, py, pw, ph)
    if hit(px - pw / 2, py - ph / 2, pw, ph, 'squadAward' .. i) then say(a.name or 'Award', _G['awardDesc' .. a.icon]) end
  end)
  word(draft and 'SAVE NAME' or 'RENAME', R, 'right', K.low(25), 25, draft and 'squadSelect' .. chosen or 'squadRename')
  if draft then K.foot('Enter saves the name, Esc keeps the old one.', 300, 700, 'center') end
end
K.page('squad', squad)

-- ---- options -----------------------------------------------------------------------------------
-- 0.5.3b's two pages, with its names and in its order. What a setting does, its text and what locks it
-- come from the game's own list; one the game adds later stands at the end of the second page.
local Options = require 'includes/optionsMenu'
local places = {
  { { 'fullScreen', 'contextual', 'decal', 'part', 'music', 'vol' }, { 'floaty', 'fps', 'speed', 'MORE', 'CREDITS', 'RESET' } },
  { { 'muzzleFlash', 'fade', 'hardcore', 'selectable', 'rToReset', 'shuffleMaps' }, { 'training', 'windowed' } },
}
local names = { fullScreen = 'FULL SCREEN', contextual = 'SHOW TEXT CUES', decal = 'MAX DECALS', part = 'MAX PARTICLES', music = 'MUSIC', vol = 'MASTER VOLUME',
  floaty = 'FLOATY TEXT', fps = 'SHOW FPS', speed = 'SCROLL SPEED', muzzleFlash = 'NIGHT MUZZLE FLASH', fade = 'ROOF FADE TIMER', hardcore = 'HARDCORE DDAY',
  selectable = 'SELECTABLE ON DEATH', rToReset = 'R TO QUICK RESET', shuffleMaps = 'SHUFFLE MAPS', training = 'TRAINING PANEL', windowed = 'BORDERLESS WINDOW' }
local placed = {}
for _, page in ipairs(places) do for _, column in ipairs(page) do for _, id in ipairs(column) do placed[id] = true end end end
local second = false -- the page MORE OPTIONS opens

--- What a setting is now, and why it can't be changed, if so.
function K.setting_now(o, live)
  local id, value = o[2], player[o[3]]
  if id == 'windowed' then local _, _, flags = love.window.getMode() value = flags.borderless and 1 or 0
  elseif id == 'fullScreen' then value = love.window.getFullscreen() and 1 or 0 end
  local level = 0
  for n = 1, #(o.labels or {}) do if value == (o.values and o.values[n] or n) then level = n end end
  return value, Options.classic_ui.locked(id, live), level
end
local function setting(o, live, x, y, w)
  local id = o[2]
  local value, reason, level = K.setting_now(o, live)
  local known, opens = K.known(o[1]), id == 'training'
  -- The language packs have the names of 1.0.
  local label = known == o[1] and names[id] or known:upper()
  local on, now
  if o.labels or reason then on = inside(x, y, w, K.BAR) else on = hit(x, y, w, K.BAR, 'op_' .. id) end
  K.setting(label, x, y, w, o.labels and 150 or 120, on and opens and not reason, reason)
  if o.labels then
    K.steps(x + w - K.PAD, y, level, function(n, bx, by, bw, bh) hit(bx, by, bw, bh, 'op_' .. id .. n) end)
    now = o.labels[level]
  elseif opens then K.setting_value(value == 1 and 'TRAINING' or 'WAR', x, y, w, 20, reason)
  else
    if reason then K.setting_value('LOCKED', x, y, w - 34, 18, true) end
    K.tick(x + w - K.PAD, y, value == 1)
  end
  if on then
    local text = reason or o[4]
    if live and opens and not reason then
      text = player.learning == 1 and 'Switch to War. Your Training ribbon stays on record.'
        or 'Switch to Training. This awards the Training ribbon and prevents New Game Plus on this run.'
    end
    say(o[1], text, now and { { 'Now', now } }, { x, y, w, K.BAR })
  end
end
--- The game's settings by id, this page's two columns of them, its names, and those the game added later.
function K.option_rows(live)
  local own, rows, later = Options.classic_ui, {}, {}
  for _, group in ipairs(live and (player.mazocore or player.gameType == 1) and own.fieldGroups or own.groups) do
    for _, o in ipairs(group.rows) do
      rows[o[2]] = o
      if not placed[o[2]] then later[#later + 1] = o[2] end
    end
  end
  return rows, places[second and 2 or 1], names, later, second
end
function K.more_options(on) second = on end
local function options(live, trouble)
  local rows, page, _, later = K.option_rows(live)
  K.frame(second and 'ADVANCED OPTIONS' or 'OPTIONS', second and { run = function() second = false end } or live and 'pause_back' or true, live and 'Paused')
  local w = (R - L - GAP) / 2
  for c, column in ipairs(page) do
    local x, y = L + (c - 1) * (w + GAP), TOP
    local function link(label, id, run, color)
      local on = hit(x, y, w, K.BAR, id, { run = run })
      K.setting(label, x, y, w, 0, on, nil, color)
      y = y + K.STEP
    end
    for _, id in ipairs(column) do
      if rows[id] then
        setting(rows[id], live, x, y, w)
        y = y + K.STEP
      elseif id == 'MORE' then link('MORE OPTIONS', nil, function() second = true end)
      elseif id == 'CREDITS' and not live then link('CREDITS', 'op_credit')
      elseif id == 'RESET' and not live then link('RESET PROFILES', 'op_reset', nil, RED) end
    end
    if second and c == 2 then for _, id in ipairs(later) do setting(rows[id], live, x, y, w) y = y + K.STEP end end
  end
  if live then
    word('RESUME BATTLE', R, 'right', K.low(28), 28, 'pause_return')
    if trouble then
      word('RESUME WITHOUT SAVING', 640, 'center', K.low(20), 20, 'pause_unsaved')
      plain(trouble, 300, 630, 680, fit(trouble, 680, 17), { 225, 90, 80 }, 'center')
    end
  end
end
--- Options open on their first page.
function K.first_options() second = false end
--- Esc on the second page goes back to the first.
local function up(key)
  if second and (key == 'escape' or key == 'backspace') then second = false return true end
end
K.page('options', function() options() end, { key = up })

-- ---- pause -------------------------------------------------------------------------------------
-- The game's own places for the rows; only their look changes.
local Pause = require 'includes/pauseMenu'
local function pause_menu()
  local _, trouble, controls, training = Pause.classic_ui.state()
  rect(0, 0, 1280, 720, BLACK, .6)
  rect(428, 112, 424, 454, K.SLAB)
  rect(430, 114, 420, 450, BLACK)
  plain(pauseTxt, 428, 134, 424, F(45), WHITE, 'center')
  rect(454, 204, 372, 1, RED)
  if quitConfirm == 1 then plain(quitConfirmTxt, 454, 261, 372, fit(quitConfirmTxt, 372, 22), { 200, 200, 200 }, 'center') end
  for _, b in ipairs(controls or {}) do
    if b.title then
      local on = inside(b.X, b.Y, b.width, b.height)
      local f = fit(b.title, 350, 28)
      local w = f:getWidth(b.title)
      if on then rect(640 - w / 2 - 14, b.Y + 1, w + 28, b.height - 2, RED) end
      plain(b.title, b.X, b.Y + (b.height - f:getHeight()) / 2, b.width, f, on and WHITE or WORD, 'center')
    end
  end
  if trouble then plain(trouble, 438, 524, 404, fit(trouble, 404, 17), { 225, 90, 80 }, 'center') end
end
local function train_question()
  local _, _, controls = Pause.classic_ui.state()
  rect(0, 0, 1280, 720, BLACK, .6)
  rect(356, 245, 568, 230, K.SLAB)
  rect(358, 247, 564, 226, BLACK)
  plain('ENABLE TRAINING?', 356, 266, 568, F(30), WHITE, 'center')
  wrapped('The Training ribbon prevents New Game Plus on this campaign, even if you switch back to War.', 400, 316, 480, F(20), { 200, 200, 200 }, 'center')
  for i, b in ipairs(controls) do
    local s, on = i == 1 and 'STAY AT WAR' or 'ENABLE TRAINING', inside(b.X, b.Y, b.width, b.height)
    local w = F(25):getWidth(s)
    if on then rect(b.X + b.width / 2 - w / 2 - 14, b.Y + 2, w + 28, b.height - 4, RED) end
    plain(s, b.X, b.Y + 7, b.width, F(25), on and WHITE or WORD, 'center')
  end
end
K.train_question = train_question
K.page('pause', function() K.first_options() return pause_menu() end)
K.page('pause_options', function()
  local _, trouble, _, training = Pause.classic_ui.state()
  local mode = Pause.classic_ui.mode()
  if not training then options(mode, trouble) return end
  K.behind(options, mode, trouble)
  train_question()
end, { key = up })
