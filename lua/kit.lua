-- Classic UI: what every page is drawn with (colours, fonts, boxes, buttons). How a page takes the
-- place of the game's, and what a click finds, is QuarterMaster's QM.UI.
local g = love.graphics
local UI = require 'includes/trenchUI'
local Chrome = require 'includes/menuChrome'
local U = QM.UI
-- Every page: boxes from L to R and TOP to BOTTOM, GAP between them; PAD from a box's edge to its text,
-- INSET to a photo; its title 10 below the top (K.title). Words of the header and of the footer stand on one
-- line each, whatever their size (K.head, K.low).
local K = { L = 40, R = 1240, TOP = 92, BOTTOM = 640, GAP = 16, PAD = 20, INSET = 12 }
local L, R, TOP, BOTTOM = K.L, K.R, K.TOP, K.BOTTOM

-- 0.5.3b's colours: black, its panel grey, white and its reds.
local BLACK, SLAB, WHITE, RED, BRIGHT = { 0, 0, 0 }, { 120, 120, 120 }, { 255, 255, 255 }, { 101, 24, 24 }, { 166, 40, 40 }
local WORD, TINT, GREY = { 190, 48, 44 }, { 136, 32, 30 }, { 176, 176, 176 }
K.BLACK, K.SLAB, K.WHITE, K.RED, K.BRIGHT, K.WORD, K.TINT, K.GREY = BLACK, SLAB, WHITE, RED, BRIGHT, WORD, TINT, GREY
K.INK, K.INKRED, K.PRINT = { 34, 28, 22 }, { 120, 22, 18 }, { 214, 211, 204 }

--- Whether an option of config.toml is on.
function K.on(id)
  local s = QM and QM.settings and QM.settings.classic_ui
  local v = s and s[id]
  return v == true or v == 1
end

-- ---- fonts, pictures -------------------------------------------------------------------------
--- The game's typeface at a size.
local function F(n) return UI.font(n) end
local typed, file = {}, {}
--- The typewriter of the letters. Without its file (a mod run from a zip), the game's small print.
local function T(n, bold)
  local k = n .. (bold and 'b' or '')
  if not typed[k] then
    local name = bold and 'CourierPrime-Bold.ttf' or 'CourierPrime-Regular.ttf'
    if file[name] == nil then
      local f = K.dir and io.open(K.dir .. '/fonts/' .. name, 'rb')
      file[name] = f and love.filesystem.newFileData(f:read('*a'), name) or false
      if f then f:close() end
    end
    typed[k] = file[name] and g.newFont(file[name], n) or g.newFont(n - 2)
  end
  return typed[k]
end
local images = {}
local function img(path) images[path] = images[path] or g.newImage(path, { mipmaps = true }) return images[path] end
K.F, K.T, K.img = F, T, img
local function level(y, size, own) return math.floor(y + F(size):getBaseline() - F(own):getBaseline() + .5) end
--- Where a word of a size starts in the header, on the line of the page's name, and in the footer, on BACK's.
function K.head(size) return level(22, 35, size) end
function K.low(size) return level(673, 25, size) end

-- ---- drawing ---------------------------------------------------------------------------------
local function set(c, a) g.setColor(c[1] / 255, c[2] / 255, c[3] / 255, a or 1) end
local function rect(x, y, w, h, c, a) set(c, a) g.rectangle('fill', x, y, w, h) end
local function plain(s, x, y, w, f, c, align) g.setFont(f) set(c or WHITE) g.printf(tostring(s), math.floor(x), math.floor(y), w, align or 'left') end
--- 0.5.3b's lettering: a one pixel black outline.
local function out(s, x, y, w, f, c, align)
  for i = -1, 1, 2 do plain(s, x + i, y, w, f, BLACK, align) plain(s, x, y + i, w, f, BLACK, align) end
  plain(s, x, y, w, f, c or WHITE, align)
end
--- The largest font up to `size` that shows `s` in one line of width `w`.
local function fit(s, w, size, least)
  while size > (least or 11) and F(size):getWidth(tostring(s)) > w do size = size - 1 end
  return F(size)
end
--- A paragraph; returns where the next one starts.
local function wrapped(s, x, y, w, f, c, align, lead)
  local _, lines = f:getWrap(s, w)
  f:setLineHeight(lead or 1.06)
  plain(s, x, y, w, f, c, align)
  f:setLineHeight(1)
  return y + #lines * f:getHeight() * (lead or 1.06)
end
--- The largest of `make`'s fonts, from `size` down, in which the paragraphs fit in `h`.
local function sized(parts, w, h, make, size, least, gap, lead)
  local tall
  repeat
    tall = -gap
    for _, p in ipairs(parts) do
      local _, l = make(size):getWrap(p, w)
      tall = tall + #l * make(size):getHeight() * lead + gap
    end
    size = size - 1
  until tall <= h or size < least
  return make(size + 1)
end
--- The title of a box, `w` wide from x, y.
function K.title(s, x, y, w, size) out(s, x, y + 10, w, fit(s, w - 2 * K.PAD, size or 25), WHITE, 'center') end
local function centred(im, cx, cy, k)
  k = k or 1
  g.draw(im, math.floor(cx - im:getWidth() * k / 2), math.floor(cy - im:getHeight() * k / 2), 0, k, k)
end
--- A picture, whole, in the middle of a box and never enlarged.
local function icon(im, cx, cy, w, h, dim)
  if not im then return end
  if dim then g.setColor(dim, dim, dim, 1) else set(WHITE) end
  centred(im, cx, cy, math.min(1, w / im:getWidth(), h / im:getHeight()))
end
--- A picture in greys. `levels` { black, white, gamma } evens out one that is darker or paler than the others.
local tones
local function photo(im, x, y, k, levels)
  tones = tones or g.newShader([[
    extern vec3 levels;
    vec4 effect(vec4 tint, Image art, vec2 uv, vec2 px) {
      vec4 c = Texel(art, uv);
      float v = clamp((dot(c.rgb, vec3(.299, .587, .114)) - levels.x) / (levels.y - levels.x), 0., 1.);
      return vec4(vec3(pow(v, levels.z)), c.a) * tint;
    }
  ]])
  tones:send('levels', levels)
  g.setColor(.95, .95, .95, 1)
  g.setShader(tones)
  g.draw(im, x, y, 0, k, k)
  g.setShader()
end
--- A picture that fills a box, cut at its edges. `tint`: true lays 0.5.3b's red over it, 'grey' takes its
--- colours, levels (see photo) take them and even it out.
local function picture(im, x, y, w, h, tint, fx, fy, zoom)
  if not im then return rect(x, y, w, h, BLACK) end
  local iw, ih = im:getDimensions()
  local k = math.max(w / iw, h / ih) * (zoom or 1)
  g.setScissor(x, y, w, h)
  if type(tint) == 'table' then
    rect(x, y, w, h, BLACK)
    photo(im, x - (iw * k - w) * (fx or .5), y - (ih * k - h) * (fy or .5), k, tint)
  elseif tint == 'grey' then Chrome.photo(im, x - (iw * k - w) * (fx or .5), y - (ih * k - h) * (fy or .5), k, .95)
  else
    set(tint and TINT or WHITE)
    g.draw(im, x - (iw * k - w) * (fx or .5), y - (ih * k - h) * (fy or .5), 0, k, k)
  end
  g.setScissor()
  set(BLACK)
  g.setLineWidth(1)
  g.rectangle('line', x + .5, y + .5, w - 1, h - 1)
end
local function bar(x, y, w, h, part)
  rect(x, y, w, h, BLACK)
  rect(x + 1, y + 1, (w - 2) * math.max(0, math.min(1, part ~= part and 0 or part)), h - 2, BRIGHT)
end
--- Black name, white value: how every panel lists things.
local function row(name, value, x, y, w, size)
  name = K.known(name)
  value = tostring(value)
  local vw = math.min(w * .7, F(size or 20):getWidth(value) + 4)
  local f = fit(value, vw, size or 20)
  out(value, x + w - vw, y, vw, f, WHITE, 'right')
  plain(name, x, y, w, fit(name, w - vw - 8, size or 20), BLACK)
end
--- A man's face: 75 by 63, `k` times its size, with the skull over the dead.
local function face(s, x, y, k, tint)
  set(tint or WHITE)
  Chrome.sprite(s.base or faceBase, x, y, k)
  for _, part in ipairs({ 'eyes', 'nose', 'mouth', 'hair' }) do
    local im = s[part] and _G['face_' .. part .. s[part]]
    if im then Chrome.sprite(im, x + (part == 'hair' and k or 0), y, k) end
  end
  set(BLACK)
  g.setLineWidth(1)
  g.rectangle('line', x + .5, y + .5, 75 * k - 1, 63 * k - 1)
end
K.set, K.rect, K.plain, K.out, K.fit, K.wrapped, K.sized, K.centred, K.icon, K.picture, K.bar, K.row, K.face =
  set, rect, plain, out, fit, wrapped, sized, centred, icon, picture, bar, row, face

-- ---- buttons ---------------------------------------------------------------------------------
--- One button. `id` is the game's own label for it; `more` as QM.UI.hit takes it (`run`, `at`,
--- `inert`), and `page`, the page of the game's book a card is on.
local function with(id, more)
  local m = { id = id }
  for k, v in pairs(more or {}) do m[k] = v end
  return m
end
local function hit(x, y, w, h, id, more) return U.hit(x, y, w, h, with(id, more)) end
local inside, say = U.inside, U.tip
K.behind, K.cover, K.shown = U.behind, U.cover, U.shown

--- A word that is a button: red letters, and under the mouse a red box with white letters.
--- `x` is where the word starts, or ends with align 'right', or its middle with 'center'.
--- `state`: 'on' for the one that is chosen, 'off' for one that does nothing now.
local function word(s, x, align, y, size, id, more, state)
  size = size or 25
  local f = F(size)
  local w = f:getWidth(s)
  if align == 'right' then x = x - w elseif align == 'center' then x = x - w / 2 end
  local pad = size >= 25 and 14 or 10
  local bx, by, bw, bh = x - pad, y - 5, w + 2 * pad, f:getHeight() + 10
  local on = state == 'on'
  if state ~= 'off' then on = hit(bx, by, bw, bh, id, more) or on end
  if on then rect(bx, by, bw, bh, RED) end
  plain(s, x, y, w + 4, f, state == 'off' and { 90, 90, 90 } or on and WHITE or WORD)
  return on, bx, bw
end
local function slab(x, y, w, h, on) rect(x, y, w, h, on and RED or SLAB) end
--- A grey box that is a button: it turns red under the mouse.
local function box(s, x, y, w, h, size, id, more)
  local on = hit(x, y, w, h, id, more)
  slab(x, y, w, h, on)
  local f = fit(s, w - 16, size or 20)
  out(s, x, y + (h - f:getHeight()) / 2, w, f, WHITE, 'center')
  return on
end
--- Tabs as words in the header, after the page's name; returns where the line ends.
function K.tabs(title, names, active, more)
  local x = L + F(35):getWidth(title) + 42
  for i, name in ipairs(names) do
    word(name, x, 'left', K.head(20), 20, more[i].id, more[i], i == active and 'on' or nil)
    x = x + F(20):getWidth(name) + 30
  end
  return x
end

-- ---- settings, one bar each --------------------------------------------------------------------
-- 0.5.3b's: 50 high, 75 from one to the next.
K.BAR, K.STEP = 50, 75
--- A bar with its label; `room` is what the right side needs. dim: it can't be changed now.
function K.setting(label, x, y, w, room, on, dim, color)
  slab(x, y, w, K.BAR, on)
  local ink, free = dim and { 170, 170, 170 } or not on and color or WHITE, w - 2 * K.PAD - (room or 0)
  local f = fit(label, free, 25, 17)
  local _, lines = f:getWrap(label, free)
  -- One that is still too long stands in two lines.
  if #lines > 1 then f = K.sized({ label }, free, K.BAR - 6, F, 16, 9, 0, 1) end
  _, lines = f:getWrap(label, free)
  out(label, x + K.PAD, y + (K.BAR - #lines * f:getHeight()) / 2, #lines > 1 and free or w, f, ink)
end
--- What stands at the right end of a bar.
function K.setting_value(s, x, y, w, size, dim)
  local f = F(size or 20)
  out(s, x, y + (K.BAR - f:getHeight()) / 2, w - K.PAD, f, dim and { 170, 170, 170 } or WHITE, 'right')
end
--- A tick square, its right edge at x.
function K.tick(x, y, on)
  if on then rect(x - 20, y + 15, 20, 20, RED) end
  set(BLACK)
  g.setLineWidth(1)
  g.rectangle('line', x - 19.5, y + 15.5, 19, 19)
end
--- Five of them, `level` filled; make(n, x, y, w, h) names the button of each.
function K.steps(x, y, level, make, count)
  count = count or 5
  for n = 1, count do
    local right = x - (count - n) * 25
    make(n, right - 22, y + 7, 25, 36)
    K.tick(right, y, n <= level)
  end
end
--- `<  2 / 3  >`, ending at x on the line y; prev and next as word takes them: { id, more }.
function K.pager(x, y, page, pages, prev, next)
  if pages <= 1 then return end
  word('>', x, 'right', y, 25, next[1], next[2], page >= pages and 'off' or nil)
  plain(page .. ' / ' .. pages, x - 102, level(y, 25, 20), 70, F(20), WHITE, 'center')
  word('<', x - 120, 'left', y, 25, prev[1], prev[2], page <= 1 and 'off' or nil)
end

-- QuarterMaster's translations. Not in mod.json's features: the pages do without them.
local function part(name) return QM[name] end
--- A label the game writes in capitals: its translation if there is one, else the label as it is.
function K.known(s)
  local language = part('Language')
  if not (language and language.translate) or language.code == 'en' then return s end
  local own, big = language.translate(s), s:upper()
  if own ~= s then return own end
  own = language.translate(big)
  return own ~= big and own or s
end
local function flat(s) return (tostring(s or ''):gsub('\\n', ' '):gsub('%s+', ' '):gsub('^ ', '')) end
K.flat = flat
K.inside, K.hit, K.word, K.slab, K.box, K.say = inside, hit, word, slab, box, say

-- ---- the frame of a page ---------------------------------------------------------------------
--- 1.0's seasonal pieces, on the wordmark at x, y with scale k.
local pumpkin, vine, lantern
local function season(x, y, k)
  if specialEvent == 'Xmas' and Chrome.classic_ui then
    Chrome.classic_ui.garland(x, 77, titlePic:getWidth() * k, .305)
  elseif specialEvent == 'Halloween' then
    if not pumpkin then
      pumpkin = img('ui/moonGraveDeco.png')
      vine, lantern = g.newQuad(0, 0, 238, 85, pumpkin:getDimensions()), g.newQuad(238, 0, 115, 85, pumpkin:getDimensions())
    end
    set(WHITE)
    for i = 0, 2 do g.draw(pumpkin, vine, x + (i == 1 and 476 or i * 238) * k, y - 2, 0, i == 1 and -k or k, .6 * k) end
    g.draw(pumpkin, lantern, x - 44, y + 12, 0, .4, .4)
  elseif specialEvent == 'Remembrance' then
    set(WHITE)
    g.draw(poppy, x - 38, y + 10, 0, 1.3, 1.3)
  end
end
local function rules()
  rect(25, 76, 1230, 1, RED)
  rect(25, 656, 1230, 1, RED)
end
--- Black, the page's name left, the wordmark right, a red line under it and one at the foot.
function K.frame(title, back, note)
  rect(0, 0, 1280, 720, BLACK)
  local k = .42
  local x = R - titlePic:getWidth() * k
  set(WHITE)
  g.draw(titlePic, x, 9, 0, k, k)
  if title then plain(title, L, K.head(35), 850, F(35)) end
  if note then plain(note, L + F(35):getWidth(title) + 18, K.head(20), x - 40 - L - F(35):getWidth(title), F(20), { 150, 150, 150 }) end
  rules()
  season(x, 9, k)
  if back then word('BACK', L, 'left', K.low(25), 25, type(back) == 'string' and back or 'menu_back', type(back) == 'table' and back or nil) end
end
--- After a battle the result stands where a page has its name.
function K.result(title, right)
  rect(0, 0, 1280, 720, BLACK)
  local size = 54
  while F(size):getWidth(title) > 760 do size = size - 1 end
  plain(title, L, K.head(size), 900, F(size))
  if right then plain(right, 700, K.head(25), R - 700, F(25), GREY, 'right') end
  rules()
end
--- One question, two answers: { word, id, more }. The safe one is on the left.
function K.ask(title, body, no, yes) U.ask(title, body, { no[1], with(no[2], no[3]) }, { yes[1], with(yes[2], yes[3]) }) end

-- ---- short messages of the game ("Could not save") -------------------------------------------
local notice, until_, bad
local game_notice = UI.notice
function UI.notice(s, problem)
  notice, until_, bad = s, love.timer.getTime() + 3, problem
  return game_notice(s, problem)
end
function K.notice() if notice and love.timer.getTime() < until_ then return notice, bad end end
--- The line at the foot of a page: the game's message, or `s`.
function K.foot(s, x, w, align)
  local m, problem = K.notice()
  s = m or s
  if not s or s == '' then return end
  local f = fit(s, w, 20, 15)
  local _, lines = f:getWrap(s, w)
  -- One line stands with the footer's words, two around it.
  plain(s, x, #lines == 1 and 673 + F(25):getBaseline() - f:getBaseline() or 688 - #lines * f:getHeight() / 2, w, f, m and (problem and { 225, 90, 80 } or WHITE) or GREY, align or 'right')
end

-- ---- the look, for the helpers of QM.UI ------------------------------------------------------
-- What another mod draws with them beside these pages looks like these pages.
local ID = 'classic_ui'
K.theme = {
  colors = { back = BLACK, panel = SLAB, line = BLACK, text = WHITE, label = BLACK, dim = { 150, 150, 150 }, accent = BRIGHT, link = WORD,
    bad = { 225, 90, 80 }, tip_text = WHITE, tip_body = { 200, 200, 200 } },
  panel = function(x, y, w, h, hot) slab(x, y, w, h, hot) end,
  button = function(label, x, y, w, h, hot, state)
    rect(x, y, w, h, state == 'off' and { 96, 96, 96 } or (hot or state == 'main' or state == 'danger') and RED or { 78, 78, 78 })
    local f = fit(label, w - 12, h >= 52 and 25 or 20)
    out(label, x, y + (h - f:getHeight()) / 2, w, f, state == 'off' and { 150, 150, 150 } or WHITE, 'center')
  end,
  link = function(label, x, y, w, h, hot, state, size)
    local on = hot or state == 'on'
    if on then rect(x, y, w, h, RED) end
    plain(label, x, y + 5, w, F(size), state == 'off' and { 90, 90, 90 } or on and WHITE or WORD, 'center')
  end,
  frame = function(title, note) K.frame(title, nil, note) end,
  tip = function(x, y, w, h) rect(x, y, w, h, SLAB) rect(x + 2, y + 2, w - 4, h - 4, BLACK) end,
}
-- ---- true classic: 0.5.3b's own page in place of this mod's (lua/true_classic.lua) ----------------
--- The pages, by name; one that returns false leaves the page to the game, which still draws it that way.
K.classic = {}
--- Whether something of 0.5.3b's is wanted: its own option, with True Classic on.
function K.old(id) return K.on('true_classic') and K.on('tc_' .. id) end
local option_of = { first_visit = 'main', pause_options = 'options', war_won = 'war', war_lost = 'war' }

--- `draw` becomes the page `name`. input as QM.UI.replace takes it.
function K.page(name, draw, input)
  for _, page in ipairs(type(name) == 'table' and name or { name }) do
    U.replace(ID, page, function(_, ...)
      local old = K.classic[page]
      if old and K.old(option_of[page] or page) then return old(...) end
      return draw(...)
    end, input)
  end
end
return K
