-- Classic UI: the pages before a battle in the Campaign, Classic and Mazocore, and Classic's stats.
local g = love.graphics
local K = require 'includes/classic_ui_kit'
local UI, Chrome = require 'includes/trenchUI', require 'includes/menuChrome'
local BLACK, SLAB, WHITE, RED, BRIGHT, GREY, INK, INKRED = K.BLACK, K.SLAB, K.WHITE, K.RED, K.BRIGHT, K.GREY, K.INK, K.INKRED
local L, R, TOP, BOTTOM, GAP, F, T = K.L, K.R, K.TOP, K.BOTTOM, K.GAP, K.F, K.T
local set, rect, plain, out, fit, wrapped = K.set, K.rect, K.plain, K.out, K.fit, K.wrapped
local centred, icon, picture, bar, row = K.centred, K.icon, K.picture, K.bar, K.row
local hit, word, slab, box, say = K.hit, K.word, K.slab, K.box, K.say
local H = BOTTOM - TOP
local inert = { inert = true }

-- ---- the calendar ------------------------------------------------------------------------------
local months = { { 'June', 30 }, { 'July', 31 }, { 'August', 31 }, { 'September', 30 }, { 'October', 31 }, { 'November', 30 }, { 'December', 31 },
  { 'January', 31 }, { 'February', 28 }, { 'March', 31 }, { 'April', 30 }, { 'May', 31 } }
--- The game's own war, without a mod's faction in it. Only then are its dates known.
function K.own_war()
  return not (QMFactions and QMFactions.get and (QMFactions.get('allied') or QMFactions.get('axis')))
end
--- The date `days` after 6 June 1944: day, month's name, year.
function K.date(days)
  local d, m, y = 6 + math.max(0, days), 1, 1944
  while d > months[m][2] do
    d, m = d - months[m][2], m + 1
    if m == 8 then y = y + 1 elseif m > 12 then m = 1 end
  end
  return d, months[m][1], y
end

-- ---- typed orders ------------------------------------------------------------------------------
--- A photo as a print on the sheet, without its colours.
local function print_on(im, x, y, w, h)
  rect(x, y, w, h, K.PRINT)
  picture(im, x + 6, y + 6, w - 12, h - 12, 'grey')
end
--- A heading as typists spaced them, underlined.
local function heading(s, x, y, w)
  s = K.shown(s):gsub('[%z\1-\127\194-\244][\128-\191]*', '%0 '):gsub(' $', '')
  local size, f = 20, nil
  repeat f = T(size, true) size = size - 1 until f:getWidth(s) <= w or size < 10
  plain(s, x, y, w, f, INK, 'center')
  local uw = math.min(w, f:getWidth(s))
  rect(x + (w - uw) / 2, y + 22, uw, 1, INK)
end
--- Numbered paragraphs (one alone has no number), as large as they fit. Returns the end's y and x.
local function paragraphs(parts, x, y, w, h, size, gap)
  local n = #parts > 1 and 28 or 0
  local f = K.sized(parts, w - n, h, T, size, 9, gap, 1.05)
  local last = 0
  for i, p in ipairs(parts) do
    if n > 0 then plain(i .. '.', x, y, 30, f, INK) end
    local _, lines = f:getWrap(p, w - n)
    last = x + n + f:getWidth(lines[#lines] or '')
    y = wrapped(p, x + n, y, w - n, f, INK, 'left', 1.05) + gap
  end
  return y - gap, last
end
function K.stamp(s, x, y)
  g.push()
  g.translate(x, y)
  g.rotate(-.04)
  g.setColor(.33, .13, .40, .78)
  g.setLineWidth(2)
  local w = F(18):getWidth(s) + 22
  g.rectangle('line', 0, 0, w, 29)
  g.setLineWidth(1)
  g.rectangle('line', 3.5, 3.5, w - 7, 22)
  g.setFont(F(18))
  g.print(s, 11, 3)
  g.pop()
end
K.heading, K.paragraphs = heading, paragraphs

-- ---- the Campaign's briefing -------------------------------------------------------------------
local Briefing = require 'includes/campaignBriefing'
--- The day and the schedule; with `written` the calendar's date first, where it is known.
local function days(written)
  local _, day, status = K.war(player)
  if not (written and K.own_war()) then return day, status end
  local d, m, year = K.date(player.gainz == 1 and 0 or player.dayz)
  return d .. ' ' .. m .. ' ' .. year, day .. ', ' .. status
end
local function brief(zone)
  local parts = {}
  for p in (K.shown(tostring(_G['brief_' .. zone] or '')) .. '\n'):gmatch('(.-)\n') do
    p = p:match('^%s*(.-)%s*$')
    if p ~= '' then parts[#parts + 1] = p end
  end
  return parts
end
--- 0.5.3b's way: the photo in its own box, black letters on the panel beside it.
local function plain_orders(photo, w, title, under, parts, h, size, align)
  slab(L, TOP, w, h)
  picture(photo, L + 12, TOP + 12, w - 24, h - 24, 'grey')
  local x, tw = L + w + GAP, 786 - w - GAP
  slab(x, TOP, tw, h)
  K.title(title, x, TOP, tw)
  local y = TOP + 54
  if under then plain(under, x, TOP + 42, tw, F(20), BLACK, 'center') y = TOP + 80 end
  local f = K.sized(parts, tw - 40, TOP + h - 16 - y, F, size, 12, 14, 1.06)
  for _, p in ipairs(parts) do y = wrapped(p, x + 20, y, tw - 40, f, BLACK, align or 'left', 1.06) + 14 end
end
--- The option: the order typed on a sheet of paper.
local function typed_orders(zone, x, y)
  slab(x, y, 786, 415)
  x, y = x + 12, y + 12
  set(WHITE)
  if classic_ui_order_sheet then g.draw(classic_ui_order_sheet, x, y) else rect(x, y, 762, 391, K.PRINT) end
  print_on(_G['briefing_' .. zone], x + 48, y + 22, 142, 346)
  local l, w = x + 212, 520
  heading(sectorTell2(), l, y + 20, w)
  local left, right = days(true)
  plain(left, l, y + 54, w, T(16), INK)
  plain(right, l, y + 54, w, T(16), player.gainz - 1 < player.dayz and player.gainz > 1 and INKRED or INK, 'right')
  local parts = brief(zone)
  local retry = player.ui_tries > 1
  paragraphs(parts, l, y + 84, w, retry and 270 or 296, 16, 9)
  if retry then K.stamp('ATTEMPT ' .. player.ui_tries, x + 762 - 128, y + 391 - 36) end
end

--- The ability that draws new conditions or new offers: its icon, what is left of it, and why not.
local function reroll(id, x, y, button)
  local s, ready = briefingReroll(id)
  if not s then return end
  local on = hit(x - 20, y - 22, 84, 44, ready and button or nil)
  if on and ready then rect(x - 24, y - 24, 90, 48, RED) end
  icon(_G['playerSkillIcon' .. id], x, y, 38, 38, not ready and .45)
  local left = s.rarity - s.use
  if s.timer > 0 then out(UI.clock(math.ceil(s.timer)), x + 20, y - 13, 60, F(20))
  else out('x' .. left, x + 24, y - 13, 40, F(22), ready and WHITE or { 170, 170, 170 }) end
  if on then
    local name = _G['skillText_' .. id]
    if s.timer > 0 then say(name, name .. ' is recharging. Cooldowns advance in battle.')
    elseif not ready then say(name, 'Tactical Advantage is only available before the first attempt.')
    elseif id == 10 then say(name, 'Tactical Advantage replaces all three battle conditions.', { { 'Uses left', left } })
    else say(name, 'Westpointer replaces all three offers. You keep your promotion credit.', { { 'Uses left', left } }) end
  end
end

local intel = { 'enemy', 'size', 'quality', 'terrain', 'def', 'spec', 'roads', 'length', 'attempt', 'casualty' }
local function sentence(s) return (tostring(s):match('^%s*(.-)%s*$'):gsub('^%l', string.upper)) end
local function briefing()
  K.frame('CAMPAIGN', true)
  local zone = zoneNbrTell()
  if K.on('paper_orders') then typed_orders(zone, L, TOP)
  else
    local day, status = days()
    plain_orders(_G['briefing_' .. zone], 174, sectorTell2(), day .. ', ' .. status, brief(zone), 415, 23)
  end

  slab(L, 523, 786, 117)
  K.title('COMMAND ABILITIES', L, 523, 786)
  local free = availableSkillSlot()
  for i = 1, 12 do K.ability(i, L + 50 + (i - 1) * 62.4, 594, free, 'campaignCredit') end
  if free then word('CHOOSE ABILITY', L + 766, 'right', 536, 20, 'campaignChoose') end

  local x, w = 842, R - 842
  slab(x, TOP, w, H)
  K.title('INTEL', x, TOP, w)
  for i, key in ipairs(intel) do
    local v = _G['ui_brief_' .. key .. '_desc' .. zone]
    if key == 'casualty' then v = player.currentCasualty elseif key == 'attempt' then v = math.max(1, player.ui_tries) end
    row(sentence((_G['ui_brief_' .. key] or key):gsub(':%s*$', '')), sentence(v), x + 20, TOP + 52 + (i - 1) * 29, w - 40, 20)
  end

  local y = TOP + 366
  out('BATTLE CONDITIONS', x + 20, y, w - 40, F(25))
  reroll(10, x + w - 78, y + 16, 'reRollBc')
  local blind = player.bcModBlind > 0 or checkBc(62)
  for i = 1, 3 do
    local id = blind and 62 or player.bc[i].id
    local px = x + 20 + (i - 1) * (w - 40 - 76) / 2
    local name = _G['conditionTitle_' .. id] or ''
    -- In its own colours: a condition tells you something, it is not a button.
    picture(_G['cond' .. id], px, y + 44, 76, 76)
    if hit(px, y + 44, 76, 76, 'conditionSelect_' .. i, inert) then
      set(WHITE)
      g.setLineWidth(2)
      g.rectangle('line', px - 1, y + 43, 78, 78)
      g.setLineWidth(1)
      say(name, _G['conditionText_' .. id])
    end
    plain(name, px - 24, y + 126, 124, F(name:len() > 30 and 13 or 16), BLACK, 'center')
  end
  word(player.ui_gameStarted == 1 and 'RESUME BATTLE' or "29th, LET'S GO!", R, 'right', K.low(28), 28, 'menu_go')
end

-- ---- choosing a command ability ------------------------------------------------------------------
local function ability_choice()
  K.frame('COMMAND ABILITY', true)
  local slot = availableSkillSlot()
  local k, w, h = 1.25, 340, 486
  for i, s in ipairs(player.skillPick) do
    local x, y = 640 - w / 2 + (i - 2) * (w + 40), 122
    local on = hit(x, y, w, h, slot and 'campaignPick' .. i or nil) and slot
    if on then
      y = y - 8
      set(WHITE)
      g.rectangle('fill', x - 3, y - 3, w + 6, h + 6, 14)
    end
    set(WHITE)
    g.draw(skillCard, x, y, 0, k, k)
    local im = _G['playerSkillIcon' .. s.id]
    if im then centred(im, x + w / 2, y + 142, 1.75) end
    if _G['rarity' .. s.rarity] then centred(_G['rarity' .. s.rarity], x + w / 2, y + 186) end
    local name = _G['skillText_' .. s.id]
    plain(name, x + 34, y + 220, w - 68, fit(name, w - 76, 25), INK, 'center')
    local text = K.ability_text(s.id)
    wrapped(text, x + 40, y + 256, w - 80, K.sized({ text }, w - 80, 178, F, 19, 13, 0, 1.04), INK, 'left', 1.04)
    if on then set(WHITE) centred(okButtonIcon, x + w / 2, y + h - 14) end
  end
  if briefingReroll(12) then
    local _, ready = briefingReroll(12)
    word('REROLL', R - 96, 'right', K.low(25), 25, ready and 'reRollAbilities' or nil, nil, not ready and 'off' or nil)
    reroll(12, R - 58, 688, 'reRollAbilities')
  end
  local n = player.skillCredit
  if n > 1 then K.foot(n .. ' abilities to choose', 300, 680, 'center') end
end
K.page('briefing', briefing)
K.page('ability', ability_choice)

-- ---- classic -------------------------------------------------------------------------------------
local Classic = require 'includes/classicMenu'
local Records = require 'includes/recordsUI'
K.records = Records
local function classic()
  local own = Classic.classic_ui
  K.frame('CLASSIC', true)
  local idle = player.ui_gameStarted ~= 1
  local event, x, w = own.events[specialEvent], L, 192
  local on = hit(x, TOP, w, H, event and idle and 'specialEventDeploy' or nil)
  slab(x, TOP, w, H, on and event and idle)
  if event then
    local ribbon = event.ribbon and _G['rib' .. event.ribbon]
    picture(_G['specialEvent_' .. specialEvent], x + 12, TOP + 12, 168, H - (ribbon and 112 or 72), K.on('red_photos') and not on)
    if ribbon then icon(ribbon, x + w / 2, TOP + H - 72, 90, 30) end
    out(event.title, x, TOP + H - 48, w, fit(event.title, w - 16, 28), WHITE, 'center')
    if on then
      local rows = {}
      if event.window then rows[#rows + 1] = { 'Event', event.window } end
      if event.ribbon then
        rows[#rows + 1] = { 'Ribbon', _G['ribName_' .. event.ribbon] .. (hasRib(event.ribbon) and ', earned' or '') }
        rows[#rows + 1] = { 'Gives', event.bonus }
      end
      say('Special event', event.goal, rows)
    end
  else
    picture(mnb2Sub1, x + 12, TOP + 12, 168, H - 124, 'grey')
    out('BEST WAVE', x, TOP + H - 104, w, F(25), WHITE, 'center')
    out(player.maxWave or 0, x, TOP + H - 68, w, F(45), WHITE, 'center')
  end
  local h
  w, h = 236, 230
  for i, m in ipairs(own.modes) do
    x = 248 + (i - 1) % 4 * (w + GAP)
    local y = TOP + math.floor((i - 1) / 4) * (h + GAP)
    local locked = player.mnb2Rank < m[3]
    on = hit(x, y, w, h, not locked and idle and 'mnb2SubDeploy' .. m[1] or nil)
    slab(x, y, w, h, on and not locked and idle)
    picture(_G['mnb2Sub' .. m[2]], x + 12, y + 12, w - 24, h - 60, locked, .5, .45)
    if locked then out('Rank ' .. m[3], x, y + 78, w, F(28), WHITE, 'center') end
    out(m[4], x, y + h - 41, w, fit(m[4], w - 16, 25), WHITE, 'center')
    if on then
      local rows = m[1] == 5 and { { 'Left over', (player.mnb2LeftOverTp or 0) .. ' TP' } } or m[1] == 6 and { { 'Reserve', 50 + 10 * math.max(0, player.mnb2Rank - 8) .. ' TP' } } or nil
      say(m[4], m[6] .. (locked and ' Opens at rank ' .. m[3] .. ', ' .. mnb2RankTell(m[3]) .. '.' or ''), rows)
    end
  end
  local y = TOP + 2 * (h + GAP)
  local rw = 3 * w + 2 * GAP
  slab(248, y, rw, BOTTOM - y)
  local level = math.max(1, math.min(13, player.mnb2Rank))
  icon(_G['command_' .. level], 292, y + 27, 60, 44)
  local name = mnb2RankTell(level)
  out(name, 338, y + 15, 230, fit(name, 210, 22))
  local part, words = K.rank_progress(level, player.mnb2Experience)
  bar(560, y + 23, 248 + rw - 580, 12, part)
  if K.inside(248, y, rw, BOTTOM - y) then say('Classic rank ' .. level, words) end
  -- The game opens the stats on the press, from this place.
  local b = Records.classicStats
  QM.UI.place(b, 248 + rw + GAP, y, w, BOTTOM - y)
  box('CLASSIC STATS', b.x, b.y, b.w, b.h, 22, 'classicStats', inert)
end
K.page('classic', classic)

-- ---- classic stats ---------------------------------------------------------------------------------
local own = Records.classic_ui
local tabs = { 'TOTALS', 'WAVES PER GAME', 'TP PER WAVE', 'ENEMIES PER WAVE', 'KILLS PER TP', 'DEPLOYMENTS' }
local short = { nil, 'WAVES', 'TP', 'ENEMIES' } -- in the header; the box has the full name
local function nothing(title, body)
  slab(L, TOP, R - L, H)
  out(title, L, TOP + 230, R - L, F(30), WHITE, 'center')
  plain(body, L, TOP + 280, R - L, F(20), BLACK, 'center')
end
local function list(title, rows, x, w)
  slab(x, TOP, w, H)
  K.title(title, x, TOP, w)
  if #rows == 0 then return plain('Finish a Classic battle to see its report here.', x, TOP + 230, w, F(20), BLACK, 'center') end
  local n, half = math.ceil(#rows / 2), (w - 60) / 2
  local step = math.min(36, (H - 64) / n)
  for i, r in ipairs(rows) do row(r[1], r[2], x + 20 + math.floor((i - 1) / n) * (half + 20), TOP + 54 + (i - 1) % n * step, half, 18) end
end
local function chart(p, kind)
  local points = require('includes/battleRecords').series(p, kind)
  if #points == 0 then return nothing('NO CHART YET', 'Complete a Classic battle to start this chart.') end
  slab(L, TOP, R - L, H)
  K.title(K.known(tabs[Records.tab]), L, TOP, R - L)
  local x, y, w, h = L + 90, TOP + 68, R - L - 130, H - 130
  local top = 0
  for _, p in ipairs(points) do top = math.max(top, p.y) end
  -- Four round steps up the side.
  local step = math.max(top, .04) / 4
  local size = 10 ^ math.floor(math.log10(step))
  for _, m in ipairs({ 1, 2, 2.5, 5, 10 }) do if step <= m * size then step = m * size break end end
  for i = 0, 4 do
    local yy = y + h - i / 4 * h
    rect(x, yy, w, 1, BLACK, i == 0 and 1 or .35)
    plain(own.fmt(step * i), x - 86, yy - 12, 76, F(18), BLACK, 'right')
  end
  local line, near, dist = {}, nil, 1e9
  local mx, first, last = love.mouse.getX(), points[1].x, points[#points].x
  local over = K.inside(x - 10, y - 10, w + 20, h + 40)
  local every, labelled = math.ceil(#points / 14), -100
  for i, p in ipairs(points) do
    local px, py = x + (last == first and .5 or .015 + .97 * (p.x - first) / (last - first)) * w, y + h - p.y / (4 * step) * h
    line[#line + 1], line[#line + 2] = px, py
    if (i - 1) % every == 0 and px - labelled > 34 then labelled = px plain(p.x, px - 30, y + h + 6, 60, F(18), BLACK, 'center') end
    if over and math.abs(mx - px) < dist then near, dist = { px, py, p }, math.abs(mx - px) end
  end
  set(WHITE)
  g.setLineWidth(3)
  if #line >= 4 then g.line(line) end
  g.setLineWidth(1)
  if #points <= 150 then for i = 1, #line, 2 do g.circle('fill', line[i], line[i + 1], #points > 45 and 3 or 5) end end
  local what = kind == 'games' and 'Game' or 'Wave'
  if near then
    set(RED)
    g.circle('fill', near[1], near[2], 8)
    local rows, unit = { { sentence(own.units[kind][2]), own.fmt(near[3].y) } }, near[3].samples
    if unit then rows[2] = { 'Battles', own.fmt(unit) } end
    say(what .. ' ' .. near[3].x, '', rows, { near[1] - 12, near[2] - 12, 24, 24 })
  end
  plain(what, x, y + h + 30, w, F(18), BLACK, 'center')
end
local function deployments(p)
  local all, total = {}, 0
  for k, n in pairs(require('includes/battleRecords').ensure(p).deployments) do if n > 0 then all[#all + 1] = { k, n } total = total + n end end
  if total == 0 then return nothing('NO DEPLOYMENTS YET', 'Deploy infantry in Classic to see the breakdown by unit.') end
  table.sort(all, function(a, b) return a[2] == b[2] and a[1] < b[1] or a[2] > b[2] end)
  local y = TOP
  slab(L, y, R - L, H)
  K.title('DEPLOYMENTS', L, y, R - L)
  row('Men deployed', own.fmt(total), L + 20, y + 44, R - L - 40, 20)
  local step = math.min(62, (H - 90) / #all)
  local size = step >= 28 and 20 or 14
  for i, e in ipairs(all) do
    local yy = y + 78 + (i - .5) * step
    icon(_G['spec_' .. e[1]] or e[1] == 'rifleman' and spec_rifle or nil, L + 42, yy, 46, step - 2)
    local name = own.names[e[1]] or sentence(e[1]:gsub('(%l)(%u)', '%1 %2'))
    plain(name, L + 80, yy - size * .6, 130, fit(name, 126, size), BLACK)
    bar(L + 220, yy - math.min(10, step / 3), 790, math.min(20, step / 1.5), e[2] / all[1][2])
    out(own.fmt(e[2]), L + 1000, yy - size * .6, 80, F(size), WHITE, 'right')
    out(string.format('%.0f%%', e[2] / total * 100), L + 1090, yy - size * .6, 90, F(size), WHITE, 'right')
  end
end
local function stats()
  K.frame('CLASSIC STATS', { run = own.goBack })
  local more, names = {}, {}
  for i = 1, #tabs do
    -- A translation has the full name only.
    names[i] = K.known(tabs[i]) == tabs[i] and short[i] or K.known(tabs[i])
    more[i] = { id = 'statsTab' .. i, inert = true, run = function() own.selectTab(i) end }
  end
  K.tabs('CLASSIC STATS', names, Records.tab, more)
  local p = Records.profile
  if not p then nothing('NO CLASSIC RECORD YET', 'Play Classic to begin your service record.')
  elseif Records.tab == 1 then
    local totals, last, game = Records.groups(p)
    list('CAREER', totals, L, 592)
    list(game and game.partial and 'LAST BATTLE, IN PART' or 'LAST BATTLE', last, L + 608, 592)
  elseif Records.tab == 6 then deployments(p)
  else chart(p, own.kinds[Records.tab]) end
end
K.page('records', stats)

-- ---- mazocore --------------------------------------------------------------------------------------
local Mazo = require 'includes/mazocoreBriefing'
local mission = {
  'Lead six men from Omaha Beach to Germany across more than 400 miles of continuous terrain. One survivor keeps the run alive. Commander rank and XP never carry over.',
  'Use a looted Take Charge order to recruit an allied soldier as a permanent replacement for a casualty. Ostruppen defectors can also join your squad.',
  'Arrows at the screen edges point to nearby orders. Walk over a gold ring to collect one. Each order works once. Your squad keeps any gear it scavenges.',
  'Battle conditions change at random. Read intel papers or listen to your radioman for updates. Expect rain and seasonal snow.',
  'A day lasts 24 minutes and a night 6, with a minute of dusk and of dawn between them.',
}
local function mazocore(p, active)
  K.frame('MAZOCORE', 'mazocore_back')
  local x, w
  if K.on('paper_orders') then
    slab(L, TOP, 786, H)
    local y = TOP + 12
    x = L + 12
    set(WHITE)
    if classic_ui_mazocore_sheet then g.draw(classic_ui_mazocore_sheet, x, y) else rect(x, y, 762, 524, K.PRINT) end
    print_on(K.img('ui/mazocoreBriefing.png'), x + 48, y + 24, 182, 476)
    heading('OMAHA TO GERMANY', x + 254, y + 24, 480)
    paragraphs(mission, x + 254, y + 64, 480, 436, 16, 16)
  else plain_orders(K.img('ui/mazocoreBriefing.png'), 226, 'OMAHA TO GERMANY', nil, mission, H, 22) end
  x, w = 842, R - 842
  slab(x, TOP, w, H)
  local run = p and p.mazocore
  local going = run and not run.finished
  -- Before the first run there is little to tell, so a photo has the place.
  local top = run and TOP or TOP + 264
  if not run then picture(K.img('ui/squadLostPic.png'), x + 12, TOP + 12, w - 24, 248, 'grey') end
  local title = not run and 'NEW RUN' or going and 'RUN IN PROGRESS' or run.finished == 'VICTORY / END OF THE WAR' and 'VICTORY IN EUROPE' or tostring(run.finished)
  K.title(title, x, top, w)
  local rows, part = { { 'Landing', 'Hardcore D-Day' }, { 'Squad', '6 soldiers' }, { 'Saved', 'Every 90 seconds' } }, 0
  if run then
    rows = Mazo.runRows(p)
    part = run.finished == 'VICTORY / END OF THE WAR' and 1 or (run.distance or 0) / require('includes/mazocoreStream').warEnd
  end
  bar(x + 20, top + 62, w - 40, 14, part)
  plain('Omaha Beach', x + 20, top + 82, 200, F(18), BLACK)
  plain('Germany', x + 20, top + 82, w - 40, F(18), BLACK, 'right')
  for i, r in ipairs(rows) do row(r[1], r[2], x + 20, top + 128 + (i - 1) * 38, w - 40, 20) end
  local go = going and 'CONTINUE RUN' or 'LAND ON OMAHA'
  local _, left = word(go, R, 'right', K.low(28), 28, 'mazocore_continue')
  if going then word('NEW RUN', left - 22, 'right', K.low(25), 25, 'mazocore_new') end
  if active then word('SQUAD', 420, 'center', K.low(25), 25, 'mazocore_squad') end
end
local function keep()
  require('includes/mazocore').confirmRestart = false
  MainMenu.backSound()
end
K.page('mazocore', function(p, active, confirm)
  if not confirm then return mazocore(p, active) end
  K.behind(mazocore, p, active)
  K.ask('REPLACE THIS RUN?', 'All progress in this run will be lost.', { 'KEEP IT', nil, { run = keep } }, { 'NEW RUN', 'mazocore_new' })
end)
