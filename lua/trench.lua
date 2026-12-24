-- Classic UI: Trench. The cards are the game's own drawing, and so is everything a click does: a
-- button here knows where the game's page has it (`at`), and the click is passed on to that place.
local g = love.graphics
local K = require 'includes/classic_ui_kit'
local UI = require 'includes/trenchUI'
local BLACK, SLAB, WHITE, RED, GREY = K.BLACK, K.SLAB, K.WHITE, K.RED, K.GREY
local L, R, TOP, BOTTOM, GAP, F = K.L, K.R, K.TOP, K.BOTTOM, K.GAP, K.F
local set, rect, plain, out, fit, wrapped = K.set, K.rect, K.plain, K.out, K.fit, K.wrapped
local centred, picture, bar, row, face = K.centred, K.picture, K.bar, K.row, K.face
local inside, hit, word, slab, say = K.inside, K.hit, K.word, K.slab, K.say
local H = BOTTOM - TOP
local Cards, Deck, Economy = require 'includes/trenchCards', require 'includes/trenchDeck', require 'includes/trenchEconomy'
local Menu, Editor, Supply, Debrief, Payout = require 'includes/trenchMenu', require 'includes/trenchLoadout', require 'includes/trenchSupply', require 'includes/trenchDebrief', require 'includes/trenchPayout'
local own, desk, shop, report = Menu.classic_ui, Editor.classic_ui, Supply.classic_ui, Debrief.classic_ui

local NOWHERE = { -500, -500 }
local function at(x, y) return { at = { x, y } } end
local function live(c) return c and c.type ~= 'nothing' end
local function title(c) return Cards.describe(c).title end
local function plural(n, one) return n .. ' ' .. one .. (n == 1 and '' or 's') end
local function coins(n, x, y, size) -- its right end at x
  local f = F(size)
  local w = f:getWidth(tostring(n))
  out(n, x - w - 2, y, w + 4, f, WHITE)
  UI.coin(x - w - size * .75, y + f:getHeight() / 2, size * .46)
end
--- A card (or without one its back), `k` times its size; `on` puts a white edge round it.
local function card(c, cx, y, on, k)
  k = k or 1
  if on then rect(cx - 75 * k - 3, y - 3, 150 * k + 6, 250 * k + 6, WHITE) end
  g.push()
  g.translate(cx, y)
  g.scale(k)
  if c then Cards.drawCard(c, 0, 0) else UI.cardBack(0, 0) end
  g.pop()
end
--- One of the deck's twelve places as the battle bar shows it: a round holder, the TP under it, or its
--- number while it is empty.
local function holder(i, x, y, lit)
  local c = player.trenchSkill[i]
  if lit then rect(x - 28, y - 29, 56, 80, RED) end
  if live(c) then
    Cards.drawIcon(c, x, y, 1)
    out(Cards.cost(c) .. ' TP', x - 32, y + 27, 64, F(17), WHITE, 'center')
  else
    g.setColor(0, 0, 0, .16)
    g.circle('fill', x, y, 23)
    plain(i, x - 23, y - 11, 46, F(17), { 84, 84, 84 }, 'center')
  end
end

local COINS = { 868, 45 }
local TITLE = 'TRENCH'
local function frame(page)
  K.frame(TITLE, { run = own.back })
  local more = {}
  -- Dropping a card on the book's tab stores it, as on the game's.
  for i, p in ipairs({ Menu.page, Menu.deckPage, Menu.bookPage, Menu.supplyPage }) do
    more[i] = { run = function() own.go(p) end, at = p == Menu.bookPage and { 750, 30 } or NOWHERE }
  end
  K.tabs(TITLE, { 'HEADQUARTERS', 'BATTLE DECK ' .. numberOfCardsInHand() .. '/12', 'CARD BOOK ' .. #player.trenchBook, 'SUPPLY' }, page, more)
  Payout.classic_ui.place(COINS[1] - 40, COINS[2])
  coins(player.trenchCoins, COINS[1], K.head(25), 25)
end
local function rank(x, y, w)
  local r = math.min(16, player.trenchModeRank)
  local xp, goal = player.trenchModeXP, UI.rankGoal(r)
  local badge = _G['trenchRank' .. r]
  if badge then set(WHITE) centred(badge, x + w - 66, y + 30) end
  out(UI.rankName(r), x + 20, y + 16, w - 130, fit(UI.rankName(r), w - 140, 25))
  bar(x + 20, y + 58, w - 40, 12, r >= 16 and 1 or xp / goal)
  row('XP', r >= 16 and xp or xp .. ' of ' .. goal, x + 20, y + 78, w - 40, 18)
end

-- ---- headquarters --------------------------------------------------------------------------------
local function battle_pay(x, w)
  local y = TOP + 170
  slab(x, y, w, BOTTOM - y)
  K.title('BATTLE PAY', x, y, w)
  local pay = player.ui_gameStarted == 1 and player.trenchPay
  local list = {}
  for flag = 3, 5 do
    local target = Economy.targets[flag]
    local time = UI.clock(target.seconds)
    local taken, left = pay and pay.captures and pay.captures[flag], pay and Economy.timeLeft(pay, flag, player.missionTime)
    local status
    if taken then status = taken.coins > 0 and 'earned' or 'missed' elseif left then status = left < 0 and 'missed' or UI.clock(left) .. ' left' end
    list[#list + 1] = { 'Trench ' .. flag, status or (flag == 3 and 'within ' .. time or 'within ' .. time .. ' of trench ' .. flag - 1), target.coins,
      flag == 3 and 'Take trench 3 within ' .. time .. ' of the start. Its capture starts the trench 4 clock.'
        or 'Take trench ' .. flag .. ' within ' .. time .. ' of first taking trench ' .. flag - 1 .. '. Recaptures never reset the clock.', status == 'missed' }
  end
  list[4] = { 'Victory', '10 men across', Economy.winPay, 'Get ten men across the enemy line first. Retreat forfeits pending coins.' }
  local need, limits = Economy.lossRatio .. ' kills per loss', Economy.deployLimit .. ' men, ' .. Economy.paceLimit .. ' in ' .. Economy.paceSeconds .. ' s'
  local missed
  if pay and not own.resultPending() then
    local fine, short = Economy.lowLossStatus(player)
    need = fine and 'met, if you win' or plural(short, 'more kill')
    local force = Economy.smallForceStatus(player)
    missed = force == 'pace' or force == 'total'
  end
  list[5] = { 'Low losses', need, Economy.lowLossPay, 'Win with at least ' .. Economy.lossRatio .. ' kills and no more than one loss per ' .. Economy.lossRatio .. ' kills.' }
  list[6] = { 'Small force', missed and 'missed' or limits, Economy.smallForcePay, 'Win with ' .. Economy.deployMinimum .. ' to ' .. Economy.deployLimit .. ' deployed and at most '
    .. Economy.paceLimit .. ' in any ' .. Economy.paceSeconds .. ' seconds. Soldiers count as 1, vehicles and guns as ' .. Economy.vehiclePoints .. '.', missed }
  for i, p in ipairs(list) do
    local yy = y + 54 + (i - 1) * 53
    out(p[1], x + 20, yy, 200, F(20), p[5] and { 170, 170, 170 } or WHITE)
    plain(p[2], x + 20, yy + 24, 280, F(17), BLACK)
    coins(p[3], x + w - 20, yy + 6, 25)
    if inside(x, yy - 4, w, 52) then say(p[1], p[4]) end
  end
end
local function headquarters()
  frame(1)
  local week, o = Deck.week(), player.trenchOpponent
  if not o or o.week ~= week and player.ui_gameStarted == 0 and not own.locked() then o = Deck.ensure(player, week) end
  Menu.intel = false
  local w = 786
  slab(L, TOP, w, 236)
  picture(trench_bg, L + 12, TOP + 12, 380, 212, false, .5, .55)
  wrapped('Get 10 men across the enemy line first.', L + 416, TOP + 42, 350, F(30))
  wrapped('Take trench 5, then order a breakthrough. Spend TP to play cards. Hover over a trench to issue orders.', L + 416, TOP + 130, 346, F(20), BLACK)
  local y = TOP + 252
  slab(L, y, w, BOTTOM - y)
  local doctrine = Deck.doctrines[o.doctrine]
  face({ base = faceBase2, eyes = o.eyes, nose = o.nose, mouth = o.mouth, hair = o.hair }, L + 20, y + 20, 2)
  out(o.name, L + 8, y + 154, 174, fit(o.name, 170, 22), WHITE, 'center')
  local yy = wrapped(doctrine.unit, L + 12, y + 186, 166, F(17), BLACK, 'center', 1)
  plain(doctrine.name, L + 12, yy + 8, 166, F(17), BLACK, 'center')
  local seen = 0
  for _, k in ipairs(o.deck) do if o.seen[k] then seen = seen + 1 end end
  out('ENEMY DECK', L + 200, y + 10, 300, F(25))
  plain(seen .. ' of ' .. #o.deck .. ' spotted', L + 200, y + 15, w - 220, F(20), BLACK, 'right')
  for i, k in ipairs(o.deck) do
    local x, ry = L + 200 + (i - 1) % 2 * 288, y + 56 + math.floor((i - 1) / 2) * 38
    rect(x, ry, 278, 32, BLACK, .16)
    if o.seen[k] then
      local c = Deck.cards[k]
      out(c.name, x + 10, ry + 5, 200, fit(c.name, 196, 18))
      plain(c.cost .. ' TP', x, ry + 5, 268, F(18), BLACK, 'right')
    end
  end
  if inside(L + 200, y, w - 200, BOTTOM - y) then
    say('Enemy deck', 'Spot troops and support calls to identify cards. ' .. (o.week == week and 'New commander on Friday at noon.' or 'New commander next battle.'))
  end
  local x
  x, w = 842, R - 842
  slab(x, TOP, w, 154)
  rank(x, TOP, w)
  row('Win streak', player.trenchModeStrike, x + 20, TOP + 116, w - 40, 20)
  battle_pay(x, w)
  local start = own.locked() and 'CONTINUE TO DEBRIEF' or player.ui_gameStarted == 1 and 'RESUME BATTLE' or 'START BATTLE'
  local _, left = word(start, R, 'right', K.low(28), 28, nil, { run = Menu.start })
  if own.canAbandon() then word('ABANDON STREAK', left - 22, 'right', K.low(25), 25, nil, { run = Menu.abandon }) end
  K.foot(nil, 130, left - 400, 'left')
end
local function home()
  if not Menu.confirmAbandon then return headquarters() end
  K.behind(headquarters)
  K.ask('ABANDON THE STREAK?', own.abandonCostsCard() and 'Lose one equipped card and all pending coins. Your streak ends.' or 'Your streak ends. You keep every card.',
    { 'KEEP IT', nil, { run = function() Menu.confirmAbandon = false end } }, { 'ABANDON', nil, { run = Menu.abandon } })
end

-- ---- the deck and the book ---------------------------------------------------------------------------
local presses -- where a card was taken up, and whether it has been dragged since
local function dragging()
  if not presses then return false end
  local x, y = love.mouse.getPosition()
  presses.moved = presses.moved or (x - presses.x) ^ 2 + (y - presses.y) ^ 2 > 36
  return presses.moved
end
local names = { type = 'TYPE', cost = 'TP COST', name = 'NAME', new = 'NEWEST', rarity = 'RARITY' }
local function same(a, b) return a and b and a.reserve == b.reserve and a.index == b.index end
--- What the game's page would say of the card taken and the place under the mouse.
local function advice(source, hot)
  local name = title(source.card)
  if hot and not same(source, hot) and not (source.reserve and hot.reserve) then
    if live(hot.card) then
      local other = title(hot.card)
      if source.reserve or hot.reserve then
        local more = Cards.cost(source.card) - Cards.cost(hot.card)
        return string.format('Equip %s and store %s (%+d TP)', source.reserve and name or other, source.reserve and other or name, source.reserve and more or -more)
      end
      return 'Swap ' .. name .. ' and ' .. other .. '.'
    end
    return hot.reserve and 'Store ' .. name .. ' in the book.' or 'Move ' .. name .. ' to slot ' .. hot.index .. '.'
  end
  return name .. ' picked. Pick a slot to swap, or press Esc.'
end
--- What the deck is made of, as the game counts it.
local function made_of()
  local squads, vehicles, support, tp = 0, 0, 0, 0
  for _, c in ipairs(player.trenchSkill) do
    if live(c) then
      tp = tp + Cards.cost(c)
      if c.type == 'teams' or c.type == 'infantry' or c.type == 'calls' and c.tier == 44 then squads = squads + 1
      elseif c.type == 'vehicle' then vehicles = vehicles + 1 else support = support + 1 end
    end
  end
  return { { 'Squads', squads }, { 'Vehicles', vehicles }, { 'Support', support }, { 'TP in all', tp } }
end
-- Twelve cards on the left: the whole deck, or a page of the book, which is two of the game's pages.
-- On the right how to sort them, and the place cards go to: the book, or the deck in small.
local function book_page() return math.ceil(desk.state().page / 2) end
local function book_pages() return math.max(1, math.ceil(#player.trenchBook / 12)) end
local function turn_book(n)
  local to = math.max(1, math.min(book_pages(), n))
  if to ~= book_page() then UI.sound(paperSound, 1.18) end
  desk.turn(to * 2 - 1)
end
local SIDE, SW, CW = L + 1000, R - L - 1000, 984
local function deck_page()
  local s = desk.state()
  local free = desk.unlocked()
  frame(s.book and 3 or 2)
  local hot, drag = nil, dragging() and s.pressed and live(s.pressed.place.card)
  local source = drag and s.pressed.place or s.selected
  slab(L, TOP, CW, H)
  if s.book then
    -- Two leaves of paper.
    set(WHITE)
    local im = classic_ui_letter_sheet
    for i = 0, 1 do if im then g.draw(im, L + 6 + i * 488, TOP + 8, 0, 484 / im:getWidth(), (H - 16) / im:getHeight()) end end
    rect(L + 488, TOP + 8, 8, H - 16, BLACK, .35)
  end
  if s.book and #player.trenchBook == 0 then
    if hit(L, TOP, CW, H, nil, at(560, 200)) then hot = { reserve = true } end
    plain('KEEP A CARD SAFE', L, TOP + 200, 488, F(30), K.INK, 'center')
    wrapped('Drag a card here from the deck. Stored cards survive a defeat.', L + 74, TOP + 250, 340, F(20), K.INK, 'center')
  else
    for i = 1, 12 do
      local column, line = (i - 1) % 6 + 1, math.floor((i - 1) / 6)
      local page = s.book and book_page() * 2 - 1 + line
      local place = page and desk.spread(page, column) or desk.slot(i, false)
      local cx, cy = L + 87 + (column - 1) * 162, TOP + 16 + line * 266
      -- The game's own place for it: the card on its page, or the slot in its row of twelve.
      local on = hit(cx - 78, cy - 8, 156, 266, nil, page and { at = { 150 + (column - 1) * 196, 330 }, page = page } or at(58 + (12 - i) * 79 + 36, 597))
      if on then hot = place end
      if live(place.card) then
        card(place.card, cx, cy, on or same(place, s.selected))
        if drag and same(place, s.pressed.place) then rect(cx - 75, cy, 150, 250, BLACK, .6) end
      elseif not s.book then
        rect(cx - 75, cy, 150, 250, BLACK, on and source and .4 or .16)
        plain('Slot ' .. i, cx - 75, cy + 112, 150, F(20), BLACK, 'center')
      elseif on and source and not source.reserve then rect(cx - 75, cy, 150, 250, BLACK, .16) end
    end
  end

  plain('Sort by', SIDE, TOP, SW, F(20), GREY)
  for i, k in ipairs(s.book and { 'new', 'type', 'cost', 'rarity' } or { 'type', 'cost', 'name' }) do
    word(names[k], SIDE + 10, 'left', TOP + 32 + (i - 1) * 32, 20, nil, at(538 + (i - 1) * 108 + 50, 125), s.order == k and 'on' or nil)
  end
  local peek
  if s.book then
    local pages, n = book_pages(), book_page()
    if pages > 1 then
      word('<', SIDE + 10, 'left', TOP + 168, 25, nil, { run = function() turn_book(n - 1) end }, n <= 1 and 'off' or nil)
      plain(n .. ' / ' .. pages, SIDE, TOP + 170, SW, F(20), WHITE, 'center')
      word('>', R - 10, 'right', TOP + 168, 25, nil, { run = function() turn_book(n + 1) end }, n >= pages and 'off' or nil)
    end
    local y = TOP + 206
    slab(SIDE, y, SW, BOTTOM - y)
    K.title('BATTLE DECK', SIDE, y, SW, 20)
    for i = 1, 12 do
      local x, cy = SIDE + 38 + (i - 1) % 3 * 62, y + 64 + math.floor((i - 1) / 3) * 76
      local on = hit(x - 31, cy - 32, 62, 76, nil, at(58 + (12 - i) * 79 + 36, 597))
      if on then hot = desk.slot(i, false) end
      local c = player.trenchSkill[i]
      holder(i, x, cy, on and (source or live(c)) or same(s.selected, { reserve = false, index = i }))
      if on and live(c) and not drag then peek = { c, x, cy } end
    end
  else
    local y = TOP + 142
    slab(SIDE, y, SW, 196)
    K.title('IN THE DECK', SIDE, y, SW, 20)
    for i, r in ipairs(made_of()) do row(r[1], r[2], SIDE + 20, y + 40 + (i - 1) * 26, SW - 40, 20) end
    wrapped('A defeat takes one card from the deck.', SIDE + 20, y + 148, SW - 40, F(16), BLACK, 'left', 1)
    y = y + 196 + GAP
    local on = hit(SIDE, y, SW, BOTTOM - y, nil, at(1121, 600))
    if on then hot = { reserve = true } end
    slab(SIDE, y, SW, BOTTOM - y, on)
    out('CARD BOOK', SIDE, y + 66, SW, F(28), WHITE, 'center')
    plain(source and 'Store here' or plural(#player.trenchBook, 'card'), SIDE, y + 106, SW, F(20), on and WHITE or BLACK, 'center')
  end

  if s.pending then return end
  if s.selected and free then
    word('DISCARD FOR ' .. plural(Economy.rarity(s.selected.card), 'COIN'):upper(), R, 'right', K.low(25), 25, nil, at(1121, 535))
    K.foot(advice(s.selected, hot), 130, 760, 'left')
  elseif drag then K.foot(advice(source, hot), 130, 1110)
  elseif s.book and #player.trenchBook == 0 and free then
    word('VISIT SUPPLY', R, 'right', K.low(25), 25, nil, { run = function() own.go(Menu.supplyPage) end })
    K.foot(nil, 130, 800, 'left')
  else K.foot(not free and 'Finish the battle and claim any reward to change cards.' or s.book and 'Drag a card to the deck, or right-click it to fill a free slot.' or 'Drag cards to swap them. Right-click stores one in the book, Shift and click discards it.', 130, 1110) end
  if peek then card(peek[1], peek[2] - 122, math.min(BOTTOM - 254, peek[3] - 125), true) end
  if drag then
    local mx, my = love.mouse.getPosition()
    g.push('all')
    g.translate(mx, my)
    g.rotate(-.045)
    Cards.drawCard(s.pressed.place.card, 0, -125)
    g.pop()
  end
end
local function editor()
  local pending = desk.state().pending
  if not pending then return deck_page() end
  K.behind(deck_page)
  local c, value = pending.place.card, pending.value
  K.cover()
  rect(340, 178, 600, 344, SLAB)
  rect(342, 180, 596, 340, BLACK)
  Cards.drawCard(c, 445, 212)
  plain('DISCARD THIS CARD?', 550, 210, 370, F(30))
  local where = pending.place.reserve and 'from the book' or 'slot ' .. pending.place.index
  local y = wrapped(title(c) .. ', ' .. where .. '. Only this copy will be removed. You cannot undo this.', 550, 262, 360, F(20), { 200, 200, 200 })
  plain('You get', 550, y + 16, 100, F(20), { 200, 200, 200 })
  coins(value, 660, y + 12, 25)
  if pending.failed then plain('Save failed. Your card is safe.', 550, y + 50, 360, F(18), { 225, 90, 80 }) end
  word('KEEP IT', 550, 'left', 468, 25, nil, at(511, 514))
  word('DISCARD', 910, 'right', 468, 25, nil, at(769, 514))
end

-- ---- supply ------------------------------------------------------------------------------------------
local function supply_page()
  frame(4)
  local trade, _, _, prices = shop.state()
  local locked = shop.locked()
  local w, h = 592, 440
  for i = 1, 2 do
    local x = L + (i - 1) * (w + GAP)
    local sold = i == 2 and trade.sold
    local missing = prices[i] - player.trenchCoins
    local off = locked or sold or missing > 0
    local on = hit(x, TOP, w, h, nil, at(71 + (i - 1) * 616 + 261, 517)) and not off
    slab(x, TOP, w, h, on)
    g.push()
    if i == 1 then
      g.translate(x + 140, TOP + 64)
      g.scale(1.15)
      shop.wrapper(0, 0, 0)
    else
      g.translate(x + 140, TOP + 60)
      g.scale(1.27)
      Cards.drawCard(trade.card, 0, 0)
    end
    g.pop()
    out(i == 1 and 'BOOSTER PACK' or 'TRADE OF THE DAY', x + 280, TOP + 76, 300, F(30))
    local now = os.date('*t')
    local text = i == 1 and 'Four random cards from the battle rewards. They go into your card book.'
      or title(trade.card) .. '. One copy, today only. New trade in ' .. string.format('%d:%02d:%02d', 23 - now.hour, 59 - now.min, 59 - now.sec) .. '.'
    wrapped(text, x + 280, TOP + 130, 280, F(20), on and WHITE or BLACK)
    local s = sold and 'SOLD' or locked and 'LOCKED' or missing > 0 and plural(missing, 'MORE COIN'):upper() .. ' NEEDED' or 'BUY'
    if missing > 0 and not sold and not locked then out(s, x + 280, TOP + 296, 290, F(20), { 200, 200, 200 })
    else out(s, x + 280, TOP + 330, 200, F(35), off and { 170, 170, 170 } or WHITE) end
    coins(prices[i], x + w - 40, TOP + 328, 35)
  end
  local y = TOP + h + GAP
  slab(L, y, R - L, BOTTOM - y)
  out('DAILY PRICES', L + 20, y + 30, 200, F(25))
  for i, n in ipairs(Economy.names) do
    local x = L + 270 + (i - 1) * 230
    plain(n, x, y + 34, 130, F(20), BLACK)
    coins(Economy.prices[i], x + 180, y + 32, 25)
  end
  K.foot(locked and 'Finish your battle and debrief to trade.' or nil, 130, 1110)
end
local function supply()
  local trade, pending, reveal, prices = shop.state()
  if reveal then
    rect(0, 0, 1280, 720, BLACK)
    -- Without the page-wide light behind the game's.
    local band, fade = UI.rect, UI.fade
    UI.rect = function(x, y, w, ...) if w < 1280 then band(x, y, w, ...) end end
    UI.fade = function(x, y, w, ...) if w < 1280 then fade(x, y, w, ...) end end
    -- And the rarity under each card in white.
    local printf = g.printf
    g.printf = function(s, x, y, ...)
      if y == 482 then set(WHITE) end
      printf(s, x, y, ...)
    end
    local ok, err = pcall(shop.unpackCards)
    UI.rect, UI.fade, g.printf = band, fade, printf
    if not ok then error(err, 0) end
    -- The game's own words and buttons, covered by this page's.
    rect(0, 88, 1280, 64, BLACK)
    rect(0, 556, 1280, 164, BLACK)
    if shop.finished() then
      plain(#reveal.cards == 1 and 'CARD ADDED TO YOUR BOOK' or '4 CARDS ADDED TO YOUR BOOK', 0, 110, 1280, F(40), WHITE, 'center')
      word('BACK TO SUPPLY', L, 'left', K.low(25), 25, nil, at(515, 590))
      word('OPEN CARD BOOK', R, 'right', K.low(25), 25, nil, at(765, 590))
    else
      hit(0, 0, 1280, 720, nil, at(640, 300))
      plain('Click to reveal', 0, 600, 1280, F(20), GREY, 'center')
    end
    return
  end
  if not pending then return supply_page() end
  K.behind(supply_page)
  K.ask(pending == 1 and 'BUY A BOOSTER PACK?' or 'BUY THIS CARD?', (pending == 1 and 'Four random cards' or title(trade.card)) .. ' for ' .. plural(prices[pending], 'coin') .. '. You will have '
    .. player.trenchCoins - prices[pending] .. ' left.', { 'CANCEL', nil, at(758, 440) }, { 'BUY', nil, at(524, 440) })
end

-- ---- after the battle ----------------------------------------------------------------------------------
local function summary(lost)
  local p = player
  local result = p.trenchMissAtRetreat and trenchWithdrawalTxt or lost and trenchDefeatTxt or trenchVictoryTxt
  K.result(result:upper(), 'TRENCH, ' .. p.trenchTouchDown .. ' to ' .. (p.trenchMissAtRetreat or p.mnb2Miss))
  local w = 330
  slab(L, TOP, w, 196)
  plain('You', L + 20, TOP + 12, 206, F(18), BLACK, 'right')
  plain('Enemy', L + 20, TOP + 12, w - 40, F(18), BLACK, 'right')
  for i, r in ipairs({ { 'Deployed', p.trenchModeDeploy, p.trenchEnemyDeploy }, { 'Kills', p.currentKills, p.trenchAxisKills }, { 'Control', p.trenchPlayerControl .. '%', p.trenchEnemyControl .. '%' } }) do
    local y = TOP + 40 + (i - 1) * 36
    plain(r[1], L + 20, y, 120, F(20), BLACK)
    if box1Timer >= i then
      out(r[2], L + 20, y, 206, F(20), WHITE, 'right')
      out(r[3], L + 20, y, w - 40, F(20), WHITE, 'right')
    end
  end
  local extra = math.min(winStrikeReward(p.trenchModeStrike), 12 - report.regularChoices())
  if box1Timer >= 4 then row(extra > 0 and 'Win streak, +' .. plural(extra, 'card') or 'Win streak', p.trenchModeStrike, L + 20, TOP + 156, w - 40, 20) end
  slab(L, TOP + 212, w, 108)
  rank(L, TOP + 212, w)
  if box1Timer >= 5 and p.trenchModeXPGain then plain('+' .. p.trenchModeXPGain, L + 20, TOP + 290, 130, F(18), WHITE, 'center') end

  local y, pay = TOP + 336, p.trenchPay or {}
  slab(L, y, w, BOTTOM - y)
  if p.trenchMissAtRetreat then wrapped('Withdrawal forfeits all coins from this battle.', L + 20, y + 40, w - 40, F(20), BLACK, 'center')
  else
    local list, finish = {}, pay.finish
    for flag = 3, 5 do
      local taken, target = pay.captures and pay.captures[flag], UI.clock(Economy.targets[flag].seconds)
      list[#list + 1] = { 'Trench ' .. flag, taken and taken.coins, taken and taken.elapsed and 'Taken in ' .. UI.clock(taken.elapsed) .. '. The target was ' .. target .. '.' or 'The target was ' .. target .. '.' }
    end
    list[4] = { 'Victory', pay.victory, p.trenchTouchDown .. ' of 10 men across.' }
    local low, small = 'Only paid with a victory.', 'Only paid with a victory.'
    if finish then
      local fine, short = Economy.lowLossStatus(p)
      low = fine and plural(finish.losses, 'man'):gsub('mans', 'men') .. ' lost. The limit was ' .. math.floor(finish.kills / Economy.lossRatio) .. '.' or plural(short, 'kill') .. ' short.'
      local force, total, peak = Economy.smallForceStatus(p)
      small = force == 'pace' and peak .. ' deployed in ' .. Economy.paceSeconds .. ' seconds. The limit was ' .. Economy.paceLimit .. '.'
        or force == 'total' and total .. ' deployed. The limit was ' .. Economy.deployLimit .. '.' or force == 'forming' and total .. ' deployed. At least ' .. Economy.deployMinimum .. ' count.'
        or (total or 0) .. ' deployed' .. (finish.peak60 and ', at most ' .. (peak or finish.peak60) .. ' in a minute.' or '.')
    end
    list[5], list[6] = { 'Low losses', pay.lowLoss, low }, { 'Small force', pay.smallForce, small }
    for i, e in ipairs(list) do
      local ry = y + 12 + (i - 1) * 25
      row(e[1], (e[2] or 0) > 0 and '+' .. e[2] or '0', L + 20, ry, w - 40, 18)
      if inside(L, ry, w, 25) then say(e[1], e[3]) end
    end
  end
  rect(L + 20, y + 166, w - 40, 1, BLACK)
  plain('Earned', L + 20, y + 177, 100, F(18), BLACK)
  coins(pay.total or 0, L + 142, y + 172, 25)
  plain('Balance', L + 168, y + 177, 100, F(18), BLACK)
  coins(p.trenchCoins or 0, L + w - 20, y + 172, 25)
end
local x0 = L + 330 + GAP
--- The deck under the rewards: one low row, slot one on the right as in a battle.
local TRAY = 96
local function tray(chosen)
  local y = BOTTOM - TRAY
  slab(x0, y, R - x0, TRAY)
  out('BATTLE DECK', x0 + 20, y + 22, 130, F(20))
  plain(numberOfCardsInHand() .. ' of 12', x0 + 20, y + 50, 130, F(20), BLACK)
  local peek
  for i = 1, 12 do
    local x, cy, c = x0 + 160 + (12 - i) * 60, y + 37, player.trenchSkill[i]
    local on = hit(x - 30, y, 60, TRAY, nil, at(407 + (12 - i) * 69 + 31, 634))
    local picked = chosen and chosen.slotIndex == i
    holder(i, x, cy, picked or on and chosen)
    if on and live(c) and not picked then peek = { c, x } end
  end
  if peek then card(peek[1], math.max(x0 + 84, math.min(R - 84, peek[2])), y - 258, true) end
end
local function debrief()
  local chosen, lost, w = Cards.selection(player), player.mnb2Miss >= 10, R - x0
  local view = report.report()
  summary(lost)
  local h = H - TRAY - GAP
  slab(x0, TOP, w, h)
  if chosen then
    local slot = chosen.slotIndex
    local mine = slot and player.trenchSkill[slot]
    out('REWARD', x0 + 30, TOP + 10, 195, F(25), WHITE, 'center')
    out(slot and 'SLOT ' .. slot or 'YOUR DECK', x0 + 255, TOP + 10, 195, F(25), WHITE, 'center')
    card(chosen.offer, x0 + 127, TOP + 70, false, 1.3)
    if live(mine) then card(mine, x0 + 352, TOP + 70, false, 1.3)
    else
      rect(x0 + 255, TOP + 70, 195, 325, BLACK, .16)
      plain(slot and 'Empty' or 'Pick a slot', x0 + 255, TOP + 220, 195, F(22), BLACK, 'center')
    end
    local head, text = 'PICK A SLOT', 'Choose a card below to swap, or store the reward in your book.'
    if live(mine) then
      local d = Cards.cost(chosen.offer) - Cards.cost(mine)
      head, text = d == 0 and 'SAME COST' or string.format('%+d TP', d), 'Move ' .. title(mine) .. ' to your book.'
    elseif slot then head, text = 'ADD TO DECK', 'Slot ' .. slot .. ' is empty. Choose another slot below to swap.' end
    out(head, x0 + 480, TOP + 84, 350, F(30))
    wrapped(text, x0 + 480, TOP + 134, 350, F(20), BLACK)
    if Cards.saveError then wrapped(Cards.saveError, x0 + 480, TOP + 240, 350, F(20), RED) end
    word('BACK TO CHOICES', L, 'left', K.low(25), 25, nil, at(1018, 435))
    local _, left = word(slot and 'EQUIP IN SLOT ' .. slot or 'EQUIP', R, 'right', K.low(28), 28, nil, at(1018, 318), not slot and 'off' or nil)
    word('KEEP IN BOOK', (left or R - 90) - 22, 'right', K.low(25), 25, nil, at(1018, 379))
  elseif report.pending() then
    K.title('CHOOSE ONE CARD', x0, TOP, w)
    -- As the game deals them: the places of those still to come show their backs.
    local first, total = (view.page - 1) * 5, #player.abilityShop
    if box1Timer < 7 then total = report.regularChoices() + winStrikeReward(player.trenchModeStrike) end
    local n = math.min(5, total - first)
    local k = n > 4 and 1.05 or 1.3
    for i = 1, n do
      local cx, y, c = x0 + w / 2 + (i - (n + 1) / 2) * (150 * k + 10), TOP + 36 + (h - 250 * k) / 2, player.abilityShop[first + i]
      local on = c and hit(cx - 75 * k, y - 6, 150 * k, 250 * k + 12, nil, at(818 + (i - (n + 1) / 2) * 166, 338))
      card(c, cx, y - (on and 6 or 0), on, k)
    end
    local pages = math.max(1, math.ceil(#player.abilityShop / 5))
    if pages > 1 then
      word('<', R - 130, 'left', TOP + 10, 25, nil, at(1049, 163), view.page <= 1 and 'off' or nil)
      plain(view.page .. ' / ' .. pages, R - 108, TOP + 12, 70, F(20), WHITE, 'center')
      word('>', R - 20, 'right', TOP + 10, 25, nil, at(1196, 163), view.page >= pages and 'off' or nil)
    end
    K.foot(box1Timer < 7 and 'Revealing rewards' or 'Pick a card to compare it with one of yours.', L, 700, 'left')
  else
    local c, head, text = view.lost or view.claimed, nil, nil
    if lost then
      head = player.trenchAttrition > 0 and 'CHECKING LOSSES' or c and 'CARD LOST' or 'DECK REPORT'
      text = (c and 'You lost ' .. title(c) .. '.' or 'Only equipped cards are at risk.') .. ' Your book is safe.'
    else
      head = view.slot and 'EQUIPPED IN SLOT ' .. view.slot or c and 'ADDED TO BOOK' or 'REWARD CLAIMED'
      text = c and title(c) or ''
    end
    if c then card(c, x0 + 160, TOP + (h - 325) / 2, false, 1.3)
    else set(WHITE) centred(lost and trenchAxisWin or trenchAlliedWin, x0 + 160, TOP + h / 2, 2) end
    out(head, x0 + 310, TOP + 80, 500, F(35))
    wrapped(text, x0 + 310, TOP + 136, 480, F(22), BLACK)
    local D = QM and QM.Debrief
    if D and D.PLACE and __qm_debrief_draw then
      D.PLACE.trench = { TOP + 250, 24, 'cardFont', x0 + 310, 500, whole = true }
      set(WHITE)
      __qm_debrief_draw('trench')
    end
    word('RETURN TO TRENCH', R, 'right', K.low(28), 28, nil, at(907, 408))
  end
  if box1Timer < 7 and not chosen then word('SKIP', R, 'right', K.low(25), 25, nil, at(1154, 163)) end
  tray(chosen)
end

-- ---- in the game's place ---------------------------------------------------------------------------------
--- Where the game's page has what the mouse is on. A card of the book is on one of the game's pages.
local function place_of(x, y)
  local b = QM.UI.at(x, y)
  if b and b.page then desk.turn(b.page) end
  return b and b.at or NOWHERE
end
local function turning() return menuPage == Menu.bookPage and not Editor.modal() end
K.page('trench', home)
K.page('trench_supply', supply, {
  press = function(x, y, button)
    local p = place_of(x, y)
    if Supply.press(p[1], p[2], button) == 'book' then own.go(Menu.bookPage) end
    return true
  end,
})
K.page({ 'trench_deck', 'trench_book' }, editor, {
  press = function(x, y, button)
    local p = place_of(x, y)
    presses = button == 1 and { x = x, y = y } or nil
    local action = Editor.press(p[1], p[2], button)
    if action then own.go(action == 'book' and Menu.bookPage or Menu.supplyPage) end
    return true
  end,
  release = function(x, y, button)
    if button ~= 1 then return end
    local p = place_of(x, y)
    Editor.release(p[1], p[2], button)
    presses = nil
    return true
  end,
  -- The wheel and the arrow keys turn the book by this page's twelve cards. The deck has one page.
  wheel = function(_, dy)
    if turning() and dy ~= 0 then turn_book(book_page() + (dy < 0 and 1 or -1)) end
    return true
  end,
  key = function(key)
    local step = (key == 'left' or key == 'pageup') and -1 or (key == 'right' or key == 'pagedown') and 1
    if not step or Editor.modal() then return false end
    if turning() then turn_book(book_page() + step) end
    return true
  end,
})
K.trench = { card = card, live = live, title = title, at = at }
K.page('trench_debrief', debrief, { press = function(x, y)
  -- A card further on than the game's page shows: that page first.
  local b = QM.UI.at(x, y)
  if b and b.turn then b.turn() end
end })
--- The coins for a discarded card fly from where the question showed it.
local game_coins = Payout.start
Payout.start = function(profile, amount, x, y)
  local page = QM.UI.screen()
  if (page == 'trench_deck' or page == 'trench_book') and QM.UI.drawn_by(page) == 'classic_ui' then x, y = 445, 337 end
  return game_coins(profile, amount, x, y)
end
