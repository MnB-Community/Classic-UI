-- Classic UI: True Classic, 0.5.3b's own pages. Places, sizes and colours are that version's; what a
-- button does is 1.0's. The pages 1.0 still draws with 0.5.3b's code are left to it (return false).
-- lua/kit.lua (K.page) decides which of the two looks a page has.
local g = love.graphics
local K = require 'includes/classic_ui_kit'
local WHITE, BLACK, RED, SLAB, F = K.WHITE, K.BLACK, K.RED, K.SLAB, K.F
local set, rect, plain, out, img, hit, inside = K.set, K.rect, K.plain, K.out, K.img, K.hit, K.inside
local PALE, INTEL, GREEN = { 211, 211, 211 }, { 126, 26, 26 }, { 0, 255, 0 }
local inert = { inert = true }
local old = K.classic

-- ---- what every page has -----------------------------------------------------------------------
local tip
--- Words for what the mouse is on: 0.5.3b's one line, or this mod's box.
local function say(text, title, body, rows)
  if K.on('tc_hover') then tip = text or title else K.say(title or text, title and body or '', rows) end
end
local function slab(x, y, w, h) rect(x, y, w, h, SLAB) end
local function edge(x, y, w, h)
  set(BLACK)
  g.setLineWidth(1)
  g.rectangle('line', x, y, w, h)
end
--- A picture as it is, or under 0.5.3b's red.
local function pic(im, x, y, red)
  if not im then return end
  set(red and RED or WHITE)
  g.draw(im, x, y)
end
local function mid(im, x, y, kx, ky)
  if im then g.draw(im, x, y, 0, kx or 1, ky or kx or 1, im:getWidth() / 2, im:getHeight() / 2) end
end
local function face(s, x, y, hair, red)
  set(red and RED or WHITE)
  for _, im in ipairs({ faceBase, _G['face_eyes' .. s.eyes], _G['face_nose' .. s.nose], _G['face_mouth' .. s.mouth] }) do g.draw(im, x, y, 0, 2, 2) end
  g.draw(_G['face_hair' .. s.hair], x + hair, y, 0, 2, 2)
end
local function button(id, x, y, w, h, text, more)
  local on = hit(x, y, w, h, id, more)
  if on and text and text ~= '' then say(text) end
  return on
end
--- A word at the foot of the page.
local function foot(s, x, align, color, id, text, more)
  local w = bigFont:getWidth(s)
  if align == 'right' then x = x - w elseif align == 'center' then x = x - w / 2 end
  out(s, x, 685, w + 4, bigFont, color or RED)
  button(id, x - 4, 684, w + 8, 32, text, more)
end
local function back(more) foot('BACK', 35, 'left', RED, more and more.id or 'menu_back', mouseOverBack, more) end
local function page(title)
  tip = nil
  rect(0, 0, 1280, 720, BLACK)
  set(WHITE)
  g.draw(titlePic, 500, 10)
  set(RED)
  g.setLineWidth(1)
  g.line(25, 160, 1255, 160)
  g.line(25, 675, 1255, 675)
  if title then plain(title, 30, 130, 470, K.fit(title, 466, 25), SLAB) end
end
local function hover_text()
  if not tip then return end
  local x, y = love.mouse.getPosition()
  local s, w = tip, nonoFont:getWidth(tip)
  -- 0.5.3b let a long line run out of the picture.
  x = math.max(10, math.min(x + 20, 1270 - w))
  if w > 1240 then
    local _, lines = nonoFont:getWrap(s, 600)
    s, w = table.concat(lines, '\n'), 600
    x = math.min(love.mouse.getX() + 20, 660)
  end
  out(s, x, math.min(y, 700 - select(2, s:gsub('\n', '')) * nonoFont:getHeight()), w + 10, nonoFont)
end
--- Last of all: the hover text, and the dust that drifts over 0.5.3b's menus.
local function done()
  hover_text()
  set(WHITE)
  if player.bloop == 1 and lazarus == 1 and demTag then g.draw(demTag, 0, 0) end
  set(WHITE, 1 / 255)
  for _, f in ipairs(player.screenFuzz or {}) do
    local im = _G['pebble' .. f.type]
    if im then g.draw(im, f.x, f.y, 0, f.size) end
  end
end
--- A page of 0.5.3b: its name, its title (a text, or what makes it), and what is on it.
local function classic(name, title, draw)
  old[name] = function(...)
    page(type(title) == 'function' and title() or title)
    draw(...)
    done()
  end
end
local function extras() return K.on('tc_extras') end
--- One of the game's buttons that opens on the press, from its own place: the word is that place now.
local function stats_word(place, label)
  if not extras() then return QM.UI.place(place, -500, -500, 1, 1) end
  local w = bigFont:getWidth('CLASSIC STATS')
  QM.UI.place(place, 1240 - w - 4, 684, w + 8, 32)
  foot('CLASSIC STATS', 1240, 'right', RED, label, 'Classic battle records', inert)
end

-- ---- main menu -----------------------------------------------------------------------------------
local menu = MainMenu.classic_ui
local lights = { 0, 0, 0, 0, at = 0 }
local function season()
  if specialEvent == 'Xmas' then
    local now = love.timer.getTime()
    if now - lights.at > 1 then
      lights.at = now
      for i = 1, 4 do if math.random(100) > 75 then lights[i] = 1 - lights[i] end end
    end
    set(WHITE)
    g.draw(santaGib5, 1220, 140, math.rad(45), 1, 1)
    g.draw(img('ui/menuLightsBase.png'))
    for i = 1, 4 do if lights[i] == 1 then g.draw(img('ui/menuLightsBase' .. i .. '.png')) end end
  elseif specialEvent == 'Halloween' then
    pic(img('ui/moonGraveDeco.png'), 900, 75)
    pic(img('ui/moonGraveCornerDeco.png'), 1000, 570)
  end
end
--- A rank or a ribbon just earned rises over the Career photo.
local function promotion()
  if (promoAlpha or 0) <= 0 then return end
  local im
  if ribDisplayNbr ~= 0 then im = _G['rib' .. ribDisplayNbr]
  elseif mnb2RankDisplayNbr ~= 0 then im = _G['command_' .. mnb2RankDisplayNbr]
  else im = _G['playerRank' .. player.lastRankTold] end
  set(WHITE, promoAlpha / 255)
  mid(im, 150, 284 - 10 * math.max(0, promoTimer + 6))
end
local function schedule()
  local n = player.gainz - 1 - player.dayz
  local s = n == 0 and 'on schedule' or (n > 0 and 'ahead by ' or 'behind by ') .. math.abs(n) .. (math.abs(n) == 1 and ' day' or ' days')
  return sectorTell2() .. ', DDAY + ' .. player.dayz .. ', ' .. s
end
local links = {
  { 'DISCORD', 435, 'menu_discord', 'mouseOverDiscord' }, { 'WIKI', 485, 'menu_wiki', 'mouseOverWiki' },
  { 'LATEST NEWS', 535, 'https://store.steampowered.com/news/app/1391530', 'mouseOverNews' },
  { 'VIDEOS', 585, 'https://www.youtube.com/channel/UCsKMyGbbs3P3VPR_m19QeQg', 'mouseOverVids' },
}
classic('main', schedule, function()
  K.first_options()
  -- The arrow keys walk 1.0's list; where they are shows as the mouse would.
  local focus = menu.hover()
  local function tile(label, id, x, y, h, file, px, py, ph, text)
    slab(x, y, 200, h)
    local on = hit(x, y, 200, h, id) or focus == id
    if on then say(text, label, text) end
    pic(type(file) == 'string' and img(file) or file, px, py, not (on and K.on('tc_main_light')))
    edge(px, py, 150, ph)
    out(label, x, y + h - 50, 200, bigFont, WHITE, 'center')
  end
  tile('CAREER', 'menu_career', 50, 185, 220, 'ui/profileIcon1.png', 75, 210, 115, mouseOverCareer)
  -- 1.0 has another photo in this one's file, so 0.5.3b's comes with the mod.
  tile('SQUAD', 'menu_squad', 50, 430, 220, classic_ui_squad_photo, 75, 455, 115, mouseOverSquad)
  tile('CAMPAIGN', 'menu_campaign', 275, 185, 465, 'ui/campaingIcon1.png', 300, 210, 360, mouseOverCampaing)
  tile('CLASSIC', 'menu_classic', 500, 185, 465, 'ui/classicIcon1.png', 525, 210, 360, mouseOverClassic)
  tile('OPTIONS', 'menu_options', 725, 185, 465, 'ui/optionsIcon1.png', 750, 210, 360, mouseOverOptions)
  slab(950, 185, 280, 465)
  pic(img('ui/newsIcon1.png'), 975, 210, true)
  edge(975, 210, 230, 150)
  out('COMMUNITY', 950, 385, 280, bigFont, WHITE, 'center')
  for _, l in ipairs(links) do
    out(l[1], 950, l[2], 280, bigFont, RED, 'center')
    local w, web = bigFont:getWidth(l[1]) + 16, l[3]:find('^https')
    button(not web and l[3] or nil, 1090 - w / 2, l[2], w, 32, _G[l[4]], web and { run = function() love.system.openURL(l[3]) end })
    if focus == l[3] then say(_G[l[4]]) end
  end
  if player.bloop == 1 and lazarus == 1 then foot('GET THE FULL VERSION HERE!', 50, 'left', PALE, 'menu_buy', mouseOverBuy)
  else foot('Quit', 50, 'left', PALE, 'pause_yes', 'Quit the game') end
  local at = 150
  for _, b in ipairs(K.added()) do
    foot(b.label, at, 'left', PALE, nil, nil, { run = b.run })
    at = at + bigFont:getWidth(b.label) + 30
  end
  -- What 0.5.3b did not have, as words beside Quit.
  local x = 1170
  for _, t in ipairs({ { 'Mods', 'menu_mods', 'settings, keys and pages of your mods' }, { 'Trench', 'menu_trench', K.flat(mouseOverTrench) }, { 'Mazocore', 'menu_mazocore', 'one squad, one 400 mile map' } }) do
    foot(t[1], x, 'right', focus == t[2] and WHITE or PALE, t[2], t[3])
    x = x - bigFont:getWidth(t[1]) - 34
  end
  g.setFont(nonoFont)
  set(WHITE, 120 / 255)
  g.print({ { 1, 1, 1 }, 'M', { 94 / 255, 8 / 255, 8 / 255 }, 'N', { 1, 1, 1 }, 'B', { .5, .5, .5 }, ' ' .. tostring(currentVersion) }, 1200, 693)
  local problem = menu.warning()
  if problem then plain(problem, 130, 688, 760, K.fit(problem, 760, 20), { 225, 90, 80 }) end
  promotion()
  season()
end)

classic('first_visit', nil, function()
  pic(header, 340, 225, true)
  out(warningTxt, 0, 175, 1280, biggerFont, WHITE, 'center')
  out(brutalityTips, 25, 503, 1255, bigFont, PALE, 'center')
  out('OK', 25, 680, 1255, bigFont, PALE, 'center')
  button('menu_acknowledge', 600, 676, 105, 40, mouseOverBack)
end)

-- ---- career --------------------------------------------------------------------------------------
local function experience(level, xp, y)
  local from, to = nextLevel(level - 1), nextLevel(level)
  local part = xp < from and 1 or math.max(0, math.min(1, (xp - from) / math.max(1, to - from)))
  if level >= 13 then part = 1 end
  g.setLineWidth(1)
  set(BLACK)
  g.line(75, y, 225, y)
  set(GREEN)
  g.line(75, y, 75 + part * 150, y)
  if inside(75, y - 10, 150, 20) then say(level >= 13 and tostring(math.floor(xp)) or math.floor(xp - from) .. '/' .. to - from) end
end
local grades = { { 'maneuver', 'MANEUVERING', 900 }, { 'aggression', 'AGGRESSIVITY', 988.75 }, { 'exch. of fire', 'EXCHANGE OF FIRE', 1077.5 }, { 'tactics', 'TACTICS', 1166.25 } }
classic('career', 'CAREER PANEL', function()
  slab(50, 185, 200, 465)
  slab(275, 185, 604, 465)
  slab(900, 185, 330, 285)
  local remembers = CampaignMemorial.available(player)
  if remembers then
    slab(900, 495, 330, 50)
    out('MEMORIAL', 900, 505, 330, bigFont, WHITE, 'center')
    button('memorial', 900, 495, 330, 50, memorialTxt)
  end
  for i, a in ipairs(K.grades) do
    local x, d = grades[i][3], grades[i]
    slab(x, 570, 63.75, 80)
    out(d[1], x, 570, 64, daFont, WHITE, 'center')
    out(doAverage(player[a[2]]), x, 590, 64, largeFont, RED, 'center')
    if button(a[4], x, 570, 65, 80) then say(_G[a[4] .. 'Txt'], a[1], _G[a[3]]) end
  end
  face(player, 75, 210, 1)
  -- The ranks and the wings.
  set(WHITE)
  mid(_G['playerRank' .. player.rank], 147, 385)
  mid(_G['command_' .. player.mnb2Rank], 147, 485)
  mid(_G['wings' .. player.wings], 150, 590, .5)
  if inside(75, 355, 150, 60) then say('Campaign rank: ' .. rankTell(player.rank)) end
  if inside(75, 455, 150, 60) then say('Classic rank: ' .. mnb2RankTell(player.mnb2Rank)) end
  experience(player.rank, player.experience, 435)
  experience(player.mnb2Rank, player.mnb2Experience, 535)
  local wings, tries = player.wings, player.paraChallengeCredit
  local ready = wings > 0 or tries > 0
  set(WHITE)
  if tries > 0 and wings <= 0 then mid(attention, 207, 558) end
  local text = ready and _G['paraChallengeTxt' .. wings] .. (wings == 0 and tries or player.paraFight) or paraChallengeTxtNoCred
  if hit(77, 550, 136, 75, 'paraChallenge', not ready and inert or nil) then say(text, 'Airborne challenge', text) end

  out('RIBBONS', 275, 205, 604, bigFont, WHITE, 'center')
  -- Six to a row and ten rows, as there; closer together once there are more than sixty.
  local n, cols, rows = #player.ribs, 6, 10
  while cols * rows < n do if rows < 14 then rows = rows + 1 else cols = cols + 1 end end
  local dx, dy = 576 / cols, math.min(40, 366 / (rows - 1))
  local k = math.min(1, (dx - 3) / rib1:getWidth(), (dy - 3) / rib1:getHeight())
  for i = 1, cols * rows do
    local x, y = 292 + dx / 2 + (i - 1) % cols * dx, 265 + math.floor((i - 1) / cols) * dy
    local id = player.ribs[i]
    local im = id and _G['rib' .. id]
    if im then
      -- The wings among them are larger pictures.
      local ik = math.min(k, (dx - 3) / im:getWidth(), (dy - 3) / im:getHeight())
      set(BLACK)
      for s = -1, 1, 2 do mid(im, x + s, y, ik) mid(im, x, y + s, ik) end
      set(WHITE)
      mid(im, x, y, ik)
      if hit(x - dx / 2 + 4, y - dy / 2 + 2, dx - 8, dy - 4, 'menu_rib', inert) then
        say(K.flat((_G['ribName_' .. id] or '') .. ', ' .. (_G['ribDesc_' .. id] or '')), _G['ribName_' .. id], _G['ribDesc_' .. id])
      end
    else
      set(BLACK, 30 / 255)
      mid(rib1, x, y, k)
    end
  end

  local at = assessDetail or 0
  if at > 0 and grades[at] then
    out(grades[at][2], 900, 205, 330, bigFont, WHITE, 'center')
    plain(_G[K.grades[at][3]], 910, 240, 310, tpFont, BLACK)
    out('<< back', 910, 450, 130, nonoFont)
    button('assessBack', 906, 446, 60, 24, closeAssessTxt)
  else
    out('COMMAND ABILITIES', 900, 205, 330, bigFont, WHITE, 'center')
    for i = 1, 12 do
      local x, y, s = 961 + (i - 1) % 4 * 71, 280 + math.floor((i - 1) / 4) * 71, player.skill[i]
      if s.id > 0 then
        set(WHITE)
        mid(_G['playerSkillIcon' .. s.id], x, y)
        mid(_G['rarity' .. s.rarity], x, y + 20, .7)
        if hit(x - 20, y - 20, 40, 40, 'menu_skill' .. i, inert) then say(_G['skillText_' .. s.id], _G['skillText_' .. s.id], K.ability_text(s.id)) end
      else
        set(BLACK, 30 / 255)
        mid(gunner_skill_1, x, y)
        if skillSpot == i then
          set(WHITE)
          mid(attention, x + 20, y - 20)
          button('menu_skill' .. i, x - 24, y - 30, 54, 54, abilitySelectTxt)
        end
      end
    end
  end
  back()
  if remembers then stats_word(K.records.careerStats, 'careerStats') end
end)

-- ---- choosing a command ability --------------------------------------------------------------------
--- The ability that draws again, over the corner of the page.
local function reroll(id, button_id, text)
  local s, ready = briefingReroll(id)
  if not s then return end
  set(WHITE, ready and 1 or 50 / 255)
  mid(_G['playerSkillIcon' .. id], 1230, 650, .9)
  if ready then button(button_id, 1208, 628, 44, 44, text) end
end
classic('ability', function() return selectTxt end, function()
  local slot = availableSkillSlot()
  for i, s in ipairs(player.skillPick) do
    local x = 182 + (i - 1) * 322
    local cx = x + skillCard:getWidth() / 2
    set(WHITE)
    g.draw(skillCard, x, 250)
    mid(_G['playerSkillIcon' .. s.id], cx, 360, 1.5)
    mid(_G['rarity' .. s.rarity], cx, 250)
    local text = _G['playerSkillText_' .. s.id] or ''
    plain(text, x + 28, 423, 218, K.sized({ text }, 218, 172, F, 18, 12, 0, 1), BLACK)
    set(WHITE)
    mid(okButtonIcon, cx, 620)
    if slot then button('campaignPick' .. i, x, 250, skillCard:getWidth(), 390, abilitySelectTxt) end
  end
  back()
  reroll(12, 'reRollAbilities', reRollAbTxt)
end)

-- ---- squad -----------------------------------------------------------------------------------------
local Squad = require 'includes/squadMenu'
local function rename(i)
  return function()
    MainMenu.activate('squadSelect' .. i)
    MainMenu.activate('squadRename')
  end
end
classic('squad', 'SQUAD PANEL', function()
  local chosen = soldierHighLight
  if not chosen or chosen < 1 or chosen > 6 or not player.deployedTroops[chosen] then chosen = 1 end
  local draft = changeName and changeName ~= 0 and Squad.classic_ui.draft()
  for i = 1, 6 do
    local s = player.deployedTroops[i]
    if s then
      local x, y = 50 + math.floor((i - 1) / 2) * 225, 185 + (i - 1) % 2 * 245
      slab(x, y, 200, 220)
      face(s, x + 25, y + 25, 3, i ~= chosen)
      if s.dead == 1 then g.draw(kiaMask, x + 25, y + 25, 0, 2, 2) end
      button('squadSelect' .. i, x, y, 200, 155, mouseOverSoldier)
      if draft and changeName == i then
        rect(x, y + 155, 200, 50, BLACK)
        local shown = draft .. (love.timer.getTime() % 1 < .65 and '_' or ' ')
        plain(shown, x, y + 170, 200, K.fit(shown, 196, 25), WHITE, 'center')
      else
        out(s.name, x, y + 170, 200, K.fit(s.name, 196, 25), WHITE, 'center')
        button(nil, x, y + 155, 200, 50, mouseOverSoldierName, { run = rename(i) })
      end
    end
  end
  back()
  if draft then foot('Enter keeps the name, Esc the old one', 640, 'center', PALE, nil, nil, inert) end
  local s = player.deployedTroops[chosen]
  if not s then return end
  slab(725, 185, 200, 465)
  out('STATS', 725, 210, 200, bigFont, WHITE, 'center')
  local list = {
    'patrols: ' .. s.patrols, 'cbt time: ' .. secToMin(math.floor(s.combatTime)), 'shots rcvd: ' .. s.shotsRecieved, 'shots fired: ' .. s.shots,
    'hits: ' .. s.hits .. ' (' .. (s.shots > 0 and math.floor(s.hits * 100 / s.shots) or 0) .. '%)', 'kills: ' .. s.kills, 'hth kills: ' .. s.hthKills,
    'longest shot: ' .. math.floor(s.longShot), 'dmg dealt: ' .. math.floor(s.damageDealt), 'dmg received: ' .. math.floor(s.damageRecieved), 'ground: ' .. math.floor(s.totalGround) }
  local line = bigFont:getHeight()
  for i, v in ipairs(list) do plain(' ' .. v, 725, 250 + (i - 1) * line, 210, K.fit(' ' .. v, 198, 25), BLACK) end

  slab(950, 185, 280, 465)
  local gun, spec = s.weapon or {}, s.spec or ''
  local side = _G['side_' .. tostring(gun.tag)]
  local function away()
    out('<<<', 962, 616, 280, bigFont)
    button('menu_gunBack', 956, 612, 60, 34, closeDetailTxt)
  end
  if gunDetail == 1 then
    out(gun.tag or '', 950, 210, 280, K.fit(gun.tag or '', 270, 25), WHITE, 'center')
    set(WHITE)
    mid(side, 1090, 266, 1.3, 1.4)
    local text = _G['weaponText_' .. tostring(gun.tag)] or ''
    out(text, 955, 284, 270, K.sized({ text }, 270, 108, F, 18, 11, 0, 1), WHITE, 'center')
    local rate = gun.action
    if rate == 'auto' and (gun.rofTime or 0) > 0 then rate = math.ceil(60 / gun.rofTime) end
    for i, r in ipairs({ { 'Range:', gun.range }, { 'Damage:', gun.damage }, { 'ROF:', rate }, { 'Bulk:', gun.bulk }, { 'Ammo:', gun.maxAmmo }, { 'Recoil:', gun.recoil }, { 'Jam:', (gun.jam or 0) .. '%' } }) do
      local y = 395 + (i - 1) * gunFont:getHeight()
      out(r[1], 955, y, 200, gunFont)
      out(r[2] or '-', 1155, y, 75, gunFont, RED)
    end
    return away()
  elseif classDetail == 1 then
    local frame = _G['classFrame_' .. spec]
    pic(frame, 975, 210, true)
    out(spec, 975, 325, 225, bigFont, WHITE, 'right')
    local text = _G['specTxt_' .. spec] or ''
    plain(text, 955, 372, 270, K.sized({ text }, 270, 246, F, 18, 12, 0, 1), BLACK)
    return away()
  end
  out('SPECIALITY', 950, 210, 280, bigFont, WHITE, 'center')
  set(WHITE)
  mid(_G['spec_' .. spec], 1090, 283)
  button('menu_classDesc', 1065, 258, 50, 50, spec .. ' ' .. detailTxt2)
  out('PERKS', 950, 331, 280, bigFont, WHITE, 'center')
  set(WHITE)
  drawPerkIcons(s.perks or {}, 998, 404)
  local n = #(s.perks or {})
  for i, p in ipairs(s.perks or {}) do
    local t = K.flat(_G['perkText' .. p])
    if hit(998 + (i - 1) * (n > 1 and 178 / (n - 1) or 0) - 22, 382, n > 5 and 178 / (n - 1) or 40, 40, 'squadPerk' .. i, inert) then say(t, t:match('^[^:]+'), t:match(':%s*(.*)')) end
  end
  out('WEAPON', 950, 450, 280, bigFont, WHITE, 'center')
  set(WHITE)
  mid(side, 1090, 510, 1.3, 1.4)
  if gun.tag then button('menu_gunDesc', 955, 480, 270, 60, gun.tag .. ' ' .. detailTxt) end
  out('AWARDS', 950, 545, 280, bigFont, WHITE, 'center')
  set(WHITE)
  drawAwardIcons(s.awards or {}, 998, 575)
  n = #(s.awards or {})
  for i, a in ipairs(s.awards or {}) do
    local step = n > 1 and 190 / (n - 1) or 0
    if hit(998 + (i - 1) * step - 12, 572, math.min(24, n > 1 and step or 24), 72, 'squadAward' .. i, inert) then
      say(K.flat((a.name or '') .. ', ' .. (_G['awardDesc' .. a.icon] or '')), a.name, _G['awardDesc' .. a.icon])
    end
  end
end)

-- ---- the briefing ------------------------------------------------------------------------------------
local intel = { 'enemy', 'size', 'quality', 'terrain', 'def', 'spec', 'roads', 'length', 'attempt', 'casualty' }
classic('briefing', function() return sectorTell2() end, function()
  local zone = zoneNbrTell()
  slab(50, 185, 200, 465)
  slab(275, 185, 604, 465)
  slab(900, 185, 330, 465)
  pic(_G['briefing_' .. zone], 75, 210, true)
  out('BRIEF', 275, 205, 604, bigFont, WHITE, 'center')
  local text = K.shown(tostring(_G['brief_' .. zone] or ''))
  plain(text, 300, 240, 579, K.sized({ text }, 579, 400, F, 25, 14, 0, 1), BLACK)
  local blind, on = player.bcModBlind > 0 or checkBc(62), nil
  for i = 1, 3 do if inside(925 + (i - 1) * 101.6, 550, 75, 75) then on = blind and 62 or player.bc[i].id end end
  if on then
    local name = blind and 'NO BRIEF' or _G['conditionTitle_' .. on] or ''
    out(name, 900, 205, 330, K.fit(name, 320, 25), WHITE, 'center')
    local about = _G['conditionText_' .. on] or ''
    plain(about, 925, 240, 280, K.sized({ about }, 280, 256, F, 25, 13, 0, 1), BLACK)
  else
    out('INTEL', 900, 205, 330, bigFont, WHITE, 'center')
    for i, key in ipairs(intel) do
      local label, v, y = _G['ui_brief_' .. key] or '', _G['ui_brief_' .. key .. '_desc' .. zone], 240 + (i - 1) * 25
      if key == 'casualty' then v = player.currentCasualty elseif key == 'attempt' then v = player.ui_tries end
      local at = bigFont:getWidth(label)
      plain(label, 925, y, at + 4, bigFont, BLACK)
      plain(v or '', 925 + at, y, 400, K.fit(v or '', 300 - at, 25), INTEL)
    end
  end
  out('BATTLE CONDITIONS', 900, 500, 330, bigFont, WHITE, 'center')
  for i = 1, 3 do
    local x = 925 + (i - 1) * 101.6
    pic(_G['cond' .. (blind and 62 or player.bc[i].id)], x, 550, true)
    edge(x, 550, 75, 75)
    hit(x, 550, 75, 75, 'conditionSelect_' .. i, inert)
  end
  back()
  foot(player.ui_gameStarted == 1 and 'RESUME BATTLE' or "29th LET'S GO!", 1240, 'right', RED, 'menu_go', mouseOverGo)
  if extras() and availableSkillSlot() then foot('CHOOSE ABILITY', 640, 'center', RED, 'campaignChoose', abilitySelectTxt) end
  if player.ui_tries <= 0 or select(2, briefingReroll(10)) then reroll(10, 'reRollBc', reRollBcTxt) end
end)

-- ---- classic -------------------------------------------------------------------------------------------
-- Label, the picture, the button, the hover text and the rank that opens it, in 0.5.3b's order.
local modes = { { 'classic', 1, 1, 1 }, { 'rush', 8, 9, 2 }, { 'trench mode', 7, 8, 1 }, { 'hasty', 2, 2, 4 }, { 'close protection', 3, 3, 5 }, { 'special operation', 4, 4, 6 }, { 'proper planning', 5, 5, 7 }, { 'last stand', 6, 6, 8 } }
classic('classic', function() return mnb2Options end, function()
  local idle, own = player.ui_gameStarted ~= 1, require('includes/classicMenu').classic_ui
  local ranks = {}
  for _, m in ipairs(own.modes) do ranks[m[1]] = m[3] end
  slab(90, 185, 200, 465)
  if specialEvent ~= '' then
    pic(_G['specialEvent_' .. specialEvent], 115, 210, true)
    out('SPECIAL EVENT', 90, 615, 200, bigFont, WHITE, 'center')
    button('specialEventDeploy', 90, 185, 200, 465, _G['specialEventTxt_' .. specialEvent], not (idle and own.events[specialEvent]) and inert or nil)
  end
  for i, m in ipairs(modes) do
    local x, y = 315 + (i - 1) % 4 * 225, 185 + math.floor((i - 1) / 4) * 245
    local trench = m[3] == 8
    local open = trench or player.mnb2Rank >= (ranks[m[3]] or m[4])
    slab(x, y, 200, 220)
    pic(_G['mnb2Sub' .. m[2]], x + 25, y + 25, not open)
    edge(x + 25, y + 25, 150, 150)
    out(m[1], x, y + 185, 200, K.fit(m[1], 196, 25), WHITE, 'center')
    local text = m[3] == 5 and mnb2SubDeploy5aTxt .. (player.mnb2LeftOverTp or 0) .. mnb2SubDeploy5bTxt or _G['mnb2SubDeploy' .. m[3] .. 'Txt']
    -- Trench has a headquarters of its own now, so the button leads there.
    button(trench and 'menu_trench' or 'mnb2SubDeploy' .. m[3], x, y, 200, 220, text, not (trench or open and idle) and inert or nil)
  end
  back()
  stats_word(K.records.classicStats, 'classicStats')
end)

-- ---- options ---------------------------------------------------------------------------------------------
local function setting_text(o, level)
  local id = o[2]
  -- What warns of seizures or of losing a campaign is 1.0's, in full.
  return not o.warning and (level and _G[id .. level .. 'Txt'] or _G[id .. 'Txt'] or _G['op_' .. id .. 'Txt']) or o[4]
end
local function options(live, trouble)
  local rows, columns, names, later, second = K.option_rows(live)
  page(second and 'ADVANCED OPTIONS' or 'OPTIONS')
  local function square(x, y, on)
    if on then rect(x + 1, y + 1, 18, 18, RED) end
    edge(x, y, 20, 20)
  end
  local function row(o, x, y)
    local value, reason, level = K.setting_now(o, live)
    local known = K.known(o[1])
    local label = known == o[1] and names[o[2]] or known:upper()
    slab(x, y, 500, 50)
    out(label, x + 25, y + 10, 400, K.fit(label, o.labels and 310 or 400, 25), reason and { 170, 170, 170 } or WHITE)
    if o.labels then
      for n = 1, #o.labels do
        local sx = x + 450 - (#o.labels - n) * 25
        square(sx, y + 15, n <= level)
        if not reason then button('op_' .. o[2] .. n, sx - 2, y + 8, 25, 34, setting_text(o, n)) end
      end
      if reason and inside(x, y, 500, 50) then say(reason) end
    else
      if o[2] ~= 'training' then square(x + 450, y + 15, value == 1) end
      button('op_' .. o[2], x, y, 500, 50, reason or setting_text(o), reason and inert or nil)
    end
  end
  for c, column in ipairs(columns) do
    local x, y = 50 + (c - 1) * 525, 185
    local function link(label, id, text, run, color)
      slab(x, y, 500, 50)
      out(label, x + 25, y + 10, 400, bigFont, color)
      button(id, x, y, 500, 50, text, run and { run = run })
      y = y + 75
    end
    for _, id in ipairs(column) do
      if rows[id] then
        row(rows[id], x, y)
        y = y + 75
      elseif id == 'MORE' then link('MORE OPTIONS', nil, moreOptionTxt, function() K.more_options(true) end)
      elseif id == 'CREDITS' and not live then link('CREDITS', 'op_credit', creditTxt)
      elseif id == 'RESET' and not live then link('RESET OPTIONS', 'op_reset', resetTxt, nil, RED) end
    end
    if second and c == 2 then for _, id in ipairs(later) do row(rows[id], x, y) y = y + 75 end end
  end
  if second then back({ run = function() K.more_options(false) end }) else back(live and { id = 'pause_back' } or nil) end
  if live then
    foot('RESUME', 1240, 'right', RED, 'pause_return', pause_resumeTxt)
    if trouble then
      plain(trouble, 300, 640, 680, K.fit(trouble, 680, 17), { 225, 90, 80 }, 'center')
      foot('RESUME WITHOUT SAVING', 640, 'center', RED, 'pause_unsaved')
    end
  end
  done()
end
old.options = function() options() end

-- ---- pause -------------------------------------------------------------------------------------------------
local Pause = require 'includes/pauseMenu'
--- White words with a hard edge and a shadow far below them.
local function cry(s, y, f, id, text)
  g.setFont(f)
  g.setColor(0, 0, 0, 50 / 255)
  g.printf(s, 25, y + 25, 1280, 'center')
  out(s, 0, y, 1280, f, WHITE, 'center')
  local w = f:getWidth(s)
  if id then button(id, 640 - w / 2 - 8, y - 4, w + 16, f:getHeight() + 8, text) end
end
old.pause = function()
  K.first_options()
  tip = nil
  set(WHITE, 150 / 255)
  g.draw(redScreen, 0, 0)
  cry(pauseTxt, 260, hugeFont)
  if quitConfirm == 1 then
    cry(quitConfirmTxt, 420, bigFont)
    cry('yes', 480, bigFont, 'pause_yes', "It's ok. Take a knee, hydrate and come back.")
    cry('no', 540, bigFont, 'pause_no', "That's what I thought..")
  else
    cry(optionTxt, 420, bigFont, 'pause_settings', 'game settings, without leaving the battle')
    cry(resumeTxt, 475, bigFont, 'pause_resume', pause_resumeTxt)
    cry(keyMapTxt, 530, bigFont, 'pause_keyboard', pause_keyboardTxt)
    cry('Main menu', 585, bigFont, 'pause_option', 'saves the game and leaves the battle')
    cry(quitTxt, 640, bigFont, 'pause_quit', pause_quitTxt)
  end
  local _, trouble = Pause.classic_ui.state()
  if trouble then plain(trouble, 300, 392, 680, K.fit(trouble, 680, 17), { 225, 90, 80 }, 'center') end
  hover_text()
end
old.pause_options = function()
  local _, trouble, _, training = Pause.classic_ui.state()
  if training then K.behind(options, Pause.classic_ui.mode(), trouble) return K.train_question() end
  options(Pause.classic_ui.mode(), trouble)
end

-- ---- resets: 0.5.3b's bars, this mod's question -------------------------------------------------------------
local function reset()
  page('RESET PROFILES')
  for i, r in ipairs({ { 'RESET CAMPAIGN', resetCampaignTxt }, { 'RESET CLASSIC', resetClassicTxt }, { 'RESET BOTH', resetBothTxt } }) do
    local y = 185 + (i - 1) * 75
    slab(50, y, 500, 50)
    out(r[1], 75, y + 10, 400, bigFont)
    button(nil, 50, y, 500, 50, r[2], { run = function() K.ask_reset(i) end })
  end
  back()
  done()
end
old.reset = function() K.reset_question(reset) end

-- ---- what 1.0 still draws with 0.5.3b's code ------------------------------------------------------------------
for _, name in ipairs({ 'won', 'lost', 'classic_debrief', 'credits', 'war_won', 'war_lost', 'demo', 'memorial' }) do
  old[name] = function()
    K.lines_home(name == 'classic_debrief' and 'classic' or name)
    -- QuarterMaster's place for mods' lines is on the headline there.
    if name == 'won' and QM.Debrief and QM.Debrief.PLACE then QM.Debrief.PLACE.won = { 667, 17, 'nonoFont', 760, 480, whole = true } end
    return false
  end
end

classic('difficulty', nil, function()
  plain(trainingTxt, 30, 130, 470, bigFont)
  local war = player.learning == 0
  for i, m in ipairs({ { 'training mode', war and 'trainingFaceOff' or 'trainingFace', 'trainingOn', trainingOnOffTxt }, { 'war mode', war and 'warFace' or 'warFaceOff', 'trainingOff', trainingOffOnTxt } }) do
    local x = 350 + (i - 1) * 325
    slab(x, 185, 300, 465)
    pic(img('ui/' .. m[2] .. '.png'), x + 25, 210)
    out(m[1], x, 615, 300, bigFont, RED, 'center')
    button(m[3], x, 185, 300, 465, m[4])
  end
  local told = tellLearn == 1 and tellLearnTxt .. 10 - player.learningDays or tellLearn == 2 and (tellLearn2Txt or tellLearnTxt2)
  if told then out(told, 190, 680, 785, bigFont, RED, 'center') end
  back()
end)

-- A grave's text beside the mouse. The rest of the field is the game's.
local epitaph, field = MemorialView.epitaph, MemorialView.draw
function MemorialView.epitaph(id)
  local d = player.cimetery[id]
  if not d or not K.old('memorial') or not CampaignMemorial.available(player) then return epitaph(id) end
  local x, y = love.mouse.getPosition()
  local lines = { soldierRankTell(d) .. ' ' .. d.name, d.age and (d.yearOfDeath or 1944) - d.age .. ' - ' .. (d.yearOfDeath or 1944) or tostring(d.yearOfDeath or 1944),
    d.dateOfDeath == 1 and 'killed on DDAY during landing operations' or 'killed at ' .. (d.locationOfDeath or '') .. (d.dateOfDeath and ' on DDAY +' .. d.dateOfDeath or ''),
    'He took part of ' .. (d.patrols or 0) .. ' patrols and received ' .. #(d.awards or {}) .. ' decorations' }
  if d.letterHome then lines[5] = 'click to read the letter home' end
  local wide = 0
  for _, l in ipairs(lines) do wide = math.max(wide, nonoFont:getWidth(l)) end
  x, y = math.min(x + 20, 1270 - 70 - wide), math.min(y, 590)
  g.push('all')
  set({ 56, 56, 56 }, 56 / 255)
  g.rectangle('fill', x, y, 125, 110)
  set(WHITE)
  for _, im in ipairs({ faceBaseMemorial, _G['face_eyes' .. d.eyes], _G['face_nose' .. d.nose], _G['face_hair' .. d.hair], _G['face_mouth' .. d.mouth] }) do g.draw(im, x + 5, y + 25, 0, .8, .8) end
  mid(_G['rank_' .. tostring(d.rank)], x + 20, y + 90, .9)
  mid(_G['spec_' .. (d.spec or '')], x + 50, y + 92, .5)
  for i, l in ipairs(lines) do out(l, x + 70, y + 5 + i * 20, wide + 10, nonoFont) end
  g.pop()
end
function MemorialView.draw(id, ...)
  if MemorialView.reading() or not K.old('memorial') or not CampaignMemorial.available(player) then return field(id, ...) end
  if id ~= -99 then MemorialView.epitaph(id) end
end
-- 1.0's button to Classic's records on the report, as a word like the others.
local Records = require 'includes/recordsUI'
local records_button = Records.drawDebriefButton
function Records.drawDebriefButton(...)
  if player.gameState == 0 or menuPage ~= 10 or not K.old('classic_debrief') then return records_button(...) end
  g.push('all')
  g.origin()
  g.setScissor()
  local place, w = Records.classic_ui.debriefButton, bigFont:getWidth('CLASSIC STATS')
  if extras() then
    QM.UI.place(place, 1240 - w - 4, 684, w + 8, 32)
    out('CLASSIC STATS', 1240 - w, 685, w + 4, bigFont, RED)
  else QM.UI.place(place, -500, -500, 1, 1) end
  g.pop()
end

-- ---- the Trench report ------------------------------------------------------------------------------------------
local Cards, Debrief = require 'includes/trenchCards', require 'includes/trenchDebrief'
local report = Debrief.classic_ui
local CREAM, SAND, BLOOD = { 228, 213, 183 }, { 217, 185, 155 }, { 76, 0, 0 }
local function portrait(x, s, base)
  set(WHITE)
  local ox, oy = faceBase:getWidth() / 2, faceBase:getHeight() / 2
  for _, im in ipairs({ base, _G['face_eyes' .. s.eyes], _G['face_nose' .. s.nose], _G['face_hair' .. s.hair], _G['face_mouth' .. s.mouth] }) do g.draw(im, x, 100, 0, 1.5, 1.5, ox, oy) end
end
--- A unit as a round icon; `on` lifts it.
local function unit(c, x, y, k)
  set(WHITE)
  if K.trench.live(c) then Cards.drawIcon(c, x, y, k or 1) else mid(noSkill, x, y, k or 1) end
end
old.trench_debrief = function()
  tip = nil
  local view, lost, chosen, t = report.report(), player.mnb2Miss >= 10, Cards.selection(player), box1Timer
  local at = K.trench.at
  set(WHITE)
  g.draw(trench_bg, 0, 0)
  set(WHITE, 90 / 255)
  g.draw(clouds, cloudX, -280)
  out('Allied commander', 10, 10, 300, bigFont)
  out('Axis commander', 870, 10, 400, bigFont, WHITE, 'right')
  out(playerName or getUserName(), 10, 165, 400, bigFont)
  out(player.germCommanderName, 870, 165, 400, bigFont, WHITE, 'right')
  portrait(70, player, faceBase)
  portrait(1210, { eyes = player.germCommanderEyes, nose = player.germCommanderNose, hair = player.germCommanderHair, mouth = player.germCommanderMouth }, faceBase2)
  set(WHITE)
  if _G['trenchRank' .. math.min(16, player.trenchModeRank)] then g.draw(_G['trenchRank' .. math.min(16, player.trenchModeRank)], 20, 210) end
  out('Trench Warfare', 0, 20, 1280, largeFont, BLOOD, 'center')
  local function score(n, name, us, them, y)
    if t < n then return end
    out(name, 0, y, 1280, largeFont, CREAM, 'center')
    out(us, 300, y, 150, largeFont, SAND, 'right')
    out(them, 840, y, 150, largeFont, SAND)
  end
  score(1, 'deployement', player.trenchModeDeploy, player.trenchEnemyDeploy, 70)
  score(2, 'kills', player.currentKills, player.trenchAxisKills, 130)
  score(3, 'control', player.trenchPlayerControl, player.trenchEnemyControl, 180)
  if t >= 4 then out('win streak: ' .. player.trenchModeStrike .. '(+ ' .. winStrikeReward(player.trenchModeStrike) .. ')', 0, 230, 1280, largeFont, CREAM, 'center') end
  if t >= 5 then out('total XP:' .. player.trenchModeXPGain, 0, 280, 1280, largeFont, CREAM, 'center') end

  local shown -- the card of what the mouse is on
  local function answer(s, y, x0, y0) -- one of 1.0's buttons, under the units
    local w = bigFont:getWidth(s)
    local on = hit(640 - w / 2 - 10, y - 3, w + 20, 36, nil, at(x0, y0))
    out(s, 0, y, 1280, bigFont, on and WHITE or CREAM, 'center')
  end
  if chosen then
    local slot = chosen.slotIndex
    local mine = slot and player.trenchSkill[slot]
    out(slot and 'Swap it for this one?' or 'Which of yours for it?', 0, 320, 1280, largeFont, BLOOD, 'center')
    K.trench.card(chosen.offer, 180, 300, false, 1)
    if K.trench.live(mine) then K.trench.card(mine, 1100, 300, false, 1) end
    if slot then answer('EQUIP IN SLOT ' .. slot, 420, 1018, 318) else out('pick one of the units below', 0, 420, 1280, bigFont, CREAM, 'center') end
    answer('KEEP IN BOOK', 470, 1018, 379)
    answer('BACK TO THE UNITS', 520, 1018, 435)
    if Cards.saveError then out(Cards.saveError, 0, 570, 1280, tpFont, { 225, 90, 80 }, 'center') end
  elseif report.pending() then
    if t >= 7 then out('Ground Taken!! pick a unit', 0, 320, 1280, largeFont, BLOOD, 'center') end
    local n = #player.abilityShop
    for i, c in ipairs(player.abilityShop) do
      local x = 640 + (i - (n + 1) / 2) * 56
      -- The game shows five to a page; a unit further on turns to its page first.
      local which = math.floor((i - 1) / 5) + 1
      local on_page = math.min(5, n - (which - 1) * 5)
      if t < 7 then on_page = math.min(5, report.regularChoices() + winStrikeReward(player.trenchModeStrike) - (which - 1) * 5) end
      local more = at(818 + ((i - 1) % 5 + 1 - (on_page + 1) / 2) * 166, 338)
      more.turn = function() report.report().page = which end
      local on = hit(x - 26, 389, 52, 52, nil, more)
      unit(c, x, 415, on and 1.15 or 1)
      if on then shown = c end
    end
    if t < 7 then foot('SKIP', 1240, 'right', RED, nil, nil, at(1154, 163)) end
  elseif t >= 7 or view.lost or view.claimed then
    local card, head = view.lost or view.claimed, nil
    if lost then head = card and 'Ground Lost!! ' .. K.trench.title(card) .. ' is gone' or 'Ground Lost!!'
    else head = view.slot and K.trench.title(card) .. ' holds slot ' .. view.slot or card and K.trench.title(card) .. ' is in the book' or nil end
    if head then out(head, 0, 320, 1280, K.fit(head, 1200, 50), BLOOD, 'center') end
    out(_G['trenchTip' .. (player.trenchModeRank == 1 and 1 or player.trenchTipNbr or 1)] or '', 300, 380, 700, gunFont, SAND)
    foot('BACK', 35, 'left', RED, nil, mouseOverBack, at(907, 408))
    local D = QM and QM.Debrief
    if D and D.PLACE and __qm_debrief_draw then
      D.PLACE.trench = { 520, 24, 'cardFont', 300, 700, whole = true }
      set(WHITE)
      __qm_debrief_draw('trench')
    end
  elseif t < 7 then foot('SKIP', 1240, 'right', RED, nil, nil, at(1154, 163)) end

  -- Your units, the first at the right as in battle.
  for i = 1, 12 do
    local x, c = 965 - i * 50, player.trenchSkill[i]
    local on = hit(x - 25, 624, 50, 52, nil, at(438 + (12 - i) * 69, 634))
    unit(c, x, 650, (on and chosen or chosen and chosen.slotIndex == i) and 1.15 or 1)
    if on and K.trench.live(c) then shown = c end
  end
  if shown and not chosen then K.trench.card(shown, 1120, 260, false, 1) end
  if (player.ui_squadLostFade or 0) > 0 then
    set(WHITE, player.ui_squadLostFade / 255)
    g.draw(blackScreen)
  end
  hover_text()
end

-- ---- in battle ------------------------------------------------------------------------------------------------------
-- The bar of a Trench battle: round icons, without slots and TP.
local tray = Cards.drawTray
function Cards.drawTray(profile, ...)
  if not K.old('trench_battle') then return tray(profile, ...) end
  local spare = Cards.reserveFor(profile)
  g.push('all')
  g.translate(profile.screenx, 0)
  for i = 1, spare and Cards.reserveSlot or 12 do unit(i == Cards.reserveSlot and spare or profile.trenchSkill[i], 1160 - i * 50, 690, .9) end
  g.pop()
end

local Landing = require 'includes/landingSequence'
local briefing = Landing.briefing
function Landing.briefing(phase, ...)
  if not K.old('landing') or not (phase > 0 or phase == -1) then return briefing(phase, ...) end
  g.push('all')
  if phase > 0 then
    rect(0, 0, 1280, 720, BLACK)
    plain('June 6, 1944', 0, 250, 1280, hugeFont, WHITE, 'center')
    plain('Company C, 116th Regiment, 29th div', 0, 400, 1280, largeFont, WHITE, 'center')
    plain(sectorTell2() .. ', ' .. progressTell(), 1070, 5, 200, daFont, WHITE, 'right')
    plain('attempt: ' .. player.ui_tries, 1070, 15, 200, daFont, WHITE, 'right')
  else out('Welcome to Mud and Blood', 0, 135, 1280, largeFont, WHITE, 'center') end
  g.pop()
end

-- ---- start-up -----------------------------------------------------------------------------------------------------------
-- URB's crest, 120 of 255 bright after five and a half seconds, with the music from the start.
local Intro = require 'includes/menuIntro'
local begin, update, draw, skip = Intro.begin, Intro.update, Intro.draw, Intro.skip
local crest, leaving
function Intro.begin(...)
  if not K.old('startup') then return begin(...) end
  crest, leaving = 0, nil
  -- The jingle starts only with the music on.
  local music = player.option_music
  player.option_music = 0
  local ok, err = pcall(begin, ...)
  player.option_music = music
  if not ok then error(err, 0) end
  if music == 1 then mnbMusic:play() end
end
function Intro.skip(...)
  if crest and not leaving then leaving = crest end
  return skip(...)
end
function Intro.update(dt, ...)
  update(dt, ...)
  if not crest then return end
  crest = crest + dt
  -- 1.0 brings its theme in slowly once the menu is there. Here it is playing already.
  if player.option_music == 1 then mnbMusic:setVolume(1) end
  if menuPage ~= 0 and crest > (leaving or 6) + 6 then crest = nil end
end
function Intro.draw(...)
  if not crest then return draw(...) end
  g.push('all')
  g.origin()
  g.setScissor()
  g.clear(0, 0, 0, 1)
  local fade = math.min(120, crest * 21.5)
  if leaving then fade = math.min(120, leaving * 21.5) * math.max(0, 1 - (crest - leaving) / .26) end
  set(WHITE, fade / 255)
  mid(img('ui/urbLogo.png'), 620, 390, .6)
  if fade >= 30 then
    g.setFont(nonoFont)
    g.print('URB and the MNB community presents', 500, 490)
  end
  g.pop()
end

-- 0.5.3b's buttons sounded like a rifle being handled.
local load = MainMenu.load
function MainMenu.load(...)
  load(...)
  local sounds = MainMenu.classic_ui.sounds()
  for name, own in pairs(sounds or {}) do
    sounds[name] = setmetatable({
      stop = function() own:stop() end,
      play = function()
        if not (K.on('true_classic') and K.on('tc_sounds')) then return own:play() end
        if name ~= 'Hover' then _G['weaponInspect' .. math.random(5)]:clone():play() end
      end,
    }, { __index = function(_, k) return function(_, ...) return own[k](own, ...) end end })
  end
end

-- ---- its options --------------------------------------------------------------------------------------------------------
ClassicUI = ClassicUI or {}
--- Ticks every page; if all are ticked, unticks them.
function ClassicUI.all_pages()
  local mod, list, all = 'classic_ui', {}, true
  for _, o in ipairs(QM.Menu.optionsByMod[mod].options) do
    if (o.submenu == 'tc_menus' or o.submenu == 'tc_after' or o.submenu == 'tc_battle') and not o.show_if then
      list[#list + 1] = o
      all = all and K.on(o.id)
    end
  end
  for _, o in ipairs(list) do QM.Menu.setOptionValue(mod, o, not all) end
end
