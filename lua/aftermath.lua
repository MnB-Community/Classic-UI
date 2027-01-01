-- Classic UI: the pages the game still draws itself in one long function: after a battle, the end of
-- the war, the memorial and its letters, difficulty, resets, credits, the end of the demo.
local g = love.graphics
local K = require 'includes/classic_ui_kit'
local UI = require 'includes/trenchUI'
local BLACK, SLAB, WHITE, RED, BRIGHT, GREY, INK, TINT = K.BLACK, K.SLAB, K.WHITE, K.RED, K.BRIGHT, K.GREY, K.INK, K.TINT
local L, R, TOP, BOTTOM, GAP, F, T = K.L, K.R, K.TOP, K.BOTTOM, K.GAP, K.F, K.T
local set, rect, plain, out, fit, wrapped = K.set, K.rect, K.plain, K.out, K.fit, K.wrapped
local centred, icon, picture, bar, row, face = K.centred, K.icon, K.picture, K.bar, K.row, K.face
local hit, word, slab, say = K.hit, K.word, K.slab, K.say
local H = BOTTOM - TOP
local inert = { inert = true }
local PALE = { 214, 214, 214 }
local function clock(n) return (secToMin(math.max(0, math.floor(n == n and n or 0))):gsub(' ', '')) end
local function letters_word()
  local n = CampaignMemorial.missionCount()
  if n > 0 then word('LETTERS HOME (' .. n .. ')', 640, 'center', K.low(25), 25, 'missionLetters') end
end
-- The lines mods add after a battle (QM.Debrief), in this page's place for them; the place they have on
-- the game's page is kept, for when the game draws it.
local home = {}
function K.lines_home(kind)
  local D = QM and QM.Debrief
  if D and D.PLACE and home[kind] then D.PLACE[kind] = home[kind] end
end
local function mod_lines(kind, x, y, w)
  local D = QM and QM.Debrief
  if not (D and D.PLACE and __qm_debrief_draw) then return end
  home[kind] = home[kind] or D.PLACE[kind]
  D.PLACE[kind] = { y, 24, 'cardFont', x, w, whole = true }
  set(WHITE)
  __qm_debrief_draw(kind)
end

-- ---- after a battle ----------------------------------------------------------------------------
local function victory()
  K.result('MISSION SUCCESSFUL', sectorTell3())
  local w = 452
  slab(L, TOP, w, H)
  local rows = {
    { 'Sector secured', player.ui_success, box2Timer >= 1.5 }, { 'Time, ' .. clock(player.missionTime), player.ui_time, box3Timer >= 2 },
    { 'Kills, ' .. player.kills - player.killStart .. ' of ' .. player.kills - player.killStart + player.axisAlive, player.ui_kills, box4Timer >= 2.5 },
    { 'Squad alive, ' .. squadSize(), player.ui_squad, box5Timer >= 3 }, { 'Win streak, ' .. player.winStreak, player.ui_streak, box6Timer >= 3.5 } }
  for i, r in ipairs(rows) do if r[3] then row(r[1], r[2], L + 20, TOP + 24 + (i - 1) * 60, w - 40, 25) end end
  rect(L + 20, TOP + 326, w - 40, 2, BLACK)
  out('XP', L + 20, TOP + 346, 200, F(40))
  if box9Timer >= 6.5 then out(player.ui_xpTotal, L + 20, TOP + 346, w - 40, F(40), WHITE, 'right') end
  if box7Timer >= 4 then row('Secrets found', player.secretFound .. ' of ' .. secretsNotFound() + player.secretFound, L + 20, TOP + 424, w - 40, 25) end
  mod_lines('won', L + 20, TOP + 474, w - 40)
  local x = L + w + GAP
  local cw = (R - x - 2 * GAP) / 3
  for i = 1, 6 do
    local s = player.deployedTroops[i]
    local sx, sy = x + (i - 1) % 3 * (cw + GAP), TOP + math.floor((i - 1) / 3) * 172
    slab(sx, sy, cw, 156)
    if s and box8Timer >= 4.5 then
      local dead = s.dead == 1 or s.health <= 0
      face(s, sx + 12, sy + 12, 1, dead and TINT)
      out(s.name, sx + 98, sy + 30, cw - 104, fit(s.name, cw - 108, 20))
      if dead then plain('Killed in action', sx + 12, sy + 104, cw - 24, F(20), BLACK)
      else
        local new = {}
        for _, a in ipairs(s.awards or {}) do if a.called == 0 then new[#new + 1] = a end end
        local step = math.min(38, (cw - 60) / math.max(1, #new - 1))
        for n, a in ipairs(new) do
          local ax = sx + 34 + (n - 1) * step
          icon(_G['award' .. a.icon], ax, sy + 116, 50, 72)
          if hit(ax - step / 2, sy + 80, step, 72, 'menu_award', inert) then say(a.name, _G['awardDesc' .. a.icon]) end
        end
      end
    end
  end
  local y = TOP + 344
  local gw = (R - x - 3 * GAP) / 4
  for i, a in ipairs(K.grades) do
    local gx, marks = x + (i - 1) * (gw + GAP), player[a[2]]
    slab(gx, y, gw, BOTTOM - y)
    K.title(K.known(a[1]), gx, y, gw, 20)
    if box9Timer >= 5.5 and #marks > 0 then
      -- A battle without a shot leaves no number to grade.
      local mark, change = marks[#marks], doAverageDiff(marks)
      out(mark == mark and gradeTell(mark) or '--', gx, y + 44, gw, F(80), RED, 'center')
      out(change:find('nan', 1, true) and '--' or change, gx, y + 156, gw, F(25), WHITE, 'center')
    end
    if K.inside(gx, y, gw, BOTTOM - y) then say(a[1], _G[a[3]]) end
  end
  letters_word()
  word('CONTINUE', R, 'right', K.low(28), 28, 'menu_back')
end

local function squad_lost()
  K.result(player.ui_sack == 1 and retreatTxt or squadLostTxt, sectorTell2())
  slab(340, TOP, 600, 372)
  picture(K.img('ui/squadLostPic.png'), 352, TOP + 12, 576, 348, true)
  local y = wrapped(tipText or '', 240, TOP + 392, 800, F(25), PALE, 'center')
  mod_lines('lost', 190, math.max(y + 8, TOP + 436), 900)
  word('BACK', L, 'left', K.low(25), 25, 'menu_back')
  letters_word()
  if player.diff <= 0 then word('TRAINING', R, 'right', K.low(25), 25, 'menu_training') end
end

local function classic_debrief()
  local waves, best, average = tempCurrentWave or 0, math.max(1, tempMaxWave or 1), tempAvWave or 0
  K.result(waves == 1 and '1 WAVE' or waves .. ' WAVES', 'CLASSIC')
  slab(L, TOP, R - L, 92)
  local x, w = L + 20, R - L - 40
  -- The game moves this gauge, 1130 long.
  local part = math.min(1, (mnb2WaveGage or 0) / 1130)
  bar(x, TOP + 38, w, 24, part)
  local ax = x + w * math.min(1, average / best)
  rect(ax - 1, TOP + 32, 3, 36, WHITE)
  local bonus = average >= 100 and ', +30% XP' or average >= 75 and ', +15% XP' or average >= 50 and ', +5% XP' or ''
  local function under(s, cx, y) plain(s, math.max(x, math.min(x + w - 220, cx - 110)), y, 220, F(18), BLACK, cx < x + 110 and 'left' or cx > x + w - 110 and 'right' or 'center') end
  under('This game ' .. waves, x + w * part, TOP + 66)
  local near = ax > x + w - 230
  under('Average ' .. average .. bonus, near and ax - 100 or ax, TOP + 8)
  if not near or ax < x + w - 60 then plain('Best ' .. (tempMaxWave or 0), x, TOP + 8, w, F(18), BLACK, 'right') end
  local y = TOP + 108
  slab(L, y, 250, BOTTOM - y)
  K.title('HERO OF THE DAY', L, y, 250)
  if tempMVPEyes and tempMVPEyes ~= 0 then
    face({ eyes = tempMVPEyes, nose = tempMVPNose, mouth = tempMVPMouth, hair = tempMVPHair }, L + 50, y + 58, 2)
    if tempMVPSpec and tempMVPSpec ~= '' then icon(_G['spec_' .. tempMVPSpec], L + 190, y + 172, 38, 38) end
    out(tempMVPName or '', L, y + 198, 250, fit(tempMVPName or '', 230, 28), WHITE, 'center')
    row('Kills', tempMVPKills or 0, L + 20, y + 248, 210)
    row('Time alive', clock(tempMVPTimeAlive or 0), L + 20, y + 278, 210)
    local quote = tostring(tempMVPQuote or '')
    wrapped(quote, L + 20, y + 328, 210, K.sized({ quote }, 210, 100, F, 20, 12, 0, 1.06), BLACK, 'center')
  end
  local sx = L + 250 + GAP
  slab(sx, y, R - sx, BOTTOM - y)
  local function percent(a, b) return b and b > 0 and math.ceil(a * 100 / b) .. '%' or '-' end
  local rows = {
    { 'Enemies killed', tempCurrentKill }, { 'Soldiers lost', tempMnb2Casualty }, { 'Soldiers deployed', tempMnb2Deployed }, { 'Mission time', clock(tempMnb2MisTime or 0) },
    { 'Average soldier life', clock((tempMnb2lifeTimeSum or 0) / math.max(1, tempMnb2Casualty or 1)) }, { 'Ground gained', SoldierStats.miles(tempMnb2Ground) }, { 'Shots fired', tempMnb2Shots },
    { 'Squad accuracy', percent(tempMnb2Hits, tempMnb2Shots) }, { 'Shots received', tempMnb2EnemyShots },
    { 'Enemy accuracy', percent(tempMnb2EnemyHits, tempMnb2EnemyShots) }, { 'Ordnance dropped', tempMnb2OrdinanceDropped }, { 'Ordnance received', tempMnb2OrdinanceRecieved },
    { 'Airstrikes called', tempMnb2AirDropped }, { 'Airstrikes received', tempMnb2AirRecieved }, { 'Medic heals', tempMnb2Stiches }, { 'Medic saves', tempMnb2Saves },
    { 'Cover saves', tempMnb2Cover }, { 'Fires ignited', tempMnb2Fire }, { 'Enemies burned', tempMnb2BBQ or player.mnb2BBQ }, { 'Vehicles deployed', tempMnb2VehDeployed },
    { 'Longest vehicle stay', clock(tempMnb2VehMaxStay or 0) }, { 'Buildings made', tempMnb2Build }, { 'Buildings lost', tempMnb2BuildDestroyed }, { 'Games played', temptotalMNB2Game },
    { 'Waves, all games', tempMnb2VCWaves }, { 'Deployed, all games', tempMnb2VCDeploys } }
  local cw = (R - sx - 80) / 3
  local lines = QM and QM.Debrief and #(QM.Debrief.handlers or {}) > 0
  local step = lines and 41 or 46
  for i, r in ipairs(rows) do row(r[1], r[2] == nil and 0 or r[2], sx + 20 + math.floor((i - 1) / 9) * (cw + 20), y + (lines and 12 or 20) + (i - 1) % 9 * step, cw, 20) end
  if lines then mod_lines('classic', sx + 20, BOTTOM - 54, R - sx - 40) end
  word('BACK', L, 'left', K.low(25), 25, 'menu_back')
  -- The game opens the stats on the press, from this place.
  local b = K.records.classic_ui.debriefButton
  local f = F(25):getWidth('CLASSIC STATS')
  QM.UI.place(b, R - f - 14, 668, f + 28, 40)
  word('CLASSIC STATS', R, 'right', K.low(25), 25, 'classicDebriefStats', inert)
end

-- ---- the end of the war --------------------------------------------------------------------------
local eagle
--- The eagle of the game's own letter, as ink without that letter's paper.
local function seal()
  if eagle == nil then
    eagle = false
    local src = love.image.newImageData('ui/letterBg.png')
    if src:getWidth() >= 356 and src:getHeight() >= 188 then
      local ink = love.image.newImageData(206, 170)
      ink:mapPixel(function(x, y)
        local r, gr, b = src:getPixel(x + 150, y + 18)
        local grey = .299 * r + .587 * gr + .114 * b
        return 1, 1, 1, math.max(0, math.min(1, (.463 - grey) / .314))
      end)
      eagle = g.newImage(ink)
    end
  end
  return eagle
end
local function sheet(im, x, y, w, h)
  set(WHITE)
  if im then g.draw(im, x, y) else rect(x, y, w, h, K.PRINT) end
end
-- What the epilogue says, a line every ten seconds. The game looks for a line's man as it opens.
local epilogue = {
  { function() return winPara1Txt .. player.dayz .. winPara2Txt end }, { function() return #player.cimetery .. winPara3Txt end },
  { function() return winPara4Txt .. player.kills .. winPara5Txt end }, { function() return winPara6Txt .. winTime(player.totalTime) end },
  { 'winPara7Txt', 'bestSoldier' }, { 'winPara8Txt', 'bestWarrior' }, { 'winPara9Txt', 'bestVet' }, { 'winPara10Txt', 'bestUnlucky' },
  { 'winPara11Txt', 'bestTough' }, { 'winPara12Txt', 'bestSniping' }, { 'winPara13Txt', 'bestSlugger' },
}
local found, war
local function war_won()
  local t = box1Timer
  rect(0, 0, 1280, 720, BLACK)
  if t < 10.55 then
    if t > 1 and t < 5 then plain((modeTell(player.diff) .. ngPlusTxt):gsub('^%l', string.upper), 0, 330, 1280, F(40), WHITE, 'center') end
  elseif t < 35 then
    -- The letter, then the photo as the letter fades.
    if t > 32 then
      set(WHITE)
      g.setScissor(0, 0, 1280, 656)
      g.draw(victoryScreen, -230, 0)
      g.setScissor()
      rect(0, 0, 1280, 720, BLACK, 1 - (t - 32) / 3)
    else
      local x, y, w = 320, 60, 640
      sheet(classic_ui_letter_sheet, x, y, w, 560)
      set(INK, .9)
      if seal() then centred(eagle, x + w / 2, y + 112) end
      local yy = y + 214
      for p in (winLetterTxt .. '\n'):gmatch('(.-)\n') do
        p = p:match('^%s*(.-)%s*$')
        if p ~= '' then yy = wrapped(p, x + 60, yy, w - 120, T(17), INK, 'left', 1.1) + 14 end
      end
    end
  else
    set(WHITE)
    g.setScissor(0, 0, 1280, 656)
    g.draw(victoryScreen, -230, 0)
    g.setScissor()
    local n = math.floor((t - 38) / 10) + 1
    local e, a = epilogue[n], math.max(0, math.min(1, (8.5 - (t - 38) % 10) / 1.5))
    if t >= 38 and e then
      if e[2] and (found ~= n or war ~= player) then
        found, war = n, player
        tempMVPQuote, tempMVPEyes = '', nil
        _G[e[2]]()
      end
      local s = type(e[1]) == 'function' and e[1]() or _G[e[1]] .. tostring(tempMVPQuote or '')
      local f = fit(s, 960, 28, 14)
      set(WHITE, a)
      g.setFont(f)
      local tall = select(2, f:getWrap(s, 960))
      g.printf(s, 160, 688 - #tall * f:getHeight() / 2, 960, 'center')
      if e[2] and tempMVPEyes then
        face({ eyes = tempMVPEyes, nose = tempMVPNose, mouth = tempMVPMouth, hair = tempMVPHair }, 602, 580, 1)
      end
    elseif t >= 148 then
      -- The author's thanks roll up over the photo.
      local f = F(20)
      local _, tall = f:getWrap(urbness, 520)
      rect(0, 0, 1280, 656, BLACK, .6)
      g.setScissor(0, 0, 1280, 656)
      wrapped(urbness, 380, math.max(330 - #tall * f:getHeight() / 2, 640 - (t - 148) * 30), 520, f, WHITE, 'center')
      g.setScissor()
    end
  end
  word(t < 148 and 'SKIP' or 'BACK', R, 'right', K.low(25), 25, 'menu_back')
end
local function war_lost()
  K.result('THE WAR IS LOST')
  slab(328, TOP, 624, 287)
  picture(header, 340, TOP + 12, 600, 263, true)
  wrapped('No awards are given. The Campaign starts again at the beach.', 240, TOP + 312, 800, F(25), PALE, 'center')
  word('CONTINUE', R, 'right', K.low(28), 28, 'menu_back')
end
local function demo_end()
  K.frame(mnbDemoTitleTxt1, true)
  slab(L, TOP, 460, H)
  picture(demoPic, L + 12, TOP + 12, 436, H - 24, 'grey')
  slab(516, TOP, R - 516, 286)
  wrapped(mnbDemoTxt, 536, TOP + 20, R - 556, K.sized({ mnbDemoTxt }, R - 556, 246, F, 25, 14, 0, 1.1), BLACK, 'left', 1.1)
  local y = TOP + 302
  local on = hit(516, y, R - 516, BOTTOM - y, 'menu_buy')
  slab(516, y, R - 516, BOTTOM - y, on)
  picture(get, 528, y + 12, R - 540, BOTTOM - y - 72, K.on('red_photos') and not on, .5, .28)
  out('GET THE FULL VERSION', 516, BOTTOM - 49, R - 516, F(30), WHITE, 'center')
end

-- ---- difficulty, resets, credits -------------------------------------------------------------------
local function difficulty()
  K.frame('DIFFICULTY', true)
  local scenes = require('includes/modeArt').classic_ui
  for i, m in ipairs({ { 'TRAINING', scenes.training, trainingOnOffTxt, 'trainingOn', player.learning ~= 0 }, { 'WAR', scenes.war, trainingOffOnTxt, 'trainingOff', player.learning == 0 } }) do
    local x, y, w = L + (i - 1) * 608, TOP, 592
    local on = hit(x, y, w, 425, m[4]) or m[5]
    slab(x, y, w, 425, on)
    g.push('all')
    g.setScissor(x + 12, y + 12, 288, 401)
    g.translate(x + 12, y + 12)
    m[2]()
    g.pop()
    set(BLACK)
    g.rectangle('line', x + 12.5, y + 12.5, 287, 400)
    out(m[1], x + 322, y + 20, 250, F(35))
    local yy = y + 80
    for s in (m[3] .. '\n'):gmatch('(.-)\n') do
      s = s:gsub('^[%s%-]+', ''):gsub('[%s%.]+$', '')
      if s ~= '' and s ~= 'War Mode' then yy = wrapped(s .. '.', x + 322, yy, 250, F(20), on and WHITE or BLACK) + 12 end
    end
  end
  if tellLearn == 1 then K.foot(tellLearnTxt .. ' ' .. 10 - player.learningDays, 200, R - 200)
  elseif tellLearn == 2 then K.foot(K.flat(tellLearn2Txt or tellLearnTxt2), 200, R - 200) end
end

-- The game resets at the first click. Here it asks first.
local asking
local resets = {
  { 'RESET CAMPAIGN', 'Back to Omaha Beach. Squad, rank, abilities and Campaign ribbons are lost. Classic and Trench are kept.', 'op_resetCampaing' },
  { 'RESET CLASSIC', 'Classic and Trench start over: rank, records, ribbons, cards and coins. The Campaign is kept.', 'op_resetClassic' },
  { 'RESET BOTH', 'Everything starts over. Only the display, sound and interface settings are kept.', 'op_resetBoth' },
}
local function reset_page()
  K.frame('RESET PROFILES', true)
  for i, r in ipairs(resets) do
    local y = TOP + (i - 1) * 100
    local on = hit(L, y, R - L, 84, nil, { run = function() asking = i end })
    slab(L, y, R - L, 84, on)
    out(r[1], L + 20, y + 24, 300, F(30))
    plain(r[2], L + 330, y + 30, 850, fit(r[2], 846, 20), on and WHITE or BLACK)
  end
end
function K.ask_reset(i) asking = i end
--- The page `behind`, under the question once one is asked.
function K.reset_question(behind)
  if not asking then return behind() end
  local r = resets[asking]
  K.behind(behind)
  K.ask(r[1] .. '?', r[2] .. ' There is no undo.', { 'KEEP IT', nil, { run = function() asking = nil end } },
    { 'RESET', nil, { run = function() asking = nil _G[r[3] .. 'Button']() end } })
end

-- shortcut: the game's credits copied, one entry a line; compare with drawFiles.lua on a game update.
local people = {
  { "Lance", "Tester (Gygax cursed), German voice actor" }, { "Thomas 'Wanderjar' Thielker", "Tester (data miner), Wiki" },
  { "Tyler 'Chow' Basa", "Tester (MNB legend), Wiki" }, { "Alfred Brennan IV", "Tester (cheese lord), Gun sounds" },
  { "Kaz 'Wshfly' Conner", "Tester and voice actor" }, { "Scott 'The Masked Terror' Polhamus", "Tester (Fire and movement), Gun sounds, voice acting" },
  { "Eduardo 'Sayyed Tyrud' Villoch", "Tester, voice acting, editing" }, { "Justice 'Yusti' Clingan", "voice actor (the next Nolan North really)" },
  { "Riccardo 'Stealingold' Strusi", "Tester, Marketing" }, { "Kenny 'Snipper' Wang", "Early build Tester" },
  { "Jose 'LtHunter' Sans", "Tester and top shelf historical research" }, { "Nightshade", "tester..maybe? we keep him around" },
  { "Kuli", "Concept frames for SS and Fallschirmjäger, strike team tester" }, { "Scorch", "strike team tester" },
  { "Théo Lourdin | SombreNuit", "Frenchies' voice!!" }, { "Skaen", "Typo hunter" },
  { "NamNguyenNVN", "strike team tester (inventor of the Garand cheese), historical research" },
  { "Mod team", "Hyyppa, Kacpo, Snarks, Reid, Reinfrenchment, Riderx, Polarfuchs, TheAsianWhoLovesMnBR" },
  { "MNB community", "Thanks to all yall, you absolute legends for sticking with us for almost 12 years." },
  { "Ludovic-xavier 'urb' Leblanc", "Game dev, coding, art and stuff" },
}
local function credits()
  K.frame('CREDITS', true)
  slab(L, TOP, R - L, H)
  local x, y = L + 20, TOP + 22
  for i, c in ipairs(people) do
    if i == 12 then x, y = L + 620, TOP + 20 end
    out(c[1], x, y, 270, fit(c[1], 268, 18))
    y = math.max(y + 24, wrapped(c[2], x + 280, y, 270, F(18), BLACK)) + (i < 12 and 11 or 16)
  end
end

-- ---- memorial ----------------------------------------------------------------------------------------
-- The game's field is five rows of 150 pixels from the top of the screen. Between this page's rules
-- the rows stand closer, so a place in one is worked out from the other: graves, planted poppies,
-- and where a click plants one.
local MX, MY = 82 / 75, 112 / 150
local function here(x, y) return L + (x - 25) * MX, 96 + (y - 25) * MY end
local function there(x, y) return 25 + (x - L) / MX, 25 + (y - 96) / MY end
local function field()
  g.setScissor(0, 77, 1280, 579)
  set(WHITE)
  g.draw(cemetaryBG, 0, 0)
  g.push()
  g.translate(-player.memorialx * MX, 0)
  for _, p in ipairs(memorialPatch or {}) do
    local im = _G[p.name]
    if im then g.draw(im, p.x, p.y, p.rotation, p.scale, p.scale, im:getWidth() / 2, im:getHeight() / 2) end
  end
  local function grave(i) return here(math.floor((i - 1) / 5) * 75 + 25, (i - 1) % 5 * 150 + 25) end
  for i, d in ipairs(player.cimetery) do
    local x, y = grave(i)
    local days = d.dateOfDeath and math.max(0, player.dayz - d.dateOfDeath) or 0
    if days < 26 then
      g.setColor(1, 1, 1, 1 - days * .04)
      g.draw(freshGrave, x, y, 0, .38, .38)
    end
  end
  set(WHITE)
  for _, p in ipairs(player.poppy) do
    local x, y = here(p.x, p.y)
    g.draw(poppy, x, y, p.rot, p.size / 10, p.size / 10)
  end
  for i = 1, #player.cimetery do
    local x, y = grave(i)
    g.draw(cross, x, y, 0, .4, .4)
  end
  g.pop()
  g.setScissor()
  for i = 1, #player.cimetery do
    local x, y = grave(i)
    x = x - player.memorialx * MX
    if x > -80 and x < 1280 and hit(x, y, 74, 44, 'headStone_' .. i) then return player.cimetery[i], x, y end
  end
end
local function lived(d)
  local y = d.yearOfDeath or 1944
  return d.age and y - d.age .. ' - ' .. y or tostring(y)
end
local function fell(d)
  local day = d.dateOfDeath
  return (d.locationOfDeath or '') .. (day and (day == 1 and ', D-Day' or ', D-Day +' .. day) or '')
end
local function count(n, one, many) return n .. ' ' .. (n == 1 and one or many) end
local function memorial()
  local n = #player.cimetery
  K.frame('MEMORIAL', true, count(n, 'man', 'men'))
  local d, x, y = field()
  set(WHITE)
  g.draw(poppy, R - 26, 676)
  plain(player.poppyBank, 940, 673, R - 976, F(25), WHITE, 'right')
  if K.inside(R - 80, 664, 90, 48) then say('Poppies', 'Click on the field to plant one.') end
  if n > 75 then K.foot('A and D to walk along the rows', 300, 680, 'center') end
  if n == 0 then out('No men lost in this campaign', 0, 340, 1280, F(25), WHITE, 'center') end
  if not d then return end
  local w, h = 360, d.letterHome and 134 or 112
  x, y = x + 84, math.min(y, 650 - h)
  if x + w > 1270 then x = x - 94 - w end
  rect(x, y, w, h, SLAB)
  rect(x + 2, y + 2, w - 4, h - 4, BLACK)
  face(d, x + 14, y + 14, 1)
  local name, pale = soldierRankTell(d) .. ' ' .. d.name, { 200, 200, 200 }
  plain(name, x + 104, y + 12, 250, fit(name, 246, 20))
  plain(lived(d), x + 104, y + 38, 250, F(17), pale)
  plain(fell(d), x + 104, y + 60, 250, fit(fell(d), 246, 17), pale)
  plain(count(d.patrols or 0, 'patrol', 'patrols') .. ', ' .. count(#(d.awards or {}), 'award', 'awards'), x + 104, y + 82, 250, F(17), pale)
  if d.letterHome then plain('Read the letter home', x + 14, y + 104, 332, F(17), K.WORD) end
end

-- ---- the letters home ----------------------------------------------------------------------------------
local function print_of(d, x, y)
  rect(x - 5, y - 5, 85, 73, K.PRINT)
  face(d, x, y, 1)
end
--- The officer's letter: the game's own text, typed.
local function letter(d)
  local x, y, w = 320, 87, 640
  sheet(classic_ui_letter_sheet, x, y, w, 560)
  print_of(d, x + 46, y + 30)
  local name = soldierRankTell(d) .. ' ' .. d.name
  local size = 18
  while size > 11 and T(size, true):getWidth(name) > 250 do size = size - 1 end
  plain(name, x + 146, y + 26, 260, T(size, true), INK)
  plain(lived(d), x + 146, y + 50, 260, T(16), INK)
  plain(count(d.patrols or 0, 'patrol', 'patrols') .. ', ' .. count(d.kills or 0, 'kill', 'kills'), x + 146, y + 70, 260, T(16), INK)
  plain(d.locationOfDeath or '', x + 380, y + 28, w - 426, T(16), INK, 'right')
  local day = d.dateOfDeath
  if day and K.own_war() then
    local n, m, year = K.date(day == 1 and 0 or day)
    plain(n .. ' ' .. m .. ' ' .. year, x + 380, y + 50, w - 426, T(16), INK, 'right')
  elseif day then plain(day == 1 and 'D-Day' or 'D-Day +' .. day, x + 380, y + 50, w - 426, T(16), INK, 'right') end
  rect(x + 46, y + 108, w - 92, 1, INK)
  local parts = {}
  for p in (d.letterHome .. '\n\n'):gmatch('(.-)\n\n') do if p:match('%S') then parts[#parts + 1] = p end end
  local f = K.sized(parts, w - 92, 424, T, 18, 8, 9, 1)
  local yy = y + 122
  for _, p in ipairs(parts) do yy = wrapped(p, x + 46, yy, w - 92, f, INK, 'left', 1) + 9 end
end

-- The short form is the War Department's telegram, for the rare man there is nothing to write of:
-- killed within two minutes of his first patrol (the game counts it as it starts), without a hit, an
-- award or a hand lent to anyone. Everyone else gets his officer's letter.
local numbers = { 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT', 'NINE', 'TEN', 'ELEVEN', 'TWELVE', 'THIRTEEN', 'FOURTEEN', 'FIFTEEN', 'SIXTEEN',
  'SEVENTEEN', 'EIGHTEEN', 'NINETEEN', 'TWENTY', 'TWENTY ONE', 'TWENTY TWO', 'TWENTY THREE', 'TWENTY FOUR', 'TWENTY FIVE', 'TWENTY SIX', 'TWENTY SEVEN',
  'TWENTY EIGHT', 'TWENTY NINE', 'THIRTY', 'THIRTY ONE' }
local france = { 'omaha', 'aure', 'hedgerow', 'st%-lo', 'saint', 'vire', 'ttich', 'brest' }
local function country(place)
  place = (place or ''):lower()
  if place:find('ardenne') or place:find('bastogne') then return 'IN BELGIUM' end
  for _, p in ipairs(france) do if place:find(p) then return 'IN FRANCE' end end
  return 'IN GERMANY'
end
function K.short_form(d)
  if not d.dateOfDeath or not K.own_war() then return false end
  local r = d.serviceRecord or {}
  for _, n in ipairs({ d.kills or 0, d.hthKills or 0, #(d.awards or {}), r.rescues or 0, r.healing or 0, r.supportCalls or 0 }) do if n > 0 then return false end end
  -- A recruit's record starts with one hit.
  return (d.patrols or 0) <= 1 and (d.combatTime or 0) < 120 and (d.hits or 0) <= 1
end
local function telegram(d)
  local x, y, w = 310, 166, 660
  sheet(classic_ui_telegram_sheet, x, y, w, 400)
  plain('T E L E G R A M', x, y + 26, w, T(26, true), INK, 'center')
  rect(x + 40, y + 64, w - 80, 2, INK)
  local died = d.dateOfDeath == 1 and 0 or d.dateOfDeath
  local n, m, year = K.date(died + 23)
  plain('GOVT', x + 40, y + 74, 200, T(16), INK)
  plain('WASHINGTON DC', x + 40, y + 74, w - 80, T(16), INK, 'center')
  plain(year .. ' ' .. m:sub(1, 3):upper() .. ' ' .. n, x + 40, y + 74, w - 80, T(16), INK, 'right')
  rect(x + 40, y + 98, w - 80, 1, INK)
  n, m = K.date(died)
  local text = 'THE SECRETARY OF WAR DESIRES ME TO EXPRESS HIS DEEP REGRET THAT YOUR SON ' .. (soldierRankTell(d) .. ' ' .. d.name):upper()
    .. ' WAS KILLED IN ACTION ON ' .. numbers[n] .. ' ' .. m:upper() .. ' ' .. country(d.locationOfDeath)
  -- The words came off a tape in strips and were pasted on.
  local f = T(19, true)
  local _, lines = f:getWrap(text, w - 124)
  local step = math.min(40, 160 / #lines)
  for i, l in ipairs(lines) do
    l = l:gsub('%s+$', '')
    local sx = x + 46 + i * 7 % 5
    rect(sx, y + 122 + (i - 1) * step, f:getWidth(l) + 16, 28, { 222, 214, 186 })
    plain(l, sx + 8, y + 126 + (i - 1) * step, w, f, INK)
  end
  local s = 'THE ADJUTANT GENERAL'
  rect(x + w - 62 - f:getWidth(s), y + 288, f:getWidth(s) + 16, 28, { 222, 214, 186 })
  plain(s, x + w - 54 - f:getWidth(s), y + 292, w, f, INK)
  print_of(d, x + 50, y + 300)
  K.stamp('29TH DIVISION', x + w - 200, y + 340)
end
local function letter_page()
  local d = QM.UI.letter()
  if not d then return false end
  K.frame('LETTER HOME', { run = MemorialView.close })
  if menuPage == 18 then
    K.behind(field)
    rect(0, 77, 1280, 579, BLACK, .62)
  end
  if not QM.UI.draw_part('letter', d, 0, 77, 1280, 579) then
    if K.short_form(d) then telegram(d) else letter(d) end
  end
  if menuPage == 18 or CampaignMemorial.missionCount() > 1 then
    word('PREVIOUS', R - F(25):getWidth('NEXT') - 46, 'right', K.low(25), 25, nil, { run = function() MemorialView.keypressed('left') end })
    word('NEXT', R, 'right', K.low(25), 25, nil, { run = function() MemorialView.keypressed('right') end })
  end
end

-- ---- in the game's place -----------------------------------------------------------------------------------
K.page('won', victory)
K.page('lost', squad_lost)
K.page('demo', demo_end)
K.page('classic_debrief', classic_debrief)
K.page('credits', credits)
K.page('war_won', war_won)
K.page('war_lost', war_lost)
K.page('difficulty', difficulty)
K.page('letter', letter_page)
K.page('reset', function() K.reset_question(reset_page) end, { key = function(key)
  -- Esc answers the question, not the page behind it.
  if asking and key == 'escape' then asking = nil return true end
end })
-- The memorial's rows stand closer than the game's, so a click there is told to the game at the place
-- it has for it. A button (a grave, BACK) is clicked where it is; outside the field nothing else is.
local function planting(x, y)
  if y >= 77 and y <= 656 and not QM.UI.at(x, y) then return there(x, y) end
end
K.page('memorial', function()
  if not CampaignMemorial.available(player) then return false end
  return memorial()
end, { press = planting, release = function(x, y)
  if y >= 77 and y <= 656 and not QM.UI.at(x, y) then return there(x, y) end
  if not QM.UI.at(x, y) then selecting = false return true end
end })
