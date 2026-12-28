-- ============================================================================
-- MULTIPLEX PROFI TX 16 MASTER EDITION (SW 3.30) - SOVEREIGN EDGETX SUBSYSTEM
-- Version: v30.0 (480x272 Fix + MSW Scenes/Morse + Drive PRO + Twin-ESC + Sail 4P + Pack Chem/Sag + Scale GPS + Checklist/Moto) (Full Live EdgeTX Integration: Name, Outputs, Curves, Inputs,
--          Mixes, Timers, Telemetry, 5 Active Alarm LEDs, Templates, DE/EN/PL)
-- Target: RadioMaster TX16S MkII (480x272) & TX16S MkIII (800x480)
-- ============================================================================

local FW_VERSION      = "3.30"
local APP_VERSION     = "v30.0"
local MOD_DIR         = "/SCRIPTS/TOOLS/PTX16_MODS/"
local SD_DIR_PRIMARY  = "/SCRIPTS/TOOLS/"
local SD_DIR_FALLBACK = "/"

-- Kolory obudowy i wyswietlacza LCD PROFI TX
local C_CHASSIS   = lcd.RGB(26, 28, 32)
local C_GLOSS     = lcd.RGB(14, 15, 18)
local C_BEZEL     = lcd.RGB(48, 52, 58)
local C_ALU       = lcd.RGB(165, 170, 178)
local C_LED_YEL   = lcd.RGB(255, 205, 0)
local C_LED_RED   = lcd.RGB(235, 30, 30)
local C_LED_DARKR = lcd.RGB(150, 20, 20)
local C_LED_ORG   = lcd.RGB(255, 110, 0)
local C_LED_GRN   = lcd.RGB(70, 215, 95)
local C_KEY_BG    = lcd.RGB(34, 37, 42)
local C_KEY_ACT   = lcd.RGB(255, 205, 0)
local C_KEY_TXT   = lcd.RGB(235, 240, 245)
local C_WHITE     = lcd.RGB(255, 255, 255)

-- ============================================================================
-- SILNIK UNIWERSALNY EKRANU I SPRZETU (TX16S MkII 480x272 & TX16S MkIII 800x480)
-- ============================================================================
local rawLcd = lcd
local HW_LCD_W = LCD_W or 480
local HW_LCD_H = LCD_H or 272

-- Natywne flagi czcionek (bez kolizji bitowych enumow FONT w EdgeTX ColorLCD!)
local F_TINY   = TINSIZE or SMLSIZE or 0
local F_SML    = SMLSIZE or 0
local F_NRM    = 0
local A_CENTER = CENTER or 0
local A_RIGHT  = RIGHT or 0

local GFX = {
  ox = 0, oy = 0, w = HW_LCD_W, h = HW_LCD_H,
  sx = 1.0, sy = 1.0, sr = 1.0,
  isScaled = false, isHD = false, compact = false, txtYOff = 0,
  fTiny   = TINSIZE or SMLSIZE or 0,
  fTinyB  = SMLSIZE or 0,
  fSmlB   = BOLD or 0,
  fValBig = MIDSIZE or BOLD or 0,
  fNrmB   = MIDSIZE or BOLD or 0,
  fMidB   = MIDSIZE or BOLD or 0
}

function GFX.setViewport(ox, oy, w, h)
  local vw = (w and w >= 240) and w or HW_LCD_W
  local vh = (h and h >= 160) and h or HW_LCD_H
  local vx = ox or 0
  local vy = oy or 0
  GFX.ox = vx; GFX.oy = vy; GFX.w = vw; GFX.h = vh
  GFX.sx = vw / 480.0
  GFX.sy = vh / 272.0
  GFX.sr = math.min(GFX.sx, GFX.sy)
  GFX.isScaled = not (vx == 0 and vy == 0 and vw == 480 and vh == 272)
  GFX.isHD = (vw >= 700 or vh >= 420)
  if GFX.isHD then
    -- TX16S MkIII (800x480): Standard (BOLD ~20px) lub Kompakt (SMLSIZE ~17px)
    GFX.fTiny   = SMLSIZE or 0
    GFX.fTinyB  = GFX.compact and (SMLSIZE or 0) or (BOLD or 0)
    GFX.fSmlB   = BOLD or 0
    GFX.fValBig = MIDSIZE or BOLD or 0
    GFX.fNrmB   = MIDSIZE or BOLD or 0
    GFX.fMidB   = MIDSIZE or BOLD or 0
    GFX.txtYOff = 0
  else
    -- TX16S MkII (480x272): spojna hierarchia bez kolizji (fSmlB ~20px, fMidB ~28px)
    GFX.fTiny   = TINSIZE or SMLSIZE or 0
    GFX.fTinyB  = SMLSIZE or 0
    GFX.fSmlB   = BOLD or 0
    GFX.fValBig = MIDSIZE or BOLD or 0
    GFX.fNrmB   = MIDSIZE or BOLD or 0
    GFX.fMidB   = MIDSIZE or BOLD or 0
    GFX.txtYOff = 0
  end
  F_TINY = GFX.fTiny
  F_SML  = GFX.fSmlB
  F_NRM  = GFX.fNrmB
end

function GFX.toVirtualTouch(px, py)
  if not GFX.isScaled then return px, py end
  local vx = math.floor(((px - GFX.ox) / GFX.sx) + 0.5)
  local vy = math.floor(((py - GFX.oy) / GFX.sy) + 0.5)
  return vx, vy
end

GFX.setViewport(0, 0, HW_LCD_W, HW_LCD_H)

-- Lekkie proxy lcd: 1:1 bez narzutu na TX16S MkII (480x272), pelne HD na TX16S MkIII (800x480)
local lcd = {
  RGB = function(r, g, b) return rawLcd.RGB(r, g, b) end,
  clear = function(col)
    if GFX.ox == 0 and GFX.oy == 0 and GFX.w == HW_LCD_W and GFX.h == HW_LCD_H then
      rawLcd.clear(col)
    else
      rawLcd.drawFilledRectangle(GFX.ox, GFX.oy, GFX.w, GFX.h, col)
    end
  end,
  drawText = function(x, y, text, flags)
    if not GFX.isScaled then
      rawLcd.drawText(x, y, text, flags)
    else
      rawLcd.drawText(
        GFX.ox + math.floor(x * GFX.sx + 0.5),
        GFX.oy + math.floor(y * GFX.sy + 0.5) + GFX.txtYOff,
        text, flags
      )
    end
  end,
  drawLine = function(x1, y1, x2, y2, pat, col)
    if not GFX.isScaled then
      rawLcd.drawLine(x1, y1, x2, y2, pat, col)
    else
      rawLcd.drawLine(
        GFX.ox + math.floor(x1 * GFX.sx + 0.5),
        GFX.oy + math.floor(y1 * GFX.sy + 0.5),
        GFX.ox + math.floor(x2 * GFX.sx + 0.5),
        GFX.oy + math.floor(y2 * GFX.sy + 0.5),
        pat, col
      )
    end
  end,
  drawRectangle = function(x, y, w, h, col)
    if not GFX.isScaled then
      rawLcd.drawRectangle(x, y, w, h, col)
    else
      rawLcd.drawRectangle(
        GFX.ox + math.floor(x * GFX.sx + 0.5),
        GFX.oy + math.floor(y * GFX.sy + 0.5),
        math.max(1, math.floor(w * GFX.sx + 0.5)),
        math.max(1, math.floor(h * GFX.sy + 0.5)),
        col
      )
    end
  end,
  drawFilledRectangle = function(x, y, w, h, col)
    if not GFX.isScaled then
      rawLcd.drawFilledRectangle(x, y, w, h, col)
    else
      rawLcd.drawFilledRectangle(
        GFX.ox + math.floor(x * GFX.sx + 0.5),
        GFX.oy + math.floor(y * GFX.sy + 0.5),
        math.max(1, math.floor(w * GFX.sx + 0.5)),
        math.max(1, math.floor(h * GFX.sy + 0.5)),
        col
      )
    end
  end,
  drawCircle = function(x, y, r, col)
    if not GFX.isScaled then
      rawLcd.drawCircle(x, y, r, col)
    else
      rawLcd.drawCircle(
        GFX.ox + math.floor(x * GFX.sx + 0.5),
        GFX.oy + math.floor(y * GFX.sy + 0.5),
        math.max(1, math.floor(r * GFX.sr + 0.5)),
        col
      )
    end
  end,
  drawFilledCircle = function(x, y, r, col)
    if not GFX.isScaled then
      rawLcd.drawFilledCircle(x, y, r, col)
    else
      rawLcd.drawFilledCircle(
        GFX.ox + math.floor(x * GFX.sx + 0.5),
        GFX.oy + math.floor(y * GFX.sy + 0.5),
        math.max(1, math.floor(r * GFX.sr + 0.5)),
        col
      )
    end
  end,
  drawFilledTriangle = function(x1, y1, x2, y2, x3, y3, col)
    if not GFX.isScaled then
      rawLcd.drawFilledTriangle(x1, y1, x2, y2, x3, y3, col)
    else
      rawLcd.drawFilledTriangle(
        GFX.ox + math.floor(x1 * GFX.sx + 0.5),
        GFX.oy + math.floor(y1 * GFX.sy + 0.5),
        GFX.ox + math.floor(x2 * GFX.sx + 0.5),
        GFX.oy + math.floor(y2 * GFX.sy + 0.5),
        GFX.ox + math.floor(x3 * GFX.sx + 0.5),
        GFX.oy + math.floor(y3 * GFX.sy + 0.5),
        col
      )
    end
  end
}

-- Abstrakcja sprzetowa TX16S MkII / MkIII (potencjometry, suwaki, 6POS, przelaczniki SA..SL)
local HW = {
  isMk3    = (HW_LCD_W >= 700),
  pot1Key  = "s1",
  pot2Key  = "s2",
  sl1Key   = "ls",
  sl2Key   = "rs",
  pos6Key  = "6pos",
  boardTag = (HW_LCD_W >= 700) and "TX16S MKIII" or "TX16S MKII"
}

function HW.probeKey(candidates, fallback)
  if getFieldInfo then
    for _, k in ipairs(candidates) do
      local ok, fi = pcall(getFieldInfo, k)
      if ok and fi and fi.id then return k end
    end
  end
  return fallback
end

function HW.probe()
  HW.pot1Key = HW.probeKey({ "s1", "pot1", "p1" }, "s1")
  HW.pot2Key = HW.probeKey({ "s2", "pot2", "p2" }, "s2")
  HW.sl1Key  = HW.probeKey({ "ls", "sl1", "l1" }, "ls")
  HW.sl2Key  = HW.probeKey({ "rs", "sl2", "r1" }, "rs")
  HW.pos6Key = HW.probeKey({ "6pos", "s3", "6p", "p3" }, "6pos")
  if getVersion then
    local ok, _, r = pcall(getVersion)
    if ok and r and #tostring(r) > 0 then
      local up = string.upper(tostring(r))
      if string.find(up, "MK3", 1, true) or string.find(up, "MKIII", 1, true) or HW_LCD_W >= 700 then
        HW.isMk3 = true
        HW.boardTag = "TX16S MKIII"
      elseif string.find(up, "TX16S", 1, true) then
        HW.isMk3 = false
        HW.boardTag = "TX16S MKII"
      else
        HW.boardTag = string.sub(up, 1, 11)
      end
    end
  end
end

-- Wirtualna geometria LCD (480x272 bazowe, automatycznie skalowane na 800x480!)
local LCD_X, LCD_Y, LCD_W, LCD_H = 12, 20, 456, 170
local LCD_CX = LCD_X + math.floor(LCD_W / 2)
local MIX_CV_MAX = 16
local tx
local SF
local L10N
local PRO

-- ============================================================================
-- LOADER MODULOW PTX16_MODS (loadScript -> /SCRIPTS/TOOLS/PTX16_MODS/)
-- ============================================================================
local MODS_LOADED = 0
local function loadPtxMod(fname)
  local path = MOD_DIR .. fname
  if loadScript then
    local ok, fn = pcall(loadScript, path)
    if ok and type(fn) == "function" then
      local ok2, mod = pcall(fn)
      if ok2 and mod ~= nil then
        MODS_LOADED = MODS_LOADED + 1
        return mod
      end
    end
  end
  if loadfile then
    local fn = loadfile(path)
    if type(fn) == "function" then
      local ok2, mod = pcall(fn)
      if ok2 and mod ~= nil then
        MODS_LOADED = MODS_LOADED + 1
        return mod
      end
    end
  end
  return nil
end

local _l10nMod   = loadPtxMod("l10n.lua")
local LANGS      = (_l10nMod and _l10nMod.LANGS)      or { "Deutsch", "English", "Polski" }
local LANG_CODES = (_l10nMod and _l10nMod.LANG_CODES) or { "DE", "EN", "PL" }
local TR         = (_l10nMod and _l10nMod.TR)         or {}
L10N             = (_l10nMod and _l10nMod.L10N)       or {}

function L10N.get(tbl, key)
  if not tbl then return tostring(key or "") end
  local lang = tx and tx.langIdx or 1
  local sub = tbl[lang] or tbl[1]
  return sub and sub[key] or nil
end

-- (tx zadeklarowane w naglowku)

local function tr(key)
  local row = TR[key]
  if not row then return key end
  return row[tx and tx.langIdx or 1] or row[1]
end

local function onOff(val) return val and tr("on") or tr("off") end

local function getLcdColors(contrast)
  local c = contrast or 0
  local bgR = math.max(150, math.min(225, 198 - c * 3))
  local bgG = math.max(162, math.min(235, 212 - c * 3))
  local bgB = math.max(146, math.min(220, 192 - c * 3))
  local pxV = math.max(5,   math.min(55,  22 - c * 2))
  return lcd.RGB(bgR, bgG, bgB), lcd.RGB(pxV, pxV + 6, pxV + 2), lcd.RGB(bgR - 35, bgG - 35, bgB - 35)
end

-- ============================================================================
-- BEZPIECZNA WARSTWA API EDGETX (PCALL + ATOMOWE ZAPISY)
-- ============================================================================
local function etxGetModelName()
  if model and model.getInfo then
    local ok, info = pcall(model.getInfo)
    if ok and info and info.name and #info.name > 0 then
      return string.sub(info.name, 1, 15)
    end
  end
  return "MODEL"
end

local function etxSetModelName(newName)
  if not (model and model.getInfo and model.setInfo) then return false end
  local ok1, info = pcall(model.getInfo)
  if not ok1 or not info then return false end
  info.name = string.sub(newName, 1, 15)
  local ok2 = pcall(model.setInfo, info)
  if ok2 then
    tx.etxModelName = info.name
    tx.etxSyncTick = getTime()
  end
  return ok2
end

local function etxGetRadioInfo()
  local verStr, radioName = "EdgeTX", "TX16S MkII"
  if getVersion then
    local ok, v, r = pcall(getVersion)
    if ok then
      if v and #tostring(v) > 0 then verStr = tostring(v) end
      if r and #tostring(r) > 0 then radioName = string.upper(tostring(r)) end
    end
  end
  return verStr, radioName
end

local function etxGetBattSpec()
  local bMin, bMax, bWarn = 6.6, 8.4, 7.0
  if getGeneralSettings then
    local ok, gs = pcall(getGeneralSettings)
    if ok and gs then
      if gs.battMin and gs.battMin > 0 then bMin = (gs.battMin > 25) and (gs.battMin / 10.0) or gs.battMin end
      if gs.battMax and gs.battMax > 0 then bMax = (gs.battMax > 25) and (gs.battMax / 10.0) or gs.battMax end
      if gs.battWarn and gs.battWarn > 0 then bWarn = (gs.battWarn > 25) and (gs.battWarn / 10.0) or gs.battWarn end
    end
  end
  if bMax <= bMin then bMin, bMax = 6.6, 8.4 end
  return bMin, bMax, bWarn
end

-- Odczyt wyjscia kanalu EdgeTX (ch = 1..16)
local function etxGetOutput(ch)
  if model and model.getOutput then
    local ok, o = pcall(model.getOutput, ch - 1)
    if ok and o then return o end
  end
  return { name = "", min = -1000, max = 1000, offset = 0, ppmCenter = 0, symetrical = 0, revert = 0, curve = 0 }
end

local function etxSetOutput(ch, outTbl)
  if not (model and model.setOutput) then return false end
  local ok = pcall(model.setOutput, ch - 1, outTbl)
  if ok then tx.etxSyncTick = getTime() end
  return ok
end

-- Odczyt i zapis krzywej EdgeTX (cvNum = 1..32 -> index 0..31)
local function etxGetCurve(cvNum)
  if cvNum and cvNum >= 1 and model and model.getCurve then
    local ok, cv = pcall(model.getCurve, cvNum - 1)
    if ok and cv and cv.y and #cv.y >= 2 then return cv end
  end
  return nil
end

local function etxSaveFullCurve(cvNum, ptsArr, cvName, isSmooth)
  if not (cvNum and cvNum >= 1 and model and model.setCurve) then return false end
  local cleanY = {}
  for i = 1, #ptsArr do
    cleanY[i] = math.max(-100, math.min(100, math.floor((ptsArr[i] or 0) + 0.5)))
  end
  local tbl = {
    name   = string.sub(cvName or "", 1, 3),
    type   = 0,
    smooth = isSmooth and true or false,
    points = #cleanY,
    y      = cleanY
  }
  local ok = pcall(model.setCurve, cvNum - 1, tbl)
  if ok then tx.etxSyncTick = getTime() end
  return ok
end

local function etxSetCurve(cvNum, ptsArr, chNum)
  return etxSaveFullCurve(cvNum, ptsArr, "S" .. tostring(chNum or cvNum), false)
end

-- (CURVE_PRESETS w L10N.cvPresets)

local function etxBuildPresetCurveY(presetIdx, nPts)
  local y = {}
  local n = math.max(2, nPts or 5)
  for i = 1, n do
    local t = (i - 1) / (n - 1)
    local x = -1.0 + t * 2.0
    if presetIdx == 1 then
      y[i] = math.floor(x * 100 + 0.5)
    elseif presetIdx == 2 then
      y[i] = math.floor(-x * 100 + 0.5)
    elseif presetIdx == 3 then
      y[i] = math.floor(math.abs(x) * 100 + 0.5)
    elseif presetIdx == 4 then
      y[i] = math.floor(t * 100 + 0.5)
    else
      y[i] = 0
    end
  end
  return y
end

local function etxReadCurveData(cvNum)
  local cv = etxGetCurve(cvNum)
  local y = {}
  local nm = ""
  local sm = false
  if cv and cv.y and #cv.y >= 2 then
    for i = 1, #cv.y do
      y[i] = math.max(-100, math.min(100, math.floor((cv.y[i] or 0) + 0.5)))
    end
    nm = (cv.name and #cv.name > 0) and string.sub(cv.name, 1, 3) or ""
    sm = (cv.smooth == true or cv.smooth == 1)
  else
    y = etxBuildPresetCurveY(1, 5)
  end
  return y, nm, sm
end

-- Interpolacja liniowa przy zmianie rozdzielczosci krzywej (2P -> 3P -> 5P -> 9P)
local function resampleCurve(oldPts, newCount)
  local res = {}
  local oldN = oldPts and #oldPts or 0
  if oldN < 2 then
    for i = 1, newCount do
      res[i] = math.floor(-100 + ((i - 1) / (newCount - 1)) * 200 + 0.5)
    end
    return res
  end
  for i = 1, newCount do
    local u = ((i - 1) / (newCount - 1)) * (oldN - 1)
    local idx = math.floor(u) + 1
    if idx >= oldN then
      res[i] = math.floor(oldPts[oldN] + 0.5)
    else
      local f = u - (idx - 1)
      res[i] = math.floor(oldPts[idx] + (oldPts[idx + 1] - oldPts[idx]) * f + 0.5)
    end
  end
  return res
end

-- Zwraca aktualne punkty krzywej przypisanej do kanalu ch (lub nil jesli 2P/linear)
local function etxGetChannelCurveInfo(ch)
  local o = etxGetOutput(ch)
  local cvNum = o.curve or 0
  if cvNum < 0 then cvNum = -cvNum end
  if cvNum >= 1 then
    local cv = etxGetCurve(cvNum)
    if cv and cv.y and #cv.y >= 2 then
      return cvNum, #cv.y, cv.y, o
    end
  end
  return 0, 2, nil, o
end

-- Ustawienie liczby punktow serwa w EdgeTX: 2 (Linear -> out.curve=0), 3 / 5 / 9 -> CV{ch}
local function etxSetChannelCurvePoints(ch, targetPts)
  local curCv, _, curY, o = etxGetChannelCurveInfo(ch)
  if targetPts <= 2 then
    o.curve = 0
    return etxSetOutput(ch, o)
  else
    local cvNum = (curCv >= 1) and curCv or ch
    local newY = resampleCurve(curY, targetPts)
    if etxSetCurve(cvNum, newY, ch) then
      o.curve = cvNum
      return etxSetOutput(ch, o)
    end
    return false
  end
end

-- Wyszukanie prawdziwych EdgeTX Inputs dla 4 podstawowych drazkow (ail, ele, rud, thr)
local function etxFindInputForStick(stickKey)
  if not (model and model.getInput and model.getInputsCount and getFieldInfo) then return nil, nil end
  local fi = getFieldInfo(stickKey)
  if not fi or not fi.id then return nil, nil end
  local targetId = fi.id
  for i = 0, 15 do
    local okc, cnt = pcall(model.getInputsCount, i)
    if okc and cnt and cnt > 0 then
      local oki, inp = pcall(model.getInput, i, 0)
      if oki and inp and inp.source == targetId then
        return i, inp
      end
    end
  end
  return nil, nil
end

-- Atomowy zapis linii EdgeTX Input (insert at lineIdx -> delete at lineIdx+1)
local function etxSaveInput(inpIdx, inpTbl, lineIdx)
  if not (model and model.insertInput and model.deleteInput) then return false end
  local ln = math.max(0, math.floor(lineIdx or 0))
  local ok = pcall(model.insertInput, inpIdx, ln, inpTbl)
  if ok then
    pcall(model.deleteInput, inpIdx, ln + 1)
    tx.etxSyncTick = getTime()
    return true
  end
  return false
end

-- ============================================================================
-- ZRODLA MIKSEROW I PRZELACZNIKI TX16S MKII (DYNAMICZNE WYKRYWANIE EDGETX)
-- ============================================================================
local MIX_SRC_DEFS = {
  { label = "AIL",  probes = { "ail" } },
  { label = "ELE",  probes = { "ele" } },
  { label = "RUD",  probes = { "rud" } },
  { label = "THR",  probes = { "thr" } },
  { label = "S1",   probes = { "s1", "pot1", "p1" } },
  { label = "S2",   probes = { "s2", "pot2", "p2" } },
  { label = "LS",   probes = { "ls", "sl1", "l1" } },
  { label = "RS",   probes = { "rs", "sl2", "r1" } },
  { label = "6POS", probes = { "6pos", "s3", "6p", "p3" } },
  { label = "SA",   probes = { "sa" } },
  { label = "SB",   probes = { "sb" } },
  { label = "SC",   probes = { "sc" } },
  { label = "SD",   probes = { "sd" } },
  { label = "SE",   probes = { "se" } },
  { label = "SF",   probes = { "sf" } },
  { label = "SG",   probes = { "sg" } },
  { label = "SH",   probes = { "sh" } },
  { label = "SI",   probes = { "si" } },
  { label = "SJ",   probes = { "sj" } },
  { label = "SK",   probes = { "sk" } },
  { label = "SL",   probes = { "sl" } },
  { label = "T5",   probes = { "t5", "trim-t5" } },
  { label = "T6",   probes = { "t6", "trim-t6" } },
  { label = "MAX",  probes = { "max", "MAX" } },
  { label = "I1",   probes = { "input1", "I1" } },
  { label = "I2",   probes = { "input2", "I2" } },
  { label = "I3",   probes = { "input3", "I3" } },
  { label = "I4",   probes = { "input4", "I4" } }
}

-- (MIX_MPX_NAMES w L10N.mixMpx)
local MIX_SOURCES   = {}
local LS_SOURCES    = {}
local LS_TELEM_FIRST = 0
local MIX_SWITCHES  = { { id = 0, label = "---" } }
local LOGIC_SW_IDS  = {}

local ETX_UNIT_STR = {
  [1] = "V", [2] = "A", [3] = "mA", [4] = "kt", [5] = "m/s",
  [6] = "f/s", [7] = "kmh", [8] = "mph", [9] = "m", [10] = "ft",
  [11] = "C", [12] = "F", [13] = "%", [14] = "mAh", [15] = "W",
  [16] = "mW", [17] = "dB", [18] = "rpm", [19] = "g", [20] = "deg"
}

local LS_TELEM_DEFS = {
  { label = "RxBt", probes = { "RxBt", "BtRx", "A1" }, unit = "V",   prec = 1, kind = "volt", def = 4.8 },
  { label = "RSSI", probes = { "RSSI" },               unit = "dB",  prec = 0, kind = "rssi", def = 45  },
  { label = "RQly", probes = { "RQly" },               unit = "%",   prec = 0, kind = "rssi", def = 50  },
  { label = "1RSS", probes = { "1RSS" },               unit = "dB",  prec = 0, kind = "dbm",  def = -90 },
  { label = "Curr", probes = { "Curr", "A2" },         unit = "A",   prec = 1, kind = "curr", def = 30.0 },
  { label = "VFAS", probes = { "VFAS", "BatV" },       unit = "V",   prec = 1, kind = "volt", def = 11.1 },
  { label = "Fuel", probes = { "Fuel", "Bat%" },       unit = "%",   prec = 0, kind = "pct",  def = 20  },
  { label = "Tmp1", probes = { "Tmp1", "T1", "ESC" },  unit = "C",   prec = 0, kind = "temp", def = 75  },
  { label = "Tmp2", probes = { "Tmp2", "T2" },         unit = "C",   prec = 0, kind = "temp", def = 75  },
  { label = "Capa", probes = { "Capa", "mAh" },        unit = "mAh", prec = 0, kind = "capa", def = 1500 },
  { label = "Alt",  probes = { "Alt", "GAlt" },        unit = "m",   prec = 0, kind = "alt",  def = 100 },
  { label = "VSpd", probes = { "VSpd" },               unit = "m/s", prec = 1, kind = "vspd", def = 0.5 },
  { label = "TxBt", probes = { "tx-voltage" },         unit = "V",   prec = 1, kind = "volt", def = 7.0 }
}

local function sanitizeSwitchLabel(rawName)
  if not rawName then return "---" end
  local s = tostring(rawName)
  -- Zamiana strzalek UTF-8 i glifow EdgeTX na czyste ASCII (^ / v) - bezpieczne w Lua 5.2
  local upUtf = string.char(226, 134, 145)
  local dnUtf = string.char(226, 134, 147)
  s = string.gsub(s, upUtf, "^")
  s = string.gsub(s, dnUtf, "v")
  s = string.gsub(s, string.char(192), "^")
  s = string.gsub(s, string.char(193), "v")
  return s
end

local function probeMixSourcesAndSwitches()
  MIX_SOURCES = {}
  if getFieldInfo then
    for _, def in ipairs(MIX_SRC_DEFS) do
      for _, pName in ipairs(def.probes) do
        local ok, fi = pcall(getFieldInfo, pName)
        if ok and fi and fi.id then
          MIX_SOURCES[#MIX_SOURCES + 1] = { id = fi.id, key = pName, label = def.label }
          break
        end
      end
    end
  end

  -- Skanowanie przelacznikow fizycznych SA..SH oraz logicznych L01..L16 (+ negacje !L01..L16)
  MIX_SWITCHES = { { id = 0, label = "---" } }
  local seenIds = { [0] = true }
  LOGIC_SW_IDS = {}
  local logicIds = LOGIC_SW_IDS

  -- 1. Przelaczniki fizyczne SA..SH (kompatybilne z EdgeTX 2.8 - 2.11)
  if getSwitchName then
    for idx = 1, 96 do
      local ok, nm = pcall(getSwitchName, idx)
      if ok and nm and #nm > 0 then
        local clean = sanitizeSwitchLabel(nm)
        if (string.match(clean, "^S[A-L]") or string.match(clean, "^SW[1-6]")) and not seenIds[idx] then
          MIX_SWITCHES[#MIX_SWITCHES + 1] = { id = idx, label = clean }
          seenIds[idx] = true
        end
      end
    end
  end

  -- 2. Przelaczniki logiczne L01..L16 (metoda podstawowa: getSwitchIndex)
  if getSwitchIndex then
    for n = 1, 16 do
      local nm2 = string.format("L%02d", n)
      local nm1 = "L" .. tostring(n)
      local ok1, id1 = pcall(getSwitchIndex, nm2)
      local foundId = (ok1 and type(id1) == "number" and id1 ~= 0) and id1 or nil
      if not foundId then
        local ok2, id2 = pcall(getSwitchIndex, nm1)
        if ok2 and type(id2) == "number" and id2 ~= 0 then foundId = id2 end
      end
      if foundId then logicIds[n] = foundId end
    end
  end

  -- 3. Fallback dla starszych kompilacji bez getSwitchIndex: skan getSwitchName(1..256)
  if getSwitchName then
    local missingAny = false
    for n = 1, 16 do if not logicIds[n] then missingAny = true; break end end
    if missingAny then
      for idx = 1, 256 do
        local ok, nm = pcall(getSwitchName, idx)
        if ok and nm and #nm > 0 then
          local numStr = string.match(nm, "^L(%d%d?)$")
          if numStr then
            local n = tonumber(numStr)
            if n and n >= 1 and n <= 16 and not logicIds[n] then
              logicIds[n] = idx
            end
          end
        end
      end
    end
  end

  -- Dodaj L01..L16 (aktywne gdy TRUE), a nastepnie !L01..!L16 (negacja, aktywne gdy FALSE)
  for n = 1, 16 do
    local lid = logicIds[n]
    if lid and not seenIds[lid] then
      MIX_SWITCHES[#MIX_SWITCHES + 1] = { id = lid, label = string.format("L%02d", n) }
      seenIds[lid] = true
    end
  end
  for n = 1, 16 do
    local lid = logicIds[n]
    if lid and not seenIds[-lid] then
      MIX_SWITCHES[#MIX_SWITCHES + 1] = { id = -lid, label = string.format("!L%02d", n) }
      seenIds[-lid] = true
    end
  end

  -- 4. Budowa listy zrodel dla MagicSwitch (L01..L16): drazki/przel. + sensory telemetrii (RxBt, RSSI, Curr...)
  LS_SOURCES = {}
  LS_TELEM_FIRST = 0
  local seenSrcIds = {}

  for _, s in ipairs(MIX_SOURCES) do
    LS_SOURCES[#LS_SOURCES + 1] = {
      id = s.id, key = s.key, label = s.label, isTelem = false,
      prec = 0, unit = "%", step = 5, minV = -100, maxV = 100, defV2 = 0
    }
    seenSrcIds[s.id] = true
  end

  -- Odczytaj dokladna precyzje (prec) i jednostke (unit) z aktywnych sensorow modelu EdgeTX
  local sensorMeta = {}
  local extraSensors = {}
  if model and model.getSensor then
    for si = 0, 59 do
      local oks, sen = pcall(model.getSensor, si)
      if oks and sen and sen.name and #sen.name > 0 then
        local nm = sen.name
        local uStr = ETX_UNIT_STR[sen.unit or 0] or ""
        local pr = sen.prec or 0
        if pr < 0 then pr = 0 elseif pr > 2 then pr = 2 end
        sensorMeta[nm] = { prec = pr, unit = uStr }
        extraSensors[#extraSensors + 1] = { name = nm, prec = pr, unit = uStr }
      end
    end
  end

  local function calcTelemScale(kind, prec, defPhys)
    local mult = (prec == 2) and 100 or ((prec == 1) and 10 or 1)
    local step, minV, maxV = mult, -1000 * mult, 1000 * mult
    if kind == "volt" then
      step = (prec == 2) and 10 or 1
      minV = 0; maxV = 60 * mult
    elseif kind == "curr" then
      step = (prec == 2) and 50 or ((prec == 1) and 5 or 1)
      minV = 0; maxV = 250 * mult
    elseif kind == "rssi" then
      step = 1; minV = 0; maxV = 100 * mult
    elseif kind == "dbm" then
      step = 1; minV = -130 * mult; maxV = 0
    elseif kind == "pct" then
      step = 5; minV = 0; maxV = 100 * mult
    elseif kind == "temp" then
      step = 5 * mult; minV = -40 * mult; maxV = 200 * mult
    elseif kind == "capa" then
      step = 50 * mult; minV = 0; maxV = 10000 * mult
    elseif kind == "alt" then
      step = 5 * mult; minV = -500 * mult; maxV = 2000 * mult
    elseif kind == "vspd" then
      step = (prec == 2) and 10 or 1; minV = -50 * mult; maxV = 50 * mult
    else
      step = (prec == 2) and 10 or ((prec == 1) and 5 or 1)
      minV = -500 * mult; maxV = 2000 * mult
    end
    local defRaw = math.floor((defPhys or 0) * mult + 0.5)
    return step, minV, maxV, defRaw
  end

  if getFieldInfo then
    for _, def in ipairs(LS_TELEM_DEFS) do
      for _, pName in ipairs(def.probes) do
        local ok, fi = pcall(getFieldInfo, pName)
        if ok and fi and fi.id and not seenSrcIds[fi.id] then
          local sm = sensorMeta[pName]
          local pr = sm and sm.prec or def.prec
          local uStr = (sm and #sm.unit > 0) and sm.unit or def.unit
          local step, minV, maxV, defRaw = calcTelemScale(def.kind, pr, def.def)
          if LS_TELEM_FIRST == 0 then LS_TELEM_FIRST = #LS_SOURCES + 1 end
          LS_SOURCES[#LS_SOURCES + 1] = {
            id = fi.id, key = pName, label = def.label, isTelem = true,
            prec = pr, unit = uStr, step = step, minV = minV, maxV = maxV, defV2 = defRaw
          }
          seenSrcIds[fi.id] = true
          break
        end
      end
    end

    -- Dodaj wszystkie pozostale niestandardowe sensory odkryte w tym modelu EdgeTX
    for _, ex in ipairs(extraSensors) do
      local ok, fi = pcall(getFieldInfo, ex.name)
      if ok and fi and fi.id and not seenSrcIds[fi.id] then
        local step, minV, maxV, defRaw = calcTelemScale("other", ex.prec, 0)
        if LS_TELEM_FIRST == 0 then LS_TELEM_FIRST = #LS_SOURCES + 1 end
        LS_SOURCES[#LS_SOURCES + 1] = {
          id = fi.id, key = ex.name, label = string.sub(ex.name, 1, 6), isTelem = true,
          prec = ex.prec, unit = ex.unit, step = step, minV = minV, maxV = maxV, defV2 = defRaw
        }
        seenSrcIds[fi.id] = true
      end
    end
  end

  if SF and SF.probeLists then SF.probeLists() end
end

local function etxGetSourceLabel(srcId)
  if not srcId then return "---" end
  for _, s in ipairs(MIX_SOURCES) do
    if s.id == srcId then return s.label end
  end
  if getSourceName then
    local ok, nm = pcall(getSourceName, srcId)
    if ok and nm and #nm > 0 then return sanitizeSwitchLabel(nm) end
  end
  return "S#" .. tostring(srcId)
end

local function etxFindSourceIndex(srcId)
  for i, s in ipairs(MIX_SOURCES) do
    if s.id == srcId then return i end
  end
  return 0
end

local function etxGetSwitchLabel(swId)
  if not swId or swId == 0 then return "---" end
  for _, sw in ipairs(MIX_SWITCHES) do
    if sw.id == swId then return sw.label end
  end
  if swId < 0 then
    for _, sw in ipairs(MIX_SWITCHES) do
      if sw.id == -swId then return "!" .. sw.label end
    end
  end
  if getSwitchName then
    local ok, nm = pcall(getSwitchName, swId)
    if ok and nm and #nm > 0 then return sanitizeSwitchLabel(nm) end
  end
  return "SW" .. tostring(swId)
end

local function etxIsSwitchActive(swId)
  if not swId or swId == 0 or not getSwitchValue then return false end
  local ok, st = pcall(getSwitchValue, swId)
  return (ok and st == true)
end

local function etxFindSwitchIndex(swId)
  local target = swId or 0
  for i, sw in ipairs(MIX_SWITCHES) do
    if sw.id == target then return i end
  end
  if target < 0 then
    for i, sw in ipairs(MIX_SWITCHES) do
      if sw.id == -target then return i end
    end
  end
  return 1
end

-- ============================================================================
-- PRZELACZNIKI LOGICZNE EDGETX L01..L16 (MAGICSWITCH LIVE API)
-- ============================================================================
local LS_FUNCS = {}

local function buildLogicalSwitchFuncs()
  LS_FUNCS = {
    { id = LS_FUNC_NONE or 0,         label = "---",    kind = "none" },
    { id = LS_FUNC_AND or 7,          label = "AND",    kind = "sw_sw" },
    { id = LS_FUNC_OR or 8,           label = "OR",     kind = "sw_sw" },
    { id = LS_FUNC_XOR or 9,          label = "XOR",    kind = "sw_sw" },
    { id = LS_FUNC_STICKY or 17,      label = "Sticky", kind = "sw_sw" },
    { id = LS_FUNC_VPOS or 3,         label = "a>x",    kind = "src_val" },
    { id = LS_FUNC_VNEG or 4,         label = "a<x",    kind = "src_val" },
    { id = LS_FUNC_VEQUAL or 1,       label = "a=x",    kind = "src_val" },
    { id = LS_FUNC_VALMOSTEQUAL or 2, label = "a~x",    kind = "src_val" },
    { id = LS_FUNC_APOS or 5,         label = "|a|>x",  kind = "src_val" },
    { id = LS_FUNC_ANEG or 6,         label = "|a|<x",  kind = "src_val" },
    { id = LS_FUNC_GREATER or 12,     label = "a>b",    kind = "src_src" },
    { id = LS_FUNC_LESS or 13,        label = "a<b",    kind = "src_src" },
    { id = LS_FUNC_EQUAL or 11,       label = "a=b",    kind = "src_src" },
    { id = LS_FUNC_TIMER or 16,       label = "Timer",  kind = "timer" }
  }
end

-- ============================================================================
-- FUNKCJE SPECJALNE EDGETX SF1..SF16 (GLOS, RESET TIMEROW, BLOKADA GAZU)
-- ============================================================================
SF = {
  MAX = 16,
  SWITCHES = { { id = 0, label = "---" } },
  VAL_SOURCES = {},
  VAL_TELEM_FIRST = 0,
  FUNCS = {},
  SOUNDS = {
    [0]="Beep1", [1]="Beep2", [2]="Beep3", [3]="Warn1",
    [4]="Warn2", [5]="Cheep", [6]="Ratata", [7]="Tick",
    [8]="Siren", [9]="Ring", [10]="SciFi", [11]="Robot",
    [12]="Chirp", [13]="Tada", [14]="Crickt", [15]="AlmClk"
  },
  RESETS = {
    [0]="Timer 1", [1]="Timer 2", [2]="Timer 3", [3]="Flight", [4]="Telemetry"
  },
  TRACK_PRESETS = {
    "engoff", "engon", "throff", "thron", "lowbat", "tada",
    "flpon", "flpoff", "gearup", "geardn", "fm0", "fm1", "fm2"
  }
}

function SF.initDefs()
  SF.FUNCS = {
    { id = FUNC_OVERRIDE_CHANNEL or 0, kind = "override",
      nDE = "Gas-Sperre/Ovr", nEN = "Override CH", nPL = "Blokada/Ovr CH" },
    { id = FUNC_PLAY_TRACK or 11,      kind = "track",
      nDE = "Ansage (.wav)",  nEN = "Play Track",  nPL = "Glos: Sciezka" },
    { id = FUNC_PLAY_VALUE or 12,      kind = "value",
      nDE = "Wert ansagen",   nEN = "Play Value",  nPL = "Glos: Wartosc" },
    { id = FUNC_PLAY_SOUND or 10,      kind = "sound",
      nDE = "Ton (Sound)",    nEN = "Play Sound",  nPL = "Dzwiek (Sound)" },
    { id = FUNC_RESET or 3,            kind = "reset",
      nDE = "Reset Tmr/Tel",  nEN = "Reset Tmr/T", nPL = "Reset Tmr/Tel" },
    { id = FUNC_HAPTIC or 19,          kind = "haptic",
      nDE = "Vibration",      nEN = "Haptic",      nPL = "Wibracja (Hap)" }
  }
end

function SF.probeLists()
  -- 1. Przelaczniki dla SF: ---, ON, ONE, SA..SH, L01..L16, !L01..!L16
  SF.SWITCHES = { { id = 0, label = "---" } }
  local seen = { [0] = true }
  if getSwitchIndex then
    for _, spNm in ipairs({ "ON", "ONE" }) do
      local ok, sid = pcall(getSwitchIndex, spNm)
      if ok and type(sid) == "number" and sid ~= 0 and not seen[sid] then
        SF.SWITCHES[#SF.SWITCHES + 1] = { id = sid, label = spNm }
        seen[sid] = true
      end
    end
  end
  for _, sw in ipairs(MIX_SWITCHES) do
    if sw.id ~= 0 and not seen[sw.id] then
      SF.SWITCHES[#SF.SWITCHES + 1] = { id = sw.id, label = sw.label }
      seen[sw.id] = true
    end
  end

  -- 2. Zrodla dla Play Value: Timery T1..T3 + Sensory telemetrii + Drazki
  SF.VAL_SOURCES = {}
  SF.VAL_TELEM_FIRST = 0
  local seenSrc = {}
  if getFieldInfo then
    for tIdx = 1, 3 do
      local key = "timer" .. tostring(tIdx)
      local ok, fi = pcall(getFieldInfo, key)
      if ok and fi and fi.id and not seenSrc[fi.id] then
        if SF.VAL_TELEM_FIRST == 0 then SF.VAL_TELEM_FIRST = #SF.VAL_SOURCES + 1 end
        SF.VAL_SOURCES[#SF.VAL_SOURCES + 1] = {
          id = fi.id, key = key, label = "Tmr" .. tostring(tIdx), isTelem = true, isTimer = true
        }
        seenSrc[fi.id] = true
      end
    end
  end
  for _, s in ipairs(LS_SOURCES) do
    if s.isTelem and not seenSrc[s.id] then
      if SF.VAL_TELEM_FIRST == 0 then SF.VAL_TELEM_FIRST = #SF.VAL_SOURCES + 1 end
      SF.VAL_SOURCES[#SF.VAL_SOURCES + 1] = {
        id = s.id, key = s.key, label = s.label, isTelem = true, unit = s.unit, prec = s.prec
      }
      seenSrc[s.id] = true
    end
  end
  for _, s in ipairs(LS_SOURCES) do
    if (not s.isTelem) and not seenSrc[s.id] then
      SF.VAL_SOURCES[#SF.VAL_SOURCES + 1] = {
        id = s.id, key = s.key, label = s.label, isTelem = false, unit = "%", prec = 0
      }
      seenSrc[s.id] = true
    end
  end
end

function SF.canWrite()
  return (model ~= nil and model.setCustomFunction ~= nil)
end

function SF.getFuncMeta(funcId)
  local fid = funcId or 0
  for i, f in ipairs(SF.FUNCS) do
    if f.id == fid then return f, i end
  end
  return { id = fid, kind = "other", nDE = "ETX F" .. fid, nEN = "ETX F" .. fid, nPL = "ETX F" .. fid }, 0
end

function SF.funcLabel(meta)
  if tx and tx.langIdx == 2 then return meta.nEN end
  if tx and tx.langIdx == 3 then return meta.nPL end
  return meta.nDE
end

function SF.getSwitchLabel(swId)
  if not swId or swId == 0 then return "---" end
  for _, sw in ipairs(SF.SWITCHES) do
    if sw.id == swId then return sw.label end
  end
  if swId < 0 then
    for _, sw in ipairs(SF.SWITCHES) do
      if sw.id == -swId then return "!" .. sw.label end
    end
  end
  return etxGetSwitchLabel(swId)
end

function SF.findSwitchIndex(swId)
  local target = swId or 0
  for i, sw in ipairs(SF.SWITCHES) do
    if sw.id == target then return i end
  end
  if target < 0 then
    for i, sw in ipairs(SF.SWITCHES) do
      if sw.id == -target then return i end
    end
  end
  return 1
end

function SF.findValSource(srcId)
  if not srcId then return nil, 0 end
  for i, s in ipairs(SF.VAL_SOURCES) do
    if s.id == srcId then return s, i end
  end
  return nil, 0
end

function SF.formatValSource(srcId, withLive)
  if not srcId or srcId == 0 then return "---" end
  local obj = SF.findValSource(srcId)
  if not obj then return etxGetSourceLabel(srcId) end
  if not withLive then return obj.label end
  if obj.isTimer then
    local v = getValue(obj.key)
    if type(v) == "number" then
      local s = math.abs(math.floor(v))
      return string.format("%s %d:%02d", obj.label, math.floor(s / 60), s % 60)
    end
    return obj.label
  elseif obj.isTelem then
    local val = getValue(obj.key)
    if val ~= nil and (tx.telemLinkAlive or obj.key == "tx-voltage" or val ~= 0) then
      if obj.prec == 2 then return string.format("[T]%s %.2f%s", obj.label, val, obj.unit or "")
      elseif obj.prec == 1 then return string.format("[T]%s %.1f%s", obj.label, val, obj.unit or "")
      else return string.format("[T]%s %d%s", obj.label, math.floor(val + 0.5), obj.unit or "") end
    end
    return "[T]" .. obj.label
  end
  return obj.label
end

function SF.formatRepeat(repVal)
  local r = math.floor(repVal or 0)
  if r < 0 then return "!1x"
  elseif r == 0 then return "1x"
  else return tostring(r) .. "s" end
end

function SF.stepRepeat(cur, dir)
  local r = math.floor(cur or 0)
  if dir > 0 then
    if r < 0 then return 0
    elseif r < 10 then return r + 1
    else return math.min(60, r + 5) end
  else
    if r <= 0 then return -1
    elseif r <= 10 then return r - 1
    else return math.max(10, r - 5) end
  end
end

function SF.detectThrottleChIdx()
  for ch = 1, 16 do
    local o = etxGetOutput(ch)
    if o and o.name and #o.name > 0 then
      local up = string.upper(o.name)
      if string.find(up, "GAS", 1, true) or string.find(up, "THR", 1, true) or string.find(up, "GAZ", 1, true) then
        return ch - 1
      end
    end
  end
  return 2 -- Domyslnie CH3 (AETR/TAER)
end

function SF.get(idx)
  local i = math.max(1, math.min(SF.MAX, math.floor(idx or 1)))
  if model and model.getCustomFunction then
    local ok, cf = pcall(model.getCustomFunction, i - 1)
    if ok and type(cf) == "table" then
      cf.switch = cf.switch or 0
      cf.func   = cf.func or 0
      cf.value  = cf.value or 0
      cf.mode   = cf.mode or 0
      cf.param  = cf.param or 0
      cf.name   = cf.name or ""
      cf.active = cf.active or 0
      return cf, true
    end
  end
  if tx and tx.sfCache and tx.sfCache[i] then
    return tx.sfCache[i], false
  end
  local empty = { switch = 0, func = 0, value = 0, mode = 0, param = 0, name = "", active = 0 }
  if tx and tx.sfCache then tx.sfCache[i] = empty end
  return empty, false
end

function SF.set(idx, cfTbl)
  local i = math.max(1, math.min(SF.MAX, math.floor(idx or 1)))
  if not cfTbl then return false end
  local tbl = {
    switch = math.floor(cfTbl.switch or 0),
    func   = math.floor(cfTbl.func or 0),
    value  = math.floor(cfTbl.value or 0),
    mode   = math.floor(cfTbl.mode or 0),
    param  = math.floor(cfTbl.param or 0),
    name   = string.sub(cfTbl.name or "", 1, 8),
    active = math.floor(cfTbl.active or 0)
  }
  if tx and tx.sfCache then tx.sfCache[i] = tbl end
  if model and model.setCustomFunction then
    local ok = pcall(model.setCustomFunction, i - 1, tbl)
    if ok then
      tx.etxSyncTick = getTime()
      return true
    end
  end
  return false
end

function SF.clear(idx)
  return SF.set(idx, { switch = 0, func = 0, value = 0, mode = 0, param = 0, name = "", active = 0 })
end

function SF.countConfigured()
  local cnt = 0
  for i = 1, SF.MAX do
    local cf = SF.get(i)
    if cf and (cf.switch or 0) ~= 0 then cnt = cnt + 1 end
  end
  return cnt
end

function SF.initDefaultsForKind(cf, kind)
  if kind == "override" then
    cf.param  = SF.detectThrottleChIdx()
    cf.value  = -100
    cf.active = 1
    cf.mode   = 0
    cf.name   = ""
  elseif kind == "track" then
    cf.name   = "engoff"
    cf.active = 0
    cf.value  = 0
    cf.param  = 0
  elseif kind == "value" then
    local firstObj = SF.VAL_SOURCES[SF.VAL_TELEM_FIRST > 0 and SF.VAL_TELEM_FIRST or 1]
    cf.value  = firstObj and firstObj.id or 0
    cf.active = 0
    cf.param  = 0
  elseif kind == "sound" then
    cf.value  = 3 -- Warn1
    cf.active = 0
    cf.param  = 0
  elseif kind == "reset" then
    cf.value  = 0 -- Timer 1
    cf.active = 1
    cf.param  = 0
  elseif kind == "haptic" then
    cf.value  = 1
    cf.active = 0
    cf.param  = 0
  end
end

function SF.formatRow(idx, cf)
  local swId = cf.switch or 0
  if swId == 0 then
    return string.format("SF%02d  ---", idx), "---"
  end
  local isAct = etxIsSwitchActive(swId)
  local star = isAct and "*" or " "
  local swLbl = string.sub(SF.getSwitchLabel(swId), 1, 4)
  local meta = SF.getFuncMeta(cf.func)
  local desc, badge = "", ""
  if meta.kind == "override" then
    local chNum = (math.floor(cf.param or 0) % 16) + 1
    desc = string.format("CH%02d %+d%%", chNum, math.floor(cf.value or 0))
    badge = ((cf.active or 0) == 0) and tr("off") or (isAct and tr("on") or tr("btnArm"))
  elseif meta.kind == "track" then
    local tn = (cf.name and #cf.name > 0) and string.sub(cf.name, 1, 8) or "---"
    desc = L10N.sfPref[tx.langIdx or 1].trk .. tn
    badge = SF.formatRepeat(cf.active)
  elseif meta.kind == "value" then
    desc = L10N.sfPref[tx.langIdx or 1].val .. string.sub(SF.formatValSource(cf.value, false), 1, 8)
    badge = SF.formatRepeat(cf.active)
  elseif meta.kind == "sound" then
    desc = L10N.sfPref[tx.langIdx or 1].snd .. (SF.SOUNDS[cf.value or 0] or tostring(cf.value or 0))
    badge = SF.formatRepeat(cf.active)
  elseif meta.kind == "reset" then
    local rt = L10N.get(L10N.sfResets, cf.value or 0) or ("#" .. tostring(cf.value or 0))
    desc = L10N.sfPref[tx.langIdx or 1].rst .. rt
    badge = ((cf.active or 0) == 0) and tr("off") or tr("on")
  elseif meta.kind == "haptic" then
    desc = L10N.sfPref[tx.langIdx or 1].hap .. "P" .. tostring(math.floor(cf.value or 0))
    badge = SF.formatRepeat(cf.active)
  else
    desc = "ETX F" .. tostring(cf.func or 0)
    badge = ((cf.active or 0) ~= 0) and tr("on") or "---"
  end
  return string.format("SF%02d%s %-4s %s", idx, star, swLbl, desc), badge
end

function SF.testAction(cf)
  local meta = SF.getFuncMeta(cf.func)
  if meta.kind == "track" then
    local nm = (cf.name and #cf.name > 0) and string.lower(cf.name) or ""
    if #nm > 0 and playFile then
      local lc = (tx.langIdx == 1 and "de") or (tx.langIdx == 2 and "en") or "pl"
      local ok = pcall(playFile, "/SOUNDS/" .. lc .. "/" .. nm .. ".wav")
      if not ok then pcall(playFile, nm .. ".wav") end
    else
      playTone(1200, 80, 0)
    end
  elseif meta.kind == "value" then
    local obj = SF.findValSource(cf.value)
    if obj and playNumber then
      local val = getValue(obj.key)
      if type(val) == "number" then
        local prec = (obj.prec == 2) and PREC2 or ((obj.prec == 1) and PREC1 or 0)
        local mult = (obj.prec == 2) and 100 or ((obj.prec == 1) and 10 or 1)
        pcall(playNumber, math.floor(val * mult + 0.5), 0, prec)
        return
      end
    end
    playTone(1500, 70, 0)
  elseif meta.kind == "sound" then
    local fBase = 700 + ((cf.value or 0) % 16) * 110
    playTone(fBase, 90, 0)
  elseif meta.kind == "haptic" then
    if playHaptic then playHaptic(25 + ((cf.value or 0) % 4) * 15, 0) else playTone(400, 80, 0) end
  end
end

-- ============================================================================
-- ZMIENNE GLOBALNE EDGETX GV1..GV9 + KODOWANIE WAG MIKSERA (GV1_LARGE = 1024)
-- ============================================================================
local GV = {
  MAX      = 9,
  BASE     = 1024, -- EdgeTX GV1_LARGE: GV1..9 = 1024..1032, -GV1..-9 = -1025..-1033
  INH_FM0  = 1025, -- EdgeTX GVAR_MAX + 1 = dziedziczenie z FM0 w FM1..FM8
  STEPS    = { 1, 5, 10 }
}

function GV.canWrite()
  return (model ~= nil and model.setGlobalVariable ~= nil)
end

function GV.getName(gvNum)
  if model and model.getGlobalVariableDetails then
    local ok, det = pcall(model.getGlobalVariableDetails, gvNum - 1)
    if ok and type(det) == "table" and det.name and #det.name > 0 then
      return string.sub(det.name, 1, 3)
    end
  end
  return ""
end

function GV.getRaw(gvNum, fmIdx)
  local g = math.max(1, math.min(GV.MAX, math.floor(gvNum or 1)))
  local f = math.max(0, math.min(8, math.floor(fmIdx or 0)))
  if model and model.getGlobalVariable then
    local ok, val = pcall(model.getGlobalVariable, g - 1, f)
    if ok and type(val) == "number" then
      return math.floor(val), true
    end
  end
  if tx and tx.gvCache and tx.gvCache[f] and tx.gvCache[f][g] ~= nil then
    return tx.gvCache[f][g], false
  end
  return 0, false
end

function GV.isInherited(rawVal, fmIdx)
  local f = math.floor(fmIdx or 0)
  local v = math.floor(rawVal or 0)
  if f > 0 and v > 1024 then
    local srcFm = v - 1025
    if srcFm >= f then srcFm = srcFm + 1 end
    if srcFm < 0 then srcFm = 0 elseif srcFm > 8 then srcFm = 8 end
    return true, srcFm
  end
  return false, f
end

function GV.getEffective(gvNum, fmIdx)
  local f = math.max(0, math.min(8, math.floor(fmIdx or 0)))
  local raw = GV.getRaw(gvNum, f)
  local inh, srcFm = GV.isInherited(raw, f)
  if not inh then
    return math.max(-1024, math.min(1024, raw)), false, f
  end
  -- Rozwiaz lancuch dziedziczenia (max 4 kroki przeciw petlom)
  local curF = srcFm
  for _ = 1, 4 do
    local r2 = GV.getRaw(gvNum, curF)
    local inh2, nextF = GV.isInherited(r2, curF)
    if not inh2 then
      return math.max(-1024, math.min(1024, r2)), true, srcFm
    end
    curF = nextF
  end
  return 0, true, srcFm
end

function GV.set(gvNum, fmIdx, val)
  local g = math.max(1, math.min(GV.MAX, math.floor(gvNum or 1)))
  local f = math.max(0, math.min(8, math.floor(fmIdx or 0)))
  local v = math.floor(val or 0)
  if not (f > 0 and v >= 1025 and v <= 1033) then
    v = math.max(-1024, math.min(1024, v))
  end
  if tx and tx.gvCache then
    if not tx.gvCache[f] then tx.gvCache[f] = {} end
    tx.gvCache[f][g] = v
  end
  if model and model.setGlobalVariable then
    local ok = pcall(model.setGlobalVariable, g - 1, f, v)
    if ok then
      tx.etxSyncTick = getTime()
      return true
    end
  end
  return false
end

function GV.formatCell(gvNum, fmIdx)
  local eff, isInh, srcFm = GV.getEffective(gvNum, fmIdx)
  if isInh then
    return string.format("->FM%d (%+d)", srcFm, eff)
  end
  return string.format("%+d", eff)
end

function GV.countNonZero(fmIdx)
  local cnt = 0
  for g = 1, GV.MAX do
    local eff = GV.getEffective(g, fmIdx)
    if eff ~= 0 then cnt = cnt + 1 end
  end
  return cnt
end

function GV.decodeParam(w, defVal, allowSmall)
  local v = math.floor(w or defVal or 0)
  if v >= 1024 and v <= 1032 then
    return true, (v - 1024) + 1, false, 1024
  elseif v <= -1025 and v >= -1033 then
    return true, (-v - 1025) + 1, true, 1024
  elseif v >= 4096 and v <= 4104 then
    return true, (v - 4096) + 1, false, 4096
  elseif v <= -4097 and v >= -4105 then
    return true, (-v - 4097) + 1, true, 4096
  elseif allowSmall then
    if v >= 128 and v <= 136 then
      return true, (v - 128) + 1, false, 128
    elseif v <= -129 and v >= -137 then
      return true, (-v - 129) + 1, true, 128
    end
  end
  return false, v, false, GV.BASE
end

function GV.encodeWeight(gvNum, isNeg, base)
  local b = base or GV.BASE
  local idx = math.max(1, math.min(GV.MAX, math.floor(gvNum or 1))) - 1
  if isNeg then
    return -(b + 1 + idx)
  else
    return b + idx
  end
end

function GV.decodeWeight(w)
  return GV.decodeParam(w, 100, false)
end

function GV.formatParam(w, defVal, includeLive, allowSmall)
  local isGv, valOrNum, isNeg = GV.decodeParam(w, defVal, allowSmall)
  if isGv then
    local tag = (isNeg and "-GV" or "GV") .. tostring(valOrNum)
    if includeLive then
      local eff = GV.getEffective(valOrNum, tx and tx.etxFmIdx or 0)
      if isNeg then eff = -eff end
      return string.format("%s (%+d%%)", tag, eff)
    end
    return tag
  end
  return string.format("%+d%%", valOrNum)
end

function GV.formatWeight(w, includeLive)
  return GV.formatParam(w, 100, includeLive, false)
end

function GV.toggleParamMode(w, defVal, minV, maxV, zeroFallback, allowSmall)
  local isGv, valOrNum, isNeg = GV.decodeParam(w, defVal, allowSmall)
  if isGv then
    local eff = GV.getEffective(valOrNum, tx and tx.etxFmIdx or 0)
    if isNeg then eff = -eff end
    if eff == 0 and zeroFallback then eff = isNeg and -zeroFallback or zeroFallback end
    return math.max(minV, math.min(maxV, eff))
  else
    return GV.encodeWeight(1, valOrNum < 0, GV.BASE)
  end
end

function GV.cycleCurveGvMode(w)
  -- Cykl dla Diff/Expo pod klawiszem DIGI: % -> +GV1 -> -GV{n} -> %
  local isGv, valOrNum, isNeg, base = GV.decodeParam(w, 0, true)
  if not isGv then
    return GV.encodeWeight(1, false, GV.BASE)
  elseif not isNeg then
    return GV.encodeWeight(valOrNum, true, base)
  else
    local eff = -GV.getEffective(valOrNum, tx and tx.etxFmIdx or 0)
    return math.max(-100, math.min(100, eff))
  end
end

function GV.stepParam(w, dir, defVal, stepNum, minV, maxV, allowSmall)
  local isGv, valOrNum, isNeg, base = GV.decodeParam(w, defVal, allowSmall)
  if isGv then
    local nxt = ((valOrNum - 1 + dir) % GV.MAX) + 1
    return GV.encodeWeight(nxt, isNeg, base)
  else
    return math.max(minV, math.min(maxV, valOrNum + dir * stepNum))
  end
end

function GV.invertParam(w, defVal, allowSmall)
  local isGv, valOrNum, isNeg, base = GV.decodeParam(w, defVal, allowSmall)
  if isGv then
    return GV.encodeWeight(valOrNum, not isNeg, base)
  else
    return -valOrNum
  end
end

function GV.toggleWeightMode(w)
  return GV.toggleParamMode(w, 100, -125, 125, 100, false)
end

function GV.stepWeight(w, dir)
  return GV.stepParam(w, dir, 100, 5, -125, 125, false)
end

function GV.invertWeight(w)
  return GV.invertParam(w, 100, false)
end

function GV.resolveParam(w, defVal, allowSmall, minV, maxV)
  local isGv, valOrNum, isNeg = GV.decodeParam(w, defVal, allowSmall)
  local res
  if isGv then
    res = GV.getEffective(valOrNum, tx and tx.etxFmIdx or 0)
    if isNeg then res = -res end
  else
    res = valOrNum
  end
  if minV and res < minV then res = minV end
  if maxV and res > maxV then res = maxV end
  return res
end

-- ============================================================================
-- FAILSAFE EDGETX (MODULY INT/EXT RF + TABELA KANALOW CH1..CH16)
-- ============================================================================
local FS = {
  HOLD     = 2000,
  NOPULSE  = 2001,
  MODES    = { [0]="Not Set", [1]="Hold", [2]="Custom", [3]="No Pulses", [4]="Receiver" },
  SHORT_M  = { [0]="NoSet",   [1]="Hold", [2]="Custm",  [3]="NoPls",     [4]="Rx" },
  MOD_TYPE = {
    [0]="OFF", [1]="PPM", [2]="XJT", [3]="ISRM", [4]="DSM2",
    [5]="CRSF", [6]="MULTI", [7]="R9M", [8]="SBUS", [9]="XJTL",
    [10]="R9ML", [11]="R9MP", [13]="Ghost", [14]="AFH2", [15]="AFH3"
  }
}

function FS.canWriteModule()
  return (model ~= nil and model.getModule ~= nil and model.setModule ~= nil)
end

function FS.hasNativeChannels()
  return (model ~= nil and model.getFailsafe ~= nil and model.setFailsafe ~= nil)
end

function FS.getModule(modIdx)
  local m = (modIdx == 1) and 1 or 0
  if model and model.getModule then
    local ok, tbl = pcall(model.getModule, m)
    if ok and type(tbl) == "table" then
      return tbl, true
    end
  end
  return { Type = 0, failsafeMode = 0, channelsStart = 0, channelsCount = 16 }, false
end

function FS.getModuleTypeLabel(modTbl)
  local t = modTbl and (modTbl.Type or modTbl.type) or 0
  return FS.MOD_TYPE[t] or ("T" .. tostring(t))
end

function FS.getMode(modIdx)
  local m = (modIdx == 1) and 1 or 0
  local tbl, ok = FS.getModule(m)
  if ok and tbl.failsafeMode ~= nil then
    return math.floor(tbl.failsafeMode) % 5
  end
  if tx and tx.fsModeCache and tx.fsModeCache[m] ~= nil then
    return tx.fsModeCache[m]
  end
  return 0
end

function FS.setMode(modIdx, newMode)
  local m = (modIdx == 1) and 1 or 0
  local nm = math.floor(newMode or 0) % 5
  if tx and tx.fsModeCache then tx.fsModeCache[m] = nm end
  if model and model.getModule and model.setModule then
    local ok1, tbl = pcall(model.getModule, m)
    if ok1 and type(tbl) == "table" then
      tbl.failsafeMode = nm
      local ok2 = pcall(model.setModule, m, tbl)
      if ok2 then
        tx.etxSyncTick = getTime()
        return true
      end
    end
  end
  return false
end

function FS.detectActiveModule()
  local m0, ok0 = FS.getModule(0)
  if ok0 and ((m0.Type or m0.type or 0) ~= 0) then return 0 end
  local m1, ok1 = FS.getModule(1)
  if ok1 and ((m1.Type or m1.type or 0) ~= 0) then return 1 end
  return 0
end

function FS.summaryTag()
  local mIdx = (tx and tx.fsModIdx) or 0
  local md = FS.getMode(mIdx)
  return L10N.get(L10N.fsShort, md) or "---"
end

function FS.getChannel(ch)
  local c = math.max(1, math.min(16, math.floor(ch or 1)))
  if FS.hasNativeChannels() then
    local ok, val = pcall(model.getFailsafe, c - 1)
    if ok and type(val) == "number" then
      if val == 2000 or val == 2001 then return val end
      if val > 1000 then return FS.HOLD end
      if val < -1000 then return FS.NOPULSE end
      return math.max(-100, math.min(100, math.floor((val / 10.24) + (val >= 0 and 0.5 or -0.5))))
    end
  end
  if tx and tx.fsCh and tx.fsCh[c] ~= nil then
    return tx.fsCh[c]
  end
  return FS.HOLD
end

function FS.setChannel(ch, val, skipSd)
  local c = math.max(1, math.min(16, math.floor(ch or 1)))
  local v = math.floor(val or FS.HOLD)
  if v ~= FS.HOLD and v ~= FS.NOPULSE then
    v = math.max(-100, math.min(100, v))
  end
  if tx and tx.fsCh then tx.fsCh[c] = v end
  if FS.hasNativeChannels() then
    local raw = v
    if v ~= FS.HOLD and v ~= FS.NOPULSE then
      raw = math.floor(v * 10.24 + (v >= 0 and 0.5 or -0.5))
    end
    local ok = pcall(model.setFailsafe, c - 1, raw)
    if ok then tx.etxSyncTick = getTime() end
  end
  if not skipSd then
    tx.dirtyFs = true
    tx.dirtyFsTick = getTime()
  end
  return true
end

function FS.formatValue(v)
  local fv = L10N.fsVal[tx and tx.langIdx or 1] or L10N.fsVal[1]
  if v == FS.HOLD then return fv.hold
  elseif v == FS.NOPULSE then return fv.nopls
  else return string.format("%+d%%", math.floor(v or 0)) end
end

function FS.cycleSpecial(curVal)
  if curVal == FS.HOLD then return FS.NOPULSE
  elseif curVal == FS.NOPULSE then return 0
  else return FS.HOLD end
end

function FS.stepChannel(curVal, dir)
  if curVal == FS.HOLD or curVal == FS.NOPULSE then
    return (dir >= 0) and 0 or -100
  end
  return math.max(-100, math.min(100, math.floor(curVal or 0) + dir * 5))
end

local function etxGetLsFuncMeta(funcId)
  local fid = funcId or 0
  for i, f in ipairs(LS_FUNCS) do
    if f.id == fid then return f, i end
  end
  return { id = fid, label = "F" .. tostring(fid), kind = "other" }, 1
end

local function etxGetLogicalSwitch(idx)
  if model and model.getLogicalSwitch then
    local ok, ls = pcall(model.getLogicalSwitch, idx - 1)
    if ok and ls then return ls end
  end
  return { func = 0, v1 = 0, v2 = 0, v3 = 0, ["and"] = 0, delay = 0, duration = 0 }
end

local function etxSetLogicalSwitch(idx, lsTbl)
  if not (model and model.setLogicalSwitch) then return false end
  local ok = pcall(model.setLogicalSwitch, idx - 1, lsTbl)
  if ok then tx.etxSyncTick = getTime() end
  return ok
end

local function etxIsLogicalSwitchActive(idx)
  local lid = LOGIC_SW_IDS[idx]
  if lid then return etxIsSwitchActive(lid) end
  return false
end

local function etxCountConfiguredLogicalSwitches()
  local cnt = 0
  for i = 1, 16 do
    local ls = etxGetLogicalSwitch(i)
    if ls and (ls.func or 0) ~= (LS_FUNC_NONE or 0) then cnt = cnt + 1 end
  end
  return cnt
end

local function etxFindLsSourceObj(srcId)
  if not srcId then return nil, 0 end
  for i, s in ipairs(LS_SOURCES) do
    if s.id == srcId then return s, i end
  end
  return nil, 0
end

local function etxGetLsSourceLabel(srcId)
  if not srcId or srcId == 0 then return "---" end
  local obj = etxFindLsSourceObj(srcId)
  if obj then return obj.label end
  return etxGetSourceLabel(srcId)
end

local function etxFormatLsLiveSource(srcId)
  local obj = etxFindLsSourceObj(srcId)
  if not obj then return etxGetSourceLabel(srcId) end
  if obj.isTelem then
    local val = getValue(obj.key)
    local live = (val ~= nil) and (tx.telemLinkAlive or obj.key == "tx-voltage" or val ~= 0)
    if live then
      if obj.prec == 2 then
        return string.format("[T]%s %.2f%s", obj.label, val, obj.unit)
      elseif obj.prec == 1 then
        return string.format("[T]%s %.1f%s", obj.label, val, obj.unit)
      else
        return string.format("[T]%s %d%s", obj.label, math.floor(val + 0.5), obj.unit)
      end
    else
      return "[T]" .. obj.label .. " (-.-)"
    end
  end
  return obj.label
end

local function etxFormatLsV2(v1SrcId, rawV2)
  local v = math.floor(rawV2 or 0)
  local obj = etxFindLsSourceObj(v1SrcId)
  if obj and obj.isTelem then
    if obj.prec == 2 then
      return string.format("%.2f%s", v / 100.0, obj.unit)
    elseif obj.prec == 1 then
      return string.format("%.1f%s", v / 10.0, obj.unit)
    else
      return string.format("%d%s", v, obj.unit)
    end
  end
  return string.format("%+d%%", v)
end

local function etxFormatLsSummary(ls)
  if not ls then return "---" end
  local meta = etxGetLsFuncMeta(ls.func)
  if meta.kind == "none" then return "---" end
  if meta.kind == "sw_sw" then
    return string.format("%-5s %s %s", meta.label, etxGetSwitchLabel(ls.v1), etxGetSwitchLabel(ls.v2))
  elseif meta.kind == "src_val" then
    return string.format("%-4s %s %s", meta.label, etxGetLsSourceLabel(ls.v1), etxFormatLsV2(ls.v1, ls.v2))
  elseif meta.kind == "src_src" then
    return string.format("%-4s %s %s", meta.label, etxGetLsSourceLabel(ls.v1), etxGetLsSourceLabel(ls.v2))
  elseif meta.kind == "timer" then
    return string.format("Timer %.1f/%.1fs", (ls.v1 or 0) / 10.0, (ls.v2 or 0) / 10.0)
  else
    return string.format("%s %d %d", meta.label, math.floor(ls.v1 or 0), math.floor(ls.v2 or 0))
  end
end

-- Skanowanie wszystkich aktywnych mikserow EdgeTX na CH1..CH16
local function etxListAllMixes()
  local list = {}
  if not (model and model.getMixesCount and model.getMix) then return list end
  for ch = 0, 15 do
    local okc, cnt = pcall(model.getMixesCount, ch)
    if okc and cnt and cnt > 0 then
      for ln = 0, cnt - 1 do
        local okm, mx = pcall(model.getMix, ch, ln)
        if okm and mx and mx.name ~= "_PTX_" then
          list[#list + 1] = { ch = ch + 1, chIdx = ch, line = ln, mix = mx }
        end
      end
    end
  end
  return list
end

-- Atomowy zapis linii miksera EdgeTX (insert at line -> delete at line+1)
local function etxSaveMix(chIdx, lineIdx, mixTbl)
  if not (model and model.insertMix and model.deleteMix) then return false end
  local ok = pcall(model.insertMix, chIdx, lineIdx, mixTbl)
  if ok then
    pcall(model.deleteMix, chIdx, lineIdx + 1)
    tx.etxSyncTick = getTime()
    return true
  end
  return false
end

local function etxDeleteMix(chIdx, lineIdx)
  if not (model and model.deleteMix) then return false end
  local ok = pcall(model.deleteMix, chIdx, lineIdx)
  if ok then tx.etxSyncTick = getTime() end
  return ok
end

-- ============================================================================
-- OPERACJE NA KOLEJNOSCI I DUPLIKOWANIU LINII MIKSERA EDGETX (MIXOP)
-- ============================================================================
local MIXOP = { MAX_TOTAL = 64 }

function MIXOP.clone(mx)
  local copy = {}
  if type(mx) == "table" then
    for k, v in pairs(mx) do copy[k] = v end
  end
  return copy
end

function MIXOP.channelCount(chIdx)
  if not (model and model.getMixesCount) then return 0 end
  local ok, cnt = pcall(model.getMixesCount, chIdx)
  return (ok and type(cnt) == "number" and cnt > 0) and cnt or 0
end

function MIXOP.countTotal()
  local total = 0
  for ch = 0, 15 do
    total = total + MIXOP.channelCount(ch)
  end
  return total
end

function MIXOP.findListIndex(list, chIdx, lineIdx)
  if not list then return 0 end
  for i, item in ipairs(list) do
    if item.chIdx == chIdx and item.line == lineIdx then return i end
  end
  return 0
end

function MIXOP.duplicate(chIdx, lineIdx)
  if not (model and model.getMix and model.insertMix) then return false, chIdx, lineIdx end
  if MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return false, chIdx, lineIdx end
  local okm, mx = pcall(model.getMix, chIdx, lineIdx)
  if not okm or type(mx) ~= "table" then return false, chIdx, lineIdx end
  local clone = MIXOP.clone(mx)
  local newLine = lineIdx + 1
  local oki = pcall(model.insertMix, chIdx, newLine, clone)
  if oki then
    tx.etxSyncTick = getTime()
    return true, chIdx, newLine
  end
  return false, chIdx, lineIdx
end

function MIXOP.move(chIdx, lineIdx, delta)
  if not (model and model.getMix and model.insertMix and model.deleteMix) then return false, chIdx, lineIdx end
  local cnt = MIXOP.channelCount(chIdx)
  if cnt <= 0 or lineIdx < 0 or lineIdx >= cnt then return false, chIdx, lineIdx end

  local dstCh, insPos, delPos, finalLine
  if delta < 0 then
    if lineIdx > 0 then
      dstCh     = chIdx
      insPos    = lineIdx - 1
      delPos    = lineIdx + 1
      finalLine = lineIdx - 1
    elseif chIdx > 0 then
      dstCh     = chIdx - 1
      local dCnt = MIXOP.channelCount(dstCh)
      insPos    = dCnt
      delPos    = lineIdx
      finalLine = dCnt
    else
      return false, chIdx, lineIdx
    end
  else
    if lineIdx < cnt - 1 then
      dstCh     = chIdx
      insPos    = lineIdx + 2
      delPos    = lineIdx
      finalLine = lineIdx + 1
    elseif chIdx < 15 then
      dstCh     = chIdx + 1
      insPos    = 0
      delPos    = lineIdx
      finalLine = 0
    else
      return false, chIdx, lineIdx
    end
  end

  local okm, mx = pcall(model.getMix, chIdx, lineIdx)
  if not okm or type(mx) ~= "table" then return false, chIdx, lineIdx end
  local clone = MIXOP.clone(mx)

  -- Metoda 1 (bezpieczna atomowo): najpierw wstaw kopie w docelowym miejscu, potem usun stara linie
  local oki = pcall(model.insertMix, dstCh, insPos, clone)
  if oki then
    pcall(model.deleteMix, chIdx, delPos)
    tx.etxSyncTick = getTime()
    return true, dstCh, finalLine
  end

  -- Metoda 2 (fallback przy pelnej tablicy 64 mikserow): usun stara linie, aby zwolnic 1 slot, i wstaw
  local okd = pcall(model.deleteMix, chIdx, lineIdx)
  if okd then
    local oki2 = pcall(model.insertMix, dstCh, finalLine, clone)
    if oki2 then
      tx.etxSyncTick = getTime()
      return true, dstCh, finalLine
    else
      -- Awaryjne przywrocenie na pierwotne miejsce
      pcall(model.insertMix, chIdx, lineIdx, clone)
    end
  end
  return false, chIdx, lineIdx
end

-- ============================================================================
-- DIGI-EINSTELLER (S1 / S2 LIVE TUNING) + SERWO TESTLAUF & ABGLEICHHILFE
-- ============================================================================
local DIGI = {
  slots = {
    { kind = "NONE", id = 1, sub = 0, fld = 1, step = 1, lastRaw = 0 },
    { kind = "NONE", id = 1, sub = 0, fld = 1, step = 1, lastRaw = 0 }
  },
  KINDS      = { "NONE", "GV", "GEBER", "MIX", "SERVO" },
  GEBER_LBL  = { "D/R", "Expo", "Offs" },
  MIX_LBL    = { "W", "Off" },
  SERVO_LBL  = { "Sub", "Min", "Max" },
  STEPS      = { 1, 2, 5 },
  arming     = false,
  armTarget  = nil,
  armRaw1    = 0,
  armRaw2    = 0,
  popupTick  = 0,
  popupSlot  = 1,
  popupTitle = "",
  popupValStr = "",
  popupNorm  = 0,
  lastWriteTick = 0,
  lastActSlot = 0,
  selSlot    = 1,
  dirty      = false,
  dirtyTick  = 0
}

function DIGI.countActive()
  local c = 0
  for k = 1, 2 do
    if DIGI.slots[k].kind ~= "NONE" then c = c + 1 end
  end
  return c
end

function DIGI.syncLastRaw()
  DIGI.slots[1].lastRaw = getValue(HW.pot1Key) or 0
  DIGI.slots[2].lastRaw = getValue(HW.pot2Key) or 0
end

function DIGI.markDirty()
  DIGI.dirty = true
  DIGI.dirtyTick = getTime()
end

function DIGI.clearSlot(k)
  local s = DIGI.slots[k]
  if not s then return end
  s.kind = "NONE"; s.id = 1; s.sub = 0; s.fld = 1; s.step = 1
  DIGI.markDirty()
end

function DIGI.assignSlot(k, tgt)
  local s = DIGI.slots[k]
  if not (s and tgt) then return end
  s.kind = tgt.kind or "NONE"
  s.id   = tgt.id or 1
  s.sub  = tgt.sub or 0
  s.fld  = tgt.fld or 1
  s.step = tgt.step or 1
  s.lastRaw = getValue(k == 1 and HW.pot1Key or HW.pot2Key) or 0
  DIGI.arming = false
  DIGI.armTarget = nil
  DIGI.markDirty()
end

function DIGI.getTargetLabel(s)
  if not s or s.kind == "NONE" then return "---" end
  if s.kind == "GV" then
    local gNm = GV.getName(s.id)
    return "GV" .. tostring(s.id) .. ((#gNm > 0) and (" " .. gNm) or "")
  elseif s.kind == "GEBER" then
    local a = tx.axes[s.id] or tx.axes[1]
    return string.upper(a.src) .. " " .. (L10N.get(L10N.digiGeber, s.fld) or "D/R")
  elseif s.kind == "MIX" then
    return string.format("CH%02d L%d %s", (s.id or 0) + 1, (s.sub or 0) + 1, L10N.get(L10N.digiMix, s.fld) or "W")
  elseif s.kind == "SERVO" then
    return string.format("CH%02d %s", s.id or 1, L10N.get(L10N.digiServo, s.fld) or "Sub")
  end
  return "---"
end

function DIGI.readDisplay(s)
  if not s or s.kind == "NONE" then return "---", 0 end
  if s.kind == "GV" then
    local v = GV.getEffective(s.id, tx.etxFmIdx or 0)
    return string.format("%+d", v), math.max(-100, math.min(100, v))
  elseif s.kind == "GEBER" then
    local a = tx.axes[s.id]
    if not a then return "---", 0 end
    local inpIdx = etxFindInputForStick(a.src)
    if not inpIdx then return "---", 0 end
    local _, inp = PRO.inpGetLine(inpIdx, s.sub or 0)
    if not inp then return "---", 0 end
    if s.fld == 1 then
      local v = GV.resolveParam(inp.weight, 100, false, -125, 125)
      return GV.formatWeight(inp.weight, false) .. ((GV.decodeParam(inp.weight, 100, false)) and string.format("(%+d)", v) or ""), math.max(-100, math.min(100, v))
    elseif s.fld == 2 then
      local rawE = (inp.curveType == 1) and (inp.curveValue or 0) or 0
      local v = GV.resolveParam(rawE, 0, true, -100, 100)
      return GV.formatParam(rawE, 0, false, true) .. ((GV.decodeParam(rawE, 0, true)) and string.format("(%+d)", v) or ""), v
    else
      local v = GV.resolveParam(inp.offset, 0, false, -100, 100)
      return GV.formatParam(inp.offset, 0, false, false) .. ((GV.decodeParam(inp.offset, 0, false)) and string.format("(%+d)", v) or ""), v
    end
  elseif s.kind == "MIX" then
    if not (model and model.getMix) then return "---", 0 end
    local okm, mx = pcall(model.getMix, s.id, s.sub)
    if not okm or not mx then return "---", 0 end
    if s.fld == 1 then
      local v = GV.resolveParam(mx.weight, 100, false, -125, 125)
      return GV.formatWeight(mx.weight, false) .. ((GV.decodeParam(mx.weight, 100, false)) and string.format("(%+d)", v) or ""), math.max(-100, math.min(100, v))
    else
      local v = GV.resolveParam(mx.offset, 0, false, -100, 100)
      return GV.formatParam(mx.offset, 0, false, false) .. ((GV.decodeParam(mx.offset, 0, false)) and string.format("(%+d)", v) or ""), v
    end
  elseif s.kind == "SERVO" then
    local o = etxGetOutput(s.id)
    if s.fld == 1 then
      local v = (o.offset or 0) / 10.0
      return string.format("%+.1f%%", v), math.max(-100, math.min(100, v))
    elseif s.fld == 2 then
      local v = math.floor((o.min or -1000) / 10.0 + 0.5)
      return string.format("%+d%%", v), math.max(-100, math.min(100, v))
    else
      local v = math.floor((o.max or 1000) / 10.0 + 0.5)
      return string.format("%+d%%", v), math.max(-100, math.min(100, v))
    end
  end
  return "---", 0
end

function DIGI.formatTopBar(slotIdx)
  local s = DIGI.slots[slotIdx]
  if not s or s.kind == "NONE" then
    local p = math.floor(((getValue(slotIdx == 1 and HW.pot1Key or HW.pot2Key) or 0) / 1024.0) * 100)
    return "S" .. tostring(slotIdx) .. ":" .. tostring(p) .. "%"
  end
  local vStr = DIGI.readDisplay(s)
  if s.kind == "GV" then
    return string.format("S%d:GV%d %s", slotIdx, s.id, vStr)
  elseif s.kind == "GEBER" then
    local a = tx.axes[s.id] or tx.axes[1]
    return string.format("S%d:%s %s", slotIdx, string.sub(string.upper(a.src), 1, 3), vStr)
  elseif s.kind == "MIX" then
    return string.format("S%d:C%02d %s", slotIdx, (s.id or 0) + 1, vStr)
  elseif s.kind == "SERVO" then
    return string.format("S%d:S%02d %s", slotIdx, s.id or 1, vStr)
  end
  return "S" .. tostring(slotIdx)
end

function DIGI.applyDelta(slotIdx, dir)
  local s = DIGI.slots[slotIdx]
  if not s or s.kind == "NONE" then return false end
  local stp = s.step or 1
  local changed = false
  local fm = tx.etxFmIdx or 0

  if s.kind == "GV" then
    local cur = GV.getEffective(s.id, fm)
    local nxt = math.max(-1024, math.min(1024, cur + dir * stp))
    if nxt ~= cur then changed = GV.set(s.id, fm, nxt) end
  elseif s.kind == "GEBER" then
    local a = tx.axes[s.id]
    if a then
      local inpIdx = etxFindInputForStick(a.src)
      local ln, inp = PRO.inpGetLine(inpIdx, s.sub or 0)
      if inpIdx and inp then
        if s.fld == 1 then
          local isGv, gNum, isNeg = GV.decodeParam(inp.weight, 100, false)
          if isGv then
            local cur = GV.getEffective(gNum, fm)
            changed = GV.set(gNum, fm, math.max(-1024, math.min(1024, cur + (isNeg and -dir or dir) * stp)))
          else
            inp.weight = math.max(10, math.min(100, math.floor(inp.weight or 100) + dir * stp))
            changed = etxSaveInput(inpIdx, inp, ln)
          end
        elseif s.fld == 2 then
          local rawE = (inp.curveType == 1) and (inp.curveValue or 0) or 0
          local isGv, gNum, isNeg = GV.decodeParam(rawE, 0, true)
          if isGv then
            local cur = GV.getEffective(gNum, fm)
            changed = GV.set(gNum, fm, math.max(-1024, math.min(1024, cur + (isNeg and -dir or dir) * stp)))
          else
            inp.curveType = 1
            inp.curveValue = math.max(-100, math.min(100, math.floor(rawE) + dir * stp))
            changed = etxSaveInput(inpIdx, inp, ln)
          end
        else
          local isGv, gNum, isNeg = GV.decodeParam(inp.offset, 0, false)
          if isGv then
            local cur = GV.getEffective(gNum, fm)
            changed = GV.set(gNum, fm, math.max(-1024, math.min(1024, cur + (isNeg and -dir or dir) * stp)))
          else
            inp.offset = math.max(-100, math.min(100, math.floor(inp.offset or 0) + dir * stp))
            changed = etxSaveInput(inpIdx, inp, ln)
          end
        end
      end
    end
  elseif s.kind == "MIX" then
    if model and model.getMix then
      local okm, mx = pcall(model.getMix, s.id, s.sub)
      if okm and mx then
        if s.fld == 1 then
          local isGv, gNum, isNeg = GV.decodeParam(mx.weight, 100, false)
          if isGv then
            local cur = GV.getEffective(gNum, fm)
            changed = GV.set(gNum, fm, math.max(-1024, math.min(1024, cur + (isNeg and -dir or dir) * stp)))
          else
            mx.weight = math.max(-125, math.min(125, math.floor(mx.weight or 100) + dir * stp))
            changed = etxSaveMix(s.id, s.sub, mx)
          end
        else
          local isGv, gNum, isNeg = GV.decodeParam(mx.offset, 0, false)
          if isGv then
            local cur = GV.getEffective(gNum, fm)
            changed = GV.set(gNum, fm, math.max(-1024, math.min(1024, cur + (isNeg and -dir or dir) * stp)))
          else
            mx.offset = math.max(-100, math.min(100, math.floor(mx.offset or 0) + dir * stp))
            changed = etxSaveMix(s.id, s.sub, mx)
          end
        end
      end
    end
  elseif s.kind == "SERVO" then
    local o = etxGetOutput(s.id)
    if s.fld == 1 then
      o.offset = math.max(-1000, math.min(1000, (o.offset or 0) + dir * stp * 5))
      changed = etxSetOutput(s.id, o)
    elseif s.fld == 2 then
      o.min = math.max(-1500, math.min(-100, (o.min or -1000) + dir * stp * 10))
      changed = etxSetOutput(s.id, o)
    else
      o.max = math.max(100, math.min(1500, (o.max or 1000) + dir * stp * 10))
      changed = etxSetOutput(s.id, o)
    end
  end

  if changed then
    local vStr, norm = DIGI.readDisplay(s)
    DIGI.popupTick = getTime()
    DIGI.popupSlot = slotIdx
    DIGI.lastActSlot = slotIdx
    DIGI.popupTitle = DIGI.getTargetLabel(s)
    DIGI.popupValStr = vStr
    DIGI.popupNorm = norm
    if tx.sounds.drehscheibe then playTone(1350, 14, 0) end
  end
  return changed
end

function DIGI.tryStartArmFromMenu()
  local tgt = nil
  if tx.menu == "SETUP" and tx.sub == "GV_DETAIL" and tx.cursor >= 4 and tx.cursor <= 12 then
    tgt = { kind = "GV", id = tx.selGv, sub = 0, fld = 1, step = 1 }
  elseif tx.menu == "GEBER" and tx.sub == "DETAIL" and tx.cursor >= 4 and tx.cursor <= 6 then
    tgt = { kind = "GEBER", id = tx.selAxis, sub = tx.selInpLine or 0, fld = tx.cursor - 3, step = 2 }
  elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.selMixEntry and (tx.cursor == 4 or tx.cursor == 5) then
    tgt = { kind = "MIX", id = tx.selMixEntry.chIdx, sub = tx.selMixEntry.line, fld = tx.cursor - 3, step = 2 }
  elseif tx.menu == "SERVO" and tx.sub == "ABGLEICH" and (tx.cursor == 4 or tx.cursor == 5 or tx.cursor == 6) then
    tgt = { kind = "SERVO", id = tx.selServo, sub = 0, fld = tx.cursor - 3, step = 1 }
  end
  if not tgt then return false end
  tgt.label = DIGI.getTargetLabel(tgt)
  DIGI.armTarget = tgt
  DIGI.armRaw1 = getValue(HW.pot1Key) or 0
  DIGI.armRaw2 = getValue(HW.pot2Key) or 0
  DIGI.arming = true
  return true
end

function DIGI.tick()
  local now = getTime()
  if DIGI.arming and DIGI.armTarget then
    local r1 = getValue(HW.pot1Key) or 0
    local r2 = getValue(HW.pot2Key) or 0
    if math.abs(r1 - DIGI.armRaw1) >= 120 then
      DIGI.assignSlot(1, DIGI.armTarget)
      playTone(1400, 45, 0); playTone(2100, 65, 0)
    elseif math.abs(r2 - DIGI.armRaw2) >= 120 then
      DIGI.assignSlot(2, DIGI.armTarget)
      playTone(1400, 45, 0); playTone(2100, 65, 0)
    end
    return
  end

  if tx.screen == "INFO" and tx.digiUnlocked then
    if (now - DIGI.lastWriteTick) < 8 then return end
    for k = 1, 2 do
      local s = DIGI.slots[k]
      if s.kind ~= "NONE" then
        local raw = getValue(k == 1 and HW.pot1Key or HW.pot2Key) or 0
        local diff = raw - s.lastRaw
        if math.abs(diff) >= 36 then
          local dir = (diff > 0) and 1 or -1
          s.lastRaw = raw
          DIGI.lastWriteTick = now
          DIGI.applyDelta(k, dir)
          break
        end
      end
    end
  end
end

-- ============================================================================
-- SERWO TESTLAUF (AUTO-TEST) I ABGLEICHHILFE (KLAMROWANIE SERWA NA PUNKTACH)
-- ============================================================================
local SRVOPS = {
  TAG         = "_PTX_",
  clampActive = false,
  clampChIdx  = 0,
  clampVal    = 0,
  testActive  = false,
  testChIdx   = 0,
  testTime10  = 20, -- 2.0s (zakres 4..60 -> 0.4s..6.0s)
  testAmp     = 80, -- +/-80% (zakres 20..100%)
  testStartT  = 0,
  testLastUpd = 0,
  testCurPct  = 0
}

function SRVOPS.getMaxSourceId()
  for _, s in ipairs(MIX_SOURCES) do
    if s.label == "MAX" then return s.id end
  end
  if getFieldInfo then
    local ok1, f1 = pcall(getFieldInfo, "max")
    if ok1 and f1 and f1.id then return f1.id end
    local ok2, f2 = pcall(getFieldInfo, "MAX")
    if ok2 and f2 and f2.id then return f2.id end
  end
  return nil
end

function SRVOPS.findTagLine(chIdx)
  if not (model and model.getMixesCount and model.getMix) then return -1 end
  local cnt = MIXOP.channelCount(chIdx)
  for ln = cnt - 1, 0, -1 do
    local okm, mx = pcall(model.getMix, chIdx, ln)
    if okm and mx and mx.name == SRVOPS.TAG then
      return ln
    end
  end
  return -1
end

function SRVOPS.removeTagFromChannel(chIdx)
  if not (model and model.deleteMix) then return end
  local ln = SRVOPS.findTagLine(chIdx)
  while ln >= 0 do
    pcall(model.deleteMix, chIdx, ln)
    ln = SRVOPS.findTagLine(chIdx)
  end
end

function SRVOPS.cleanupAllTags()
  for ch = 0, 15 do
    SRVOPS.removeTagFromChannel(ch)
  end
  SRVOPS.clampActive = false
  SRVOPS.testActive = false
  SRVOPS.testCurPct = 0
  if tx then tx.servoClamped = false end
end

function SRVOPS.writeTempMix(chIdx, valPct)
  local maxId = SRVOPS.getMaxSourceId()
  if not maxId then return false end
  local w = math.max(-100, math.min(100, math.floor(valPct or 0)))
  local tbl = {
    source      = maxId,
    weight      = w,
    offset      = 0,
    curveType   = 0,
    curveValue  = 0,
    multiplex   = 2, -- Replace (=) przed stopniem wyjsciowym EdgeTX (zachowuje limity/subtrim/krzywa!)
    switch      = 0,
    flightModes = 0,
    slowUp      = 0,
    slowDown    = 0,
    delayUp     = 0,
    delayDown   = 0,
    name        = SRVOPS.TAG
  }
  local existing = SRVOPS.findTagLine(chIdx)
  if existing >= 0 then
    return etxSaveMix(chIdx, existing, tbl)
  else
    if MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return false end
    local pos = MIXOP.channelCount(chIdx)
    local ok = pcall(model.insertMix, chIdx, pos, tbl)
    if ok then tx.etxSyncTick = getTime() end
    return ok
  end
end

function SRVOPS.getAbgleichTargetX(ch, cur)
  if cur == 5 then return -100
  elseif cur == 6 then return 100
  elseif cur >= 10 then
    local _, ptsCount = etxGetChannelCurveInfo(ch)
    local p = cur - 9
    if ptsCount >= 2 and p >= 1 and p <= ptsCount then
      return math.floor(-100 + ((p - 1) / (ptsCount - 1)) * 200 + 0.5)
    end
  end
  return 0
end

function SRVOPS.stopClamp()
  if SRVOPS.clampActive then
    SRVOPS.removeTagFromChannel(SRVOPS.clampChIdx)
    SRVOPS.clampActive = false
    tx.servoClamped = false
  end
end

function SRVOPS.toggleClamp()
  if SRVOPS.clampActive then
    SRVOPS.stopClamp()
    return false
  end
  SRVOPS.stopTest()
  local ch = tx.selServo
  local xPct = SRVOPS.getAbgleichTargetX(ch, tx.cursor)
  if SRVOPS.writeTempMix(ch - 1, xPct) then
    SRVOPS.clampActive = true
    SRVOPS.clampChIdx = ch - 1
    SRVOPS.clampVal = xPct
    tx.servoClamped = true
    return true
  end
  return false
end

function SRVOPS.stopTest()
  if SRVOPS.testActive then
    SRVOPS.removeTagFromChannel(SRVOPS.testChIdx)
    SRVOPS.testActive = false
    SRVOPS.testCurPct = 0
  end
end

function SRVOPS.toggleTest()
  if SRVOPS.testActive then
    SRVOPS.stopTest()
    return false
  end
  SRVOPS.stopClamp()
  local chIdx = SRVOPS.testChIdx
  if SRVOPS.writeTempMix(chIdx, 0) then
    SRVOPS.testActive = true
    SRVOPS.testStartT = getTime()
    SRVOPS.testLastUpd = SRVOPS.testStartT
    SRVOPS.testCurPct = 0
    return true
  end
  return false
end

function SRVOPS.stopAll()
  SRVOPS.stopClamp()
  SRVOPS.stopTest()
end

function SRVOPS.tick()
  -- 1. Synchronizacja klamry Abgleichhilfe
  if SRVOPS.clampActive then
    if not (tx.screen == "MENU" and tx.menu == "SERVO" and tx.sub == "ABGLEICH") then
      SRVOPS.stopClamp()
    elseif SRVOPS.clampChIdx ~= (tx.selServo - 1) then
      SRVOPS.stopClamp()
    else
      local wantX = SRVOPS.getAbgleichTargetX(tx.selServo, tx.cursor)
      if wantX ~= SRVOPS.clampVal then
        SRVOPS.clampVal = wantX
        SRVOPS.writeTempMix(SRVOPS.clampChIdx, wantX)
      end
    end
  end

  -- 2. Generator fali trojkatnej dla Serwo Testlauf
  if SRVOPS.testActive then
    if not (tx.screen == "MENU" and tx.menu == "SERVO" and tx.sub == "TESTLAUF") then
      SRVOPS.stopTest()
    else
      local now = getTime()
      local period = math.max(20, SRVOPS.testTime10 * 20)
      local u = (((now - SRVOPS.testStartT) % period) / period) * 4.0
      local tri
      if u < 1.0 then tri = u
      elseif u < 3.0 then tri = 2.0 - u
      else tri = u - 4.0 end
      local newPct = math.floor(tri * SRVOPS.testAmp + 0.5)
      if (now - SRVOPS.testLastUpd) >= 6 and math.abs(newPct - SRVOPS.testCurPct) >= 2 then
        SRVOPS.testLastUpd = now
        SRVOPS.testCurPct = newPct
        SRVOPS.writeTempMix(SRVOPS.testChIdx, newPct)
      end
    end
  end
end

-- ============================================================================
-- GAS NOT-AUS & HOCHLAUFZEIT (PROFI TX MASTER EDITION -> EDGETX SF + MIX + CV)
-- ============================================================================
local GAS = {
  chIdx    = 2,     -- 0..15 (domyslnie wykrywane z nazwy Gas/Thr/Gaz lub CH3)
  cntrMode = false  -- false = FLUG (-100%), true = CNTR (0% dla pojazdow/lodzi)
}

function GAS.init()
  GAS.chIdx = SF.detectThrottleChIdx()
  local _, cf = GAS.findOverrideSlot(GAS.chIdx)
  if cf then
    GAS.cntrMode = (math.abs(math.floor(cf.value or -100)) < 25)
  else
    local nm = string.upper(tx.etxModelName or "")
    GAS.cntrMode = (string.find(nm, "SCHIFF", 1, true) ~= nil or string.find(nm, "BOOT", 1, true) ~= nil or string.find(nm, "PANZER", 1, true) ~= nil or string.find(nm, "FAHR", 1, true) ~= nil)
  end
end

function GAS.findOverrideSlot(chIdx)
  local ovrFunc = FUNC_OVERRIDE_CHANNEL or 0
  for i = 1, SF.MAX do
    local cf = SF.get(i)
    if cf and (cf.switch or 0) ~= 0 and (cf.func or 0) == ovrFunc and (math.floor(cf.param or 0) % 16) == chIdx then
      return i, cf
    end
  end
  return nil, nil
end

function GAS.findFreeSfSlot()
  for i = 1, SF.MAX do
    local cf = SF.get(i)
    if cf and (cf.switch or 0) == 0 then return i end
  end
  return SF.MAX
end

function GAS.getNotAusInfo()
  local slot, cf = GAS.findOverrideSlot(GAS.chIdx)
  if slot and cf then
    local swId = cf.switch or 0
    local isAct = (swId ~= 0) and ((cf.active or 0) ~= 0) and etxIsSwitchActive(swId)
    local val = math.floor(cf.value or -100)
    GAS.cntrMode = (math.abs(val) < 25)
    return swId, isAct, val, slot
  end
  return 0, false, GAS.cntrMode and 0 or -100, 0
end

function GAS.setNotAus(swId, cntrMode)
  GAS.cntrMode = cntrMode and true or false
  local slot, cf = GAS.findOverrideSlot(GAS.chIdx)
  if not swId or swId == 0 then
    if slot then SF.clear(slot) end
    return true
  end
  local tgtSlot = slot or GAS.findFreeSfSlot()
  local tbl = cf or { switch = 0, func = FUNC_OVERRIDE_CHANNEL or 0, value = -100, mode = 0, param = 0, name = "", active = 1 }
  tbl.switch = swId
  tbl.func   = FUNC_OVERRIDE_CHANNEL or 0
  tbl.param  = GAS.chIdx
  tbl.value  = GAS.cntrMode and 0 or -100
  tbl.active = 1
  tbl.mode   = 0
  tbl.name   = ""
  return SF.set(tgtSlot, tbl)
end

function GAS.findPrimaryMix(chIdx)
  if not (model and model.getMixesCount and model.getMix) then return nil, nil end
  local cnt = MIXOP.channelCount(chIdx)
  if cnt <= 0 then return nil, nil end
  local thrId = nil
  if getFieldInfo then
    local ok, fi = pcall(getFieldInfo, "thr")
    if ok and fi and fi.id then thrId = fi.id end
  end
  local firstLn, firstMx = nil, nil
  for ln = 0, cnt - 1 do
    local okm, mx = pcall(model.getMix, chIdx, ln)
    if okm and mx and mx.name ~= "_PTX_" and mx.name ~= "SQ_EN" then
      if not firstLn then firstLn, firstMx = ln, mx end
      if thrId and mx.source == thrId then return ln, mx end
    end
  end
  return firstLn, firstMx
end

function GAS.getHochlauf()
  local _, mx = GAS.findPrimaryMix(GAS.chIdx)
  return (mx and math.floor(mx.slowUp or 0)) or 0
end

function GAS.setHochlauf(tenths)
  local ln, mx = GAS.findPrimaryMix(GAS.chIdx)
  if not (ln and mx) then return false end
  mx.slowUp = math.max(0, math.min(120, math.floor(tenths or 0)))
  return etxSaveMix(GAS.chIdx, ln, mx)
end

function GAS.getGasCurveNum()
  local _, mx = GAS.findPrimaryMix(GAS.chIdx)
  if mx and (mx.curveType or 0) == 3 then
    local absV = math.abs(math.floor(mx.curveValue or 0))
    if absV >= 1 and absV <= MIX_CV_MAX then return absV end
  end
  return 0
end

function GAS.openGasCurve9P()
  local ln, mx = GAS.findPrimaryMix(GAS.chIdx)
  local cvNum = GAS.getGasCurveNum()
  if cvNum == 0 then
    cvNum = 15
    local cv = etxGetCurve(cvNum)
    if not (cv and cv.y and #cv.y == 9) then
      etxSaveFullCurve(cvNum, etxBuildPresetCurveY(1, 9), "GAS", false)
    end
    if ln and mx then
      mx.curveType = 3
      mx.curveValue = cvNum
      etxSaveMix(GAS.chIdx, ln, mx)
    end
  end
  tx.selCurve = cvNum
  tx.cvLiveSrcId = mx and mx.source or nil
  tx.cvReturnMenu = "GEBER"
  tx.cvReturnSub = "GAS"
  tx.menu = "MIXER"; tx.sub = "CURVE_ED"; tx.cursor = 7; tx.editing = false
end

function GAS.summaryTag()
  local swId, isAct = GAS.getNotAusInfo()
  local su = GAS.getHochlauf()
  local swPart = (swId ~= 0) and (etxGetSwitchLabel(swId) .. (isAct and "*" or "")) or tr("off")
  if su > 0 then
    return string.format("%s %.1fs", swPart, su / 10.0)
  end
  return swPart
end

-- ============================================================================
-- SEQUENCERY MASTER EDITION: FAHRWERK / KLAPPEN / MOTOR (NATIVE EDGETX!)
-- ============================================================================
local SEQ = {
  TYPES     = { "FAHRWERK", "KLAPPEN", "MOTOR" },
  TAGS      = { SQ_FW = true, SQ_KL = true, SQ_MT = true, SQ_DR = true, SQ_EN = true },
  typeIdx   = 1,
  swId      = 0,
  mainCh    = 5,
  doorCh    = 6,     -- 0 = WYL, 1..16 = kanal klap
  doorClose = false, -- Fahrwerk: zamknij klapy po wysunieciu; Klappen: Auto-Close (Tipp 2)
  thrCh     = 3,     -- Motor: blokowany kanal gazu
  extDelay  = 15,    -- 1.5s
  extRun    = 30,    -- 3.0s
  retDelay  = 10,    -- 1.0s
  retRun    = 30,    -- 3.0s
  doorRun   = 15,    -- 1.5s
  motSpin   = 30,    -- 3.0s (Motor Auslauf)
  motFree   = 10,    -- 1.0s (Motor Freigabe)
  dirty     = false,
  dirtyTick = 0
}

function SEQ.markDirty()
  SEQ.dirty = true
  SEQ.dirtyTick = getTime()
end

function SEQ.ensureDefaults()
  if SEQ.swId == 0 and MIX_SWITCHES[2] then
    SEQ.swId = MIX_SWITCHES[2].id
  end
  if SEQ.thrCh < 1 or SEQ.thrCh > 16 then
    SEQ.thrCh = SF.detectThrottleChIdx() + 1
  end
end

function SEQ.countActiveLines()
  local cnt = 0
  if not (model and model.getMixesCount and model.getMix) then return 0 end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = 0, n - 1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx and SEQ.TAGS[mx.name] then cnt = cnt + 1 end
    end
  end
  return cnt
end

function SEQ.summaryTag()
  local n = SEQ.countActiveLines()
  if n > 0 then
    return string.sub(L10N.get(L10N.seqTypes, SEQ.typeIdx) or "SEQ", 1, 4) .. " (" .. tostring(n) .. ")"
  end
  return tr("off")
end

function SEQ.removeFromEdgeTx()
  if not (model and model.deleteMix and model.getMix) then return end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = n - 1, 0, -1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx and SEQ.TAGS[mx.name] then
        pcall(model.deleteMix, ch, ln)
      end
    end
  end
  tx.etxSyncTick = getTime()
end

function SEQ.insertLine(chIdx, w, mpx, sw, dUp, sUp, dDn, sDn, tag)
  local maxId = SRVOPS.getMaxSourceId()
  if not (maxId and model and model.insertMix) then return false end
  if MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return false end
  local pos = MIXOP.channelCount(chIdx)
  local tbl = {
    source      = maxId,
    weight      = math.max(-100, math.min(100, math.floor(w or 0))),
    offset      = 0,
    curveType   = 0,
    curveValue  = 0,
    multiplex   = mpx or 0,
    switch      = sw or 0,
    flightModes = 0,
    slowUp      = math.max(0, math.min(250, math.floor(sUp or 0))),
    slowDown    = math.max(0, math.min(250, math.floor(sDn or 0))),
    delayUp     = math.max(0, math.min(250, math.floor(dUp or 0))),
    delayDown   = math.max(0, math.min(250, math.floor(dDn or 0))),
    name        = tag
  }
  local ok = pcall(model.insertMix, chIdx, pos, tbl)
  if ok then tx.etxSyncTick = getTime() end
  return ok
end

function SEQ.setChNameIfEmpty(ch, defName)
  if ch < 1 or ch > 16 then return end
  local o = etxGetOutput(ch)
  if o and ((not o.name) or #o.name == 0) then
    o.name = string.sub(defName, 1, 6)
    etxSetOutput(ch, o)
  end
end

function SEQ.applyToEdgeTx()
  SEQ.ensureDefaults()
  if SEQ.swId == 0 then return false end
  if not LOGIC_SW_IDS[14] then probeMixSourcesAndSwitches() end
  SEQ.removeFromEdgeTx()

  local sw = SEQ.swId
  local mChIdx = SEQ.mainCh - 1
  local dChIdx = SEQ.doorCh - 1
  local tChIdx = SEQ.thrCh - 1
  local andFunc = LS_FUNC_AND or 7

  if SEQ.typeIdx == 1 then
    -- FAHRWERK SEQUENCER (Podwozie + opcjonalne klapy podwozia)
    SEQ.insertLine(mChIdx, -100, 0, 0, 0, 0, 0, 0, "SQ_FW")
    SEQ.insertLine(mChIdx,  100, 2, sw, SEQ.extDelay, SEQ.extRun, SEQ.retDelay, SEQ.retRun, "SQ_FW")
    SEQ.setChNameIfEmpty(SEQ.mainCh, "Fahrw")

    if SEQ.doorCh >= 1 and SEQ.doorCh ~= SEQ.mainCh then
      SEQ.insertLine(dChIdx, -100, 0, 0, 0, 0, 0, 0, "SQ_DR")
      if SEQ.doorClose and LOGIC_SW_IDS[14] and LOGIC_SW_IDS[15] and LOGIC_SW_IDS[16] then
        -- Pelny cykl makietowy: Otworz klapy -> ruch podwozia -> Zamknij klapy w OBU kierunkach (L14/L15/L16)
        etxSetLogicalSwitch(14, { func = andFunc, v1 = sw, v2 = sw, ["and"] = 0, duration = 0, delay = math.min(250, SEQ.extDelay + SEQ.extRun) })
        etxSetLogicalSwitch(15, { func = andFunc, v1 = -sw, v2 = -sw, ["and"] = 0, duration = 0, delay = math.min(250, SEQ.retDelay + SEQ.retRun) })
        etxSetLogicalSwitch(16, { func = andFunc, v1 = -LOGIC_SW_IDS[14], v2 = -LOGIC_SW_IDS[15], ["and"] = 0, duration = 0, delay = 0 })
        SEQ.insertLine(dChIdx, 100, 2, LOGIC_SW_IDS[16], 0, SEQ.doorRun, 0, SEQ.doorRun, "SQ_DR")
      else
        -- Klapy otwarte, gdy podwozie wysuniete; zamykaja sie po schowaniu podwozia
        SEQ.insertLine(dChIdx, 100, 2, sw, 0, SEQ.doorRun, math.min(250, SEQ.retDelay + SEQ.retRun), SEQ.doorRun, "SQ_DR")
      end
      SEQ.setChNameIfEmpty(SEQ.doorCh, "Klapp")
    end

  elseif SEQ.typeIdx == 2 then
    -- KLAPPEN SEQUENCER (Samodzielne klapy / luk bombowy / Tipp 2 Auto-Close)
    SEQ.insertLine(mChIdx, -100, 0, 0, 0, 0, 0, 0, "SQ_KL")
    if SEQ.doorClose and LOGIC_SW_IDS[16] then
      etxSetLogicalSwitch(16, { func = andFunc, v1 = sw, v2 = sw, ["and"] = 0, duration = math.max(5, math.min(250, SEQ.doorRun + SEQ.retDelay)), delay = 0 })
      SEQ.insertLine(mChIdx, 100, 2, LOGIC_SW_IDS[16], 0, SEQ.doorRun, 0, SEQ.retRun, "SQ_KL")
    else
      SEQ.insertLine(mChIdx, 100, 2, sw, 0, SEQ.doorRun, SEQ.retDelay, SEQ.retRun, "SQ_KL")
    end
    SEQ.setChNameIfEmpty(SEQ.mainCh, "Klapp")

  else
    -- MOTOR SEQUENCER (Klapptriebwerk / Chowany silnik z wybiegiem i blokada gazu!)
    SEQ.insertLine(mChIdx, -100, 0, 0, 0, 0, 0, 0, "SQ_MT")
    SEQ.insertLine(mChIdx,  100, 2, sw, SEQ.extDelay, SEQ.extRun, math.min(250, SEQ.motSpin + SEQ.retDelay), SEQ.retRun, "SQ_MT")
    SEQ.setChNameIfEmpty(SEQ.mainCh, "Triebw")

    if SEQ.doorCh >= 1 and SEQ.doorCh ~= SEQ.mainCh then
      SEQ.insertLine(dChIdx, -100, 0, 0, 0, 0, 0, 0, "SQ_DR")
      SEQ.insertLine(dChIdx,  100, 2, sw, 0, SEQ.doorRun, math.min(250, SEQ.motSpin + SEQ.retDelay + SEQ.retRun), SEQ.doorRun, "SQ_DR")
      SEQ.setChNameIfEmpty(SEQ.doorCh, "Klapp")
    end

    if SEQ.thrCh >= 1 and SEQ.thrCh ~= SEQ.mainCh and LOGIC_SW_IDS[14] then
      -- L14 = zezwolenie na gaz dopiero po wysunieciu wiezyczki + czasie Freigabe; natychmiastowa blokada przy chowaniu!
      etxSetLogicalSwitch(14, { func = andFunc, v1 = sw, v2 = sw, ["and"] = 0, duration = 0, delay = math.min(250, SEQ.extDelay + SEQ.extRun + SEQ.motFree) })
      SEQ.insertLine(tChIdx, -100, 2, -LOGIC_SW_IDS[14], 0, 0, 0, 0, "SQ_EN")
    end
  end

  SEQ.markDirty()
  return true
end

function SEQ.getRowList()
  local swLbl = (SEQ.swId ~= 0) and (etxGetSwitchLabel(SEQ.swId) .. (etxIsSwitchActive(SEQ.swId) and (" [" .. tr("on") .. "]") or "")) or "---"
  local mO = etxGetOutput(SEQ.mainCh)
  local mNm = (mO.name and #mO.name > 0) and (" " .. mO.name) or ""
  local dVal = (SEQ.doorCh == 0) and tr("off") or ("CH" .. tostring(SEQ.doorCh))
  local tO = etxGetOutput(SEQ.thrCh)
  local tNm = (tO.name and #tO.name > 0) and (" " .. tO.name) or ""
  local rows = {
    { key = "exit",   lbl = tr("exit"),     val = "" },
    { key = "type",   lbl = tr("sqType"),   val = L10N.get(L10N.seqTypes, SEQ.typeIdx) or "SEQ" },
    { key = "sw",     lbl = tr("sqSw"),     val = swLbl },
    { key = "mainCh", lbl = tr("sqMainCh"), val = "CH" .. tostring(SEQ.mainCh) .. mNm }
  }
  if SEQ.typeIdx == 1 then
    rows[#rows + 1] = { key = "doorCh",    lbl = tr("sqDoorCh"),   val = dVal }
    rows[#rows + 1] = { key = "doorClose", lbl = tr("sqDoorMode"), val = onOff(SEQ.doorClose) }
    rows[#rows + 1] = { key = "extDel",    lbl = tr("sqExtDel"),   val = string.format("%.1fs", SEQ.extDelay / 10.0) }
    rows[#rows + 1] = { key = "extRun",    lbl = tr("sqExtRun"),   val = string.format("%.1fs", SEQ.extRun / 10.0) }
    rows[#rows + 1] = { key = "retDel",    lbl = tr("sqRetDel"),   val = string.format("%.1fs", SEQ.retDelay / 10.0) }
    rows[#rows + 1] = { key = "retRun",    lbl = tr("sqRetRun"),   val = string.format("%.1fs", SEQ.retRun / 10.0) }
    rows[#rows + 1] = { key = "doorRun",   lbl = tr("sqDoorRun"),  val = string.format("%.1fs", SEQ.doorRun / 10.0) }
  elseif SEQ.typeIdx == 2 then
    rows[#rows + 1] = { key = "doorClose", lbl = tr("sqAutoCls"),  val = onOff(SEQ.doorClose) }
    rows[#rows + 1] = { key = "doorRun",   lbl = tr("sqDoorRun"),  val = string.format("%.1fs", SEQ.doorRun / 10.0) }
    rows[#rows + 1] = { key = "retDel",    lbl = tr("sqClsDel"),   val = string.format("%.1fs", SEQ.retDelay / 10.0) }
    rows[#rows + 1] = { key = "retRun",    lbl = tr("sqClsRun"),   val = string.format("%.1fs", SEQ.retRun / 10.0) }
  else
    rows[#rows + 1] = { key = "doorCh",    lbl = tr("sqDoorCh"),   val = dVal }
    rows[#rows + 1] = { key = "thrCh",     lbl = tr("sqThrCh"),    val = "CH" .. tostring(SEQ.thrCh) .. tNm }
    rows[#rows + 1] = { key = "extDel",    lbl = tr("sqExtDel"),   val = string.format("%.1fs", SEQ.extDelay / 10.0) }
    rows[#rows + 1] = { key = "extRun",    lbl = tr("sqExtRun"),   val = string.format("%.1fs", SEQ.extRun / 10.0) }
    rows[#rows + 1] = { key = "motFree",   lbl = tr("sqMotFree"),  val = string.format("%.1fs", SEQ.motFree / 10.0) }
    rows[#rows + 1] = { key = "motSpin",   lbl = tr("sqMotSpin"),  val = string.format("%.1fs", SEQ.motSpin / 10.0) }
    rows[#rows + 1] = { key = "retRun",    lbl = tr("sqRetRun"),   val = string.format("%.1fs", SEQ.retRun / 10.0) }
    rows[#rows + 1] = { key = "doorRun",   lbl = tr("sqDoorRun"),  val = string.format("%.1fs", SEQ.doorRun / 10.0) }
  end
  rows[#rows + 1] = { key = "apply", lbl = tr("sqApply"), val = "ETX" }
  rows[#rows + 1] = { key = "clear", lbl = tr("sqClear"), val = tr("btnDel") }
  return rows
end

function SEQ.drawTimeline(cBg, cPx, out)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  local isOut = (SEQ.swId ~= 0) and etxIsSwitchActive(SEQ.swId)
  local stTxt = isOut and tr("sqStOut") or tr("sqStIn")
  local tName = L10N.get(L10N.seqTypes, SEQ.typeIdx) or "SEQ"
  local b = L10N.seqBars[tx.langIdx or 1] or L10N.seqBars[1]
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, tName .. " [" .. stTxt .. "]", cBg + GFX.fTinyB + A_CENTER)

  local totalExt = math.max(10, SEQ.extDelay + SEQ.extRun + ((SEQ.typeIdx == 3) and SEQ.motFree or 0) + ((SEQ.doorClose and SEQ.typeIdx == 1) and SEQ.doorRun or 0))
  if SEQ.typeIdx == 2 then totalExt = math.max(10, SEQ.doorRun + SEQ.retDelay + SEQ.retRun) end
  local bw = gw - 16
  local bx = gx + 8

  local function drawBar(y, lbl, t0, dur, maxT)
    lcd.drawText(bx, y, lbl, cPx + F_TINY)
    local barX = bx + 34
    local barW = bw - 34
    lcd.drawLine(barX, y + 7, barX + barW, y + 7, DOTTED, cPx)
    local x1 = barX + math.floor((t0 / maxT) * barW)
    local w1 = math.max(3, math.floor((dur / maxT) * barW))
    if x1 + w1 > barX + barW then w1 = math.max(2, (barX + barW) - x1) end
    lcd.drawFilledRectangle(x1, y + 3, w1, 8, cPx)
  end

  if SEQ.typeIdx == 1 then
    lcd.drawText(bx, gy + 22, string.format("%s:%.1fs %s:%.1fs", b[10], totalExt / 10.0, b[11], (SEQ.retDelay + SEQ.retRun) / 10.0), cPx + GFX.fTinyB)
    if SEQ.doorCh > 0 then
      drawBar(gy + 38, b[1], 0, SEQ.doorRun, totalExt)
      drawBar(gy + 54, b[2], SEQ.extDelay, SEQ.extRun, totalExt)
      if SEQ.doorClose then
        drawBar(gy + 70, b[3], SEQ.extDelay + SEQ.extRun, SEQ.doorRun, totalExt)
      else
        drawBar(gy + 70, b[4], SEQ.retDelay, SEQ.retRun, math.max(10, SEQ.retDelay + SEQ.retRun + SEQ.doorRun))
      end
    else
      drawBar(gy + 42, b[2], SEQ.extDelay, SEQ.extRun, math.max(10, SEQ.extDelay + SEQ.extRun))
      drawBar(gy + 62, b[4], SEQ.retDelay, SEQ.retRun, math.max(10, SEQ.retDelay + SEQ.retRun))
    end
  elseif SEQ.typeIdx == 2 then
    lcd.drawText(bx, gy + 22, SEQ.doorClose and tr("sqAutoTxt") or tr("sqOpenCls"), cPx + GFX.fTinyB)
    drawBar(gy + 42, b[5], 0, SEQ.doorRun, totalExt)
    drawBar(gy + 62, b[6], SEQ.doorRun + SEQ.retDelay, SEQ.retRun, totalExt)
  else
    lcd.drawText(bx, gy + 22, string.format("%s:%.1fs %s:%.1fs", b[10], totalExt / 10.0, b[12], SEQ.motSpin / 10.0), cPx + GFX.fTinyB)
    if SEQ.doorCh > 0 then drawBar(gy + 38, b[7], 0, SEQ.doorRun, totalExt) end
    drawBar(gy + 54, b[8], SEQ.extDelay, SEQ.extRun, totalExt)
    drawBar(gy + 70, b[9], SEQ.extDelay + SEQ.extRun + SEQ.motFree, math.max(5, totalExt - (SEQ.extDelay + SEQ.extRun + SEQ.motFree)), totalExt)
  end

  lcd.drawLine(bx, gy + 90, gx + gw - 8, gy + 90, SOLID, cPx)
  local mVal = out[SEQ.mainCh] or 0
  lcd.drawText(bx, gy + 96, string.format("CH%02d: %+d%%", SEQ.mainCh, mVal), cPx + GFX.fTinyB)
  if SEQ.doorCh > 0 and SEQ.typeIdx ~= 2 then
    local dVal = out[SEQ.doorCh] or 0
    lcd.drawText(bx, gy + 114, string.format("CH%02d: %+d%%", SEQ.doorCh, dVal), cPx + GFX.fTinyB)
  else
    lcd.drawText(bx, gy + 114, tr("sqMixLines") .. tostring(SEQ.countActiveLines()), cPx + F_TINY)
  end
end

-- ============================================================================
-- MULTIPOS (2..9 STALYCH POZYCJI: 1xSw / 6POS / 2xSw 3x3 -> NATIVE EDGETX!)
-- ============================================================================
local MPOS = {
  MODES     = { "1xSw (2-3P)", "6POS (6P)", "2xSw (4-9P)" },
  SW_NAMES  = { "SA", "SB", "SC", "SD", "SE", "SF", "SG", "SH", "SI", "SJ" },
  TAGS      = { MP_3P = true, MP_6P = true, MP_9P = true },
  ch        = 7,
  modeIdx   = 2, -- Domyslnie natywny 6POS na TX16S MkII
  sw1Idx    = 2, -- SB
  sw2Idx    = 3, -- SC
  cvNum     = 16,
  count     = 6,
  slow10    = 10, -- 1.0s
  pos       = { -100, -60, -20, 20, 60, 100, 0, 0, 0 },
  dirty     = false,
  dirtyTick = 0
}


function MPOS.refreshSwitchNames()
  local physSw, seenSw = {}, {}
  for _, sw in ipairs(MIX_SWITCHES) do
    if sw.id > 0 then
      local p2 = string.sub(sw.label, 1, 2)
      if string.match(p2, "^S[A-L]$") and not seenSw[p2] then
        seenSw[p2] = true
        physSw[#physSw + 1] = p2
      end
    end
  end
  if #physSw >= 2 then
    MPOS.SW_NAMES = physSw
    if MPOS.sw1Idx > #physSw then MPOS.sw1Idx = 1 end
    if MPOS.sw2Idx > #physSw then MPOS.sw2Idx = math.min(2, #physSw) end
  end
end

function MPOS.markDirty()
  MPOS.dirty = true
  MPOS.dirtyTick = getTime()
end

function MPOS.getSwitchPosIds(swLetterIdx)
  local pref = MPOS.SW_NAMES[swLetterIdx] or "SB"
  local ids = {}
  for _, sw in ipairs(MIX_SWITCHES) do
    if sw.id > 0 and string.sub(sw.label, 1, 2) == pref then
      ids[#ids + 1] = sw.id
    end
  end
  return ids
end

function MPOS.clampCount()
  if MPOS.modeIdx == 1 then
    MPOS.count = math.max(2, math.min(3, MPOS.count))
  elseif MPOS.modeIdx == 2 then
    MPOS.count = 6
  else
    MPOS.count = math.max(4, math.min(9, MPOS.count))
  end
end

function MPOS.distributeEven()
  MPOS.clampCount()
  local n = MPOS.count
  for i = 1, n do
    MPOS.pos[i] = math.floor(-100 + ((i - 1) / math.max(1, n - 1)) * 200 + 0.5)
  end
  MPOS.markDirty()
end

function MPOS.getActiveStep()
  MPOS.clampCount()
  if MPOS.modeIdx == 2 then
    local raw = getValue(HW.pos6Key) or getValue("s3") or -1024
    local norm = (raw + 1024.0) / 2048.0
    local idx = math.floor(norm * 5.0 + 0.5) + 1
    return math.max(1, math.min(6, idx))
  elseif MPOS.modeIdx == 1 then
    local ids = MPOS.getSwitchPosIds(MPOS.sw1Idx)
    for i = 1, math.min(MPOS.count, #ids) do
      if etxIsSwitchActive(ids[i]) then return i end
    end
    return 1
  else
    local ids1 = MPOS.getSwitchPosIds(MPOS.sw1Idx)
    local ids2 = MPOS.getSwitchPosIds(MPOS.sw2Idx)
    local k = 0
    for i = 1, #ids1 do
      for j = 1, #ids2 do
        k = k + 1
        if k <= MPOS.count and etxIsSwitchActive(ids1[i]) and etxIsSwitchActive(ids2[j]) then
          return k
        end
      end
    end
    return 1
  end
end

function MPOS.countActiveLines()
  local cnt = 0
  if not (model and model.getMixesCount and model.getMix) then return 0 end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = 0, n - 1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx and MPOS.TAGS[mx.name] then cnt = cnt + 1 end
    end
  end
  return cnt
end

function MPOS.summaryTag()
  local n = MPOS.countActiveLines()
  if n > 0 then return tostring(MPOS.count) .. "P CH" .. tostring(MPOS.ch) end
  return tr("off")
end

function MPOS.removeFromEdgeTx()
  if not (model and model.deleteMix and model.getMix) then return end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = n - 1, 0, -1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx and MPOS.TAGS[mx.name] then
        pcall(model.deleteMix, ch, ln)
      end
    end
  end
  tx.etxSyncTick = getTime()
end

function MPOS.applyToEdgeTx()
  MPOS.clampCount()
  MPOS.removeFromEdgeTx()
  local chIdx = MPOS.ch - 1

  if MPOS.modeIdx == 2 then
    -- 6POS: 1 natywna linia miksera ze zrodlem 6POS + 6-punktowa krzywa CV!
    local srcId = nil
    for _, s in ipairs(MIX_SOURCES) do
      if s.label == "6POS" then srcId = s.id; break end
    end
    if not srcId and getFieldInfo then
      local ok, fi = pcall(getFieldInfo, HW.pos6Key)
      if ok and fi and fi.id then srcId = fi.id end
    end
    if not srcId then return false end
    local yArr = {}
    for i = 1, 6 do yArr[i] = MPOS.pos[i] or 0 end
    etxSaveFullCurve(MPOS.cvNum, yArr, "MP6", false)
    if MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return false end
    local pos = MIXOP.channelCount(chIdx)
    local ok = pcall(model.insertMix, chIdx, pos, {
      source      = srcId,
      weight      = 100,
      offset      = 0,
      curveType   = 3,
      curveValue  = MPOS.cvNum,
      multiplex   = 2,
      switch      = 0,
      flightModes = 0,
      slowUp      = MPOS.slow10,
      slowDown    = MPOS.slow10,
      delayUp     = 0,
      delayDown   = 0,
      name        = "MP_6P"
    })
    if ok then
      SEQ.setChNameIfEmpty(MPOS.ch, "MultiP")
      tx.etxSyncTick = getTime()
      MPOS.markDirty()
      return true
    end
    return false

  elseif MPOS.modeIdx == 1 then
    -- 1xSw (2..3P): 2 lub 3 czyste linie Replace MAX
    local ids = MPOS.getSwitchPosIds(MPOS.sw1Idx)
    if #ids < 2 then return false end
    local usedN = math.min(MPOS.count, #ids)
    for i = 1, usedN do
      SEQ.insertLine(chIdx, MPOS.pos[i] or 0, 2, ids[i], 0, MPOS.slow10, 0, MPOS.slow10, "MP_3P")
    end
    SEQ.setChNameIfEmpty(MPOS.ch, "MultiP")
    MPOS.markDirty()
    return true

  else
    -- 2xSw (4..9P): macierz Sw1 x Sw2 na L08..L16 + linie Replace MAX
    if not LOGIC_SW_IDS[8] then probeMixSourcesAndSwitches() end
    local ids1 = MPOS.getSwitchPosIds(MPOS.sw1Idx)
    local ids2 = MPOS.getSwitchPosIds(MPOS.sw2Idx)
    if #ids1 < 2 or #ids2 < 2 then return false end
    local andFunc = LS_FUNC_AND or 7
    local k = 0
    for i = 1, #ids1 do
      for j = 1, #ids2 do
        k = k + 1
        if k <= MPOS.count and k <= 9 then
          local lsSlot = 7 + k -- L08..L16
          etxSetLogicalSwitch(lsSlot, { func = andFunc, v1 = ids1[i], v2 = ids2[j], ["and"] = 0, duration = 0, delay = 0 })
          local lid = LOGIC_SW_IDS[lsSlot]
          if lid then
            SEQ.insertLine(chIdx, MPOS.pos[k] or 0, 2, lid, 0, MPOS.slow10, 0, MPOS.slow10, "MP_9P")
          end
        end
      end
    end
    SEQ.setChNameIfEmpty(MPOS.ch, "MultiP")
    MPOS.markDirty()
    return true
  end
end

function MPOS.getRowList()
  MPOS.clampCount()
  local o = etxGetOutput(MPOS.ch)
  local nm = (o.name and #o.name > 0) and (" " .. o.name) or ""
  local act = MPOS.getActiveStep()
  local rows = {
    { key = "exit", lbl = tr("exit"),   val = "" },
    { key = "ch",   lbl = tr("mpCh"),   val = "CH" .. tostring(MPOS.ch) .. nm },
    { key = "mode", lbl = tr("mpMode"), val = L10N.get(L10N.mposModes, MPOS.modeIdx) or "6POS" }
  }
  if MPOS.modeIdx == 2 then
    rows[#rows + 1] = { key = "cv",   lbl = tr("mpCv"),   val = "CV" .. tostring(MPOS.cvNum) }
    rows[#rows + 1] = { key = "slow", lbl = tr("mpSlow"), val = string.format("%.1fs", MPOS.slow10 / 10.0) }
  elseif MPOS.modeIdx == 1 then
    rows[#rows + 1] = { key = "sw1",   lbl = tr("mpSw1"),   val = MPOS.SW_NAMES[MPOS.sw1Idx] or "SB" }
    rows[#rows + 1] = { key = "count", lbl = tr("mpCount"), val = tostring(MPOS.count) .. "P" }
    rows[#rows + 1] = { key = "slow",  lbl = tr("mpSlow"),  val = string.format("%.1fs", MPOS.slow10 / 10.0) }
  else
    rows[#rows + 1] = { key = "sw1",   lbl = tr("mpSw1"),   val = MPOS.SW_NAMES[MPOS.sw1Idx] or "SB" }
    rows[#rows + 1] = { key = "sw2",   lbl = tr("mpSw2"),   val = MPOS.SW_NAMES[MPOS.sw2Idx] or "SC" }
    rows[#rows + 1] = { key = "count", lbl = tr("mpCount"), val = tostring(MPOS.count) .. "P" }
    rows[#rows + 1] = { key = "slow",  lbl = tr("mpSlow"),  val = string.format("%.1fs", MPOS.slow10 / 10.0) }
  end
  for i = 1, MPOS.count do
    local star = (i == act) and "*" or " "
    rows[#rows + 1] = {
      key = "pos",
      idx = i,
      lbl = string.format("%s%d%s", tr("mpPosPref"), i, star),
      val = string.format("%+d%%", MPOS.pos[i] or 0)
    }
  end
  rows[#rows + 1] = { key = "apply", lbl = tr("mpApply"), val = "ETX" }
  rows[#rows + 1] = { key = "clear", lbl = tr("mpClear"), val = tr("btnDel") }
  return rows
end

function MPOS.drawGraph(cBg, cPx, out)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  local act = MPOS.getActiveStep()
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("%s%d (%+d%%)", tr("mpAktPref"), act, MPOS.pos[act] or 0), cBg + GFX.fTinyB + A_CENTER)

  local n = MPOS.count
  local areaX, areaY, areaW, areaH = gx + 6, gy + 24, gw - 12, 84
  local midY = areaY + math.floor(areaH / 2)
  lcd.drawLine(areaX, midY, areaX + areaW, midY, DOTTED, cPx)
  local colW = math.floor(areaW / n)
  local barW = math.max(8, colW - 4)
  for i = 1, n do
    local bx = areaX + (i - 1) * colW + math.floor((colW - barW) / 2)
    local v = math.max(-100, math.min(100, MPOS.pos[i] or 0))
    local bh = math.floor((math.abs(v) / 100.0) * (areaH / 2 - 4))
    if i == act then
      lcd.drawRectangle(bx - 1, areaY, barW + 2, areaH, cPx)
    end
    if v >= 0 then
      lcd.drawFilledRectangle(bx + 1, midY - bh, barW - 2, math.max(2, bh), cPx)
    else
      lcd.drawFilledRectangle(bx + 1, midY, barW - 2, math.max(2, bh), cPx)
    end
    lcd.drawText(bx + math.floor(barW / 2), areaY + areaH + 2, tostring(i), cPx + ((i == act) and GFX.fTinyB or GFX.fTiny) + A_CENTER)
  end
  lcd.drawText(gx + math.floor(gw / 2), gy + 120, string.format("CH%02d %s %+d%%", MPOS.ch, tr("mpOutLbl"), out[MPOS.ch] or 0), cPx + GFX.fTinyB + A_CENTER)
end


-- ============================================================================
-- FAZY LOTU MIKSERA EDGETX (FM0..FM8, BITMASKA: 0=AKTYWNA, 1=WYLACZONA)
-- ============================================================================
local FM_MAX_COUNT = 9    -- FM0..FM8 na TX16S MkII
local FM_FULL_MASK = 511  -- 2^9 - 1

local function etxFmMaskIsActive(mask, fmIdx)
  local m = math.floor(mask or 0) % 512
  local p = math.floor(2 ^ fmIdx)
  return (math.floor(m / p) % 2) == 0
end

local function etxFmMaskToggle(mask, fmIdx)
  local m = math.floor(mask or 0) % 512
  local p = math.floor(2 ^ fmIdx)
  if (math.floor(m / p) % 2) == 0 then
    return m + p
  else
    return m - p
  end
end

local function etxFmMaskOnly(fmIdx)
  return FM_FULL_MASK - math.floor(2 ^ fmIdx)
end

local function etxFmMaskInvert(mask)
  return FM_FULL_MASK - (math.floor(mask or 0) % 512)
end

local function etxCanWriteFlightMode()
  return (model ~= nil and model.setFlightMode ~= nil)
end

local function etxGetFlightMode(fmIdx)
  local idx = math.max(0, math.min(FM_MAX_COUNT - 1, math.floor(fmIdx or 0)))
  if model and model.getFlightMode then
    local ok, fm = pcall(model.getFlightMode, idx)
    if ok and type(fm) == "table" then
      fm.name    = fm.name or ""
      fm.switch  = fm.switch or fm.swtch or 0
      fm.fadeIn  = math.max(0, math.min(250, math.floor(fm.fadeIn or 0)))
      fm.fadeOut = math.max(0, math.min(250, math.floor(fm.fadeOut or 0)))
      return fm, true
    end
  end
  if tx and tx.fmCache and tx.fmCache[idx] then
    return tx.fmCache[idx], false
  end
  local fallbackName = ""
  if tx and idx == tx.etxFmIdx and tx.etxFmName and tx.etxFmName ~= ("FM" .. tostring(idx)) then
    fallbackName = string.sub(tx.etxFmName, 1, 10)
  end
  local tbl = { name = fallbackName, switch = 0, fadeIn = 0, fadeOut = 0 }
  if tx and tx.fmCache then tx.fmCache[idx] = tbl end
  return tbl, false
end

local function etxSetFlightMode(fmIdx, fmTbl)
  local idx = math.max(0, math.min(FM_MAX_COUNT - 1, math.floor(fmIdx or 0)))
  if not fmTbl then return false end
  fmTbl.name    = string.sub(fmTbl.name or "", 1, 10)
  fmTbl.switch  = (idx == 0) and 0 or (fmTbl.switch or 0)
  fmTbl.fadeIn  = math.max(0, math.min(250, math.floor(fmTbl.fadeIn or 0)))
  fmTbl.fadeOut = math.max(0, math.min(250, math.floor(fmTbl.fadeOut or 0)))
  if tx and tx.fmCache then
    tx.fmCache[idx] = {
      name    = fmTbl.name,
      switch  = fmTbl.switch,
      fadeIn  = fmTbl.fadeIn,
      fadeOut = fmTbl.fadeOut
    }
  end
  if model and model.setFlightMode then
    local ok = pcall(model.setFlightMode, idx, fmTbl)
    if ok then
      tx.etxSyncTick = getTime()
      if idx == tx.etxFmIdx then
        tx.etxFmName = (#fmTbl.name > 0) and fmTbl.name or ("FM" .. tostring(idx))
      end
      return true
    end
  end
  return false
end

local function etxGetFlightModeName(fmIdx)
  local fm = etxGetFlightMode(fmIdx)
  if fm and fm.name and #fm.name > 0 then
    return string.sub(fm.name, 1, 10)
  end
  if tx and fmIdx == tx.etxFmIdx and tx.etxFmName and #tx.etxFmName > 0 then
    if tx.etxFmName ~= ("FM" .. tostring(fmIdx)) then
      return string.sub(tx.etxFmName, 1, 10)
    end
  end
  return ""
end

local function etxFormatFmMask(mask, includeActiveBadge)
  local m = math.floor(mask or 0) % 512
  if m == 0 then return tr("fmAllShort") end
  if m == FM_FULL_MASK then return "---" end
  local digs = {}
  for fm = 0, FM_MAX_COUNT - 1 do
    if etxFmMaskIsActive(m, fm) then
      digs[#digs + 1] = tostring(fm)
    end
  end
  local base
  if #digs == 1 then
    base = "FM" .. digs[1]
  else
    base = "FM:" .. table.concat(digs)
  end
  if includeActiveBadge and tx and etxFmMaskIsActive(m, tx.etxFmIdx or 0) then
    return base .. " [" .. tr("on") .. "]"
  end
  return base
end

local function etxFormatFmRootTag(mask)
  local m = math.floor(mask or 0) % 512
  if m == 0 then return "" end
  if m == FM_FULL_MASK then return " FM-" end
  local digs = {}
  for fm = 0, FM_MAX_COUNT - 1 do
    if etxFmMaskIsActive(m, fm) then digs[#digs + 1] = tostring(fm) end
  end
  local act = (tx and etxFmMaskIsActive(m, tx.etxFmIdx or 0)) and "*" or ""
  if #digs == 1 then
    return " FM" .. digs[1] .. act
  elseif #digs <= 3 then
    return " F" .. table.concat(digs) .. act
  else
    return " FM(" .. tostring(#digs) .. ")" .. act
  end
end

local MIX_FUNC_NAMES = { [1] = "x>0", [2] = "x<0", [3] = "|x|", [4] = "f>0", [5] = "f<0", [6] = "|f|" }
-- (MIX_CV_MAX zdefiniowane w naglowku)

local function etxFormatMixCurve(mx)
  local cType = mx.curveType or 0
  local cVal  = math.floor(mx.curveValue or 0)
  if cType == 3 then
    if cVal == 0 then return "CV ---" end
    local neg = cVal < 0
    local cvNum = math.abs(cVal)
    local pref = neg and "!CV" or "CV"
    local cv = etxGetCurve(cvNum)
    if cv then
      local pts = (cv.y and #cv.y) or cv.points or 0
      local nm = (cv.name and #cv.name > 0) and string.sub(cv.name, 1, 3) or ""
      if #nm > 0 then
        return string.format("%s%d (%dP %s)", pref, cvNum, pts, nm)
      elseif pts >= 2 then
        return string.format("%s%d (%dP)", pref, cvNum, pts)
      end
    end
    return pref .. tostring(cvNum)
  elseif cType == 2 then
    return "Fnc " .. (MIX_FUNC_NAMES[cVal] or tostring(cVal))
  elseif cType == 1 then
    return "Exp " .. GV.formatParam(cVal, 0, true, true)
  else
    return "Dif " .. GV.formatParam(cVal, 0, true, true)
  end
end

local function etxFormatMixCurveRootTag(mx)
  local cType = mx.curveType or 0
  local cVal  = math.floor(mx.curveValue or 0)
  if cType == 3 then
    if cVal ~= 0 then
      return (cVal < 0 and " !CV" or " CV") .. tostring(math.abs(cVal))
    end
  elseif cType == 0 or cType == 1 then
    local isGv, gvNum, isNeg = GV.decodeParam(cVal, 0, true)
    if isGv then
      local p = (cType == 1) and " E:" or " D:"
      return p .. (isNeg and "-GV" or "GV") .. tostring(gvNum)
    end
  end
  return ""
end

local function etxInsertCustomMix(chIdx, srcId, weight, mpx, swId, mixName, fmMask, curveType, curveValue)
  if not (model and model.insertMix and model.getMixesCount) then return false, nil end
  if not srcId then return false, nil end
  local okc, cnt = pcall(model.getMixesCount, chIdx)
  local pos = (okc and cnt) or 0
  local tbl = {
    source      = srcId,
    weight      = weight or 100,
    offset      = 0,
    curveType   = curveType or 0,
    curveValue  = curveValue or 0,
    multiplex   = mpx or 0,
    switch      = swId or 0,
    flightModes = (fmMask or 0) % 512,
    slowUp      = 0,
    slowDown    = 0,
    delayUp     = 0,
    delayDown   = 0,
    name        = string.sub(mixName or "", 1, 6)
  }
  local ok = pcall(model.insertMix, chIdx, pos, tbl)
  if ok then
    tx.etxSyncTick = getTime()
    return true, pos
  end
  return false, nil
end

local function etxAddBasicMix(chIdx, srcName, weight, mixName)
  if not getFieldInfo then return false end
  local okf, fi = pcall(getFieldInfo, srcName)
  if not okf or not fi or not fi.id then return false end
  local ok = etxInsertCustomMix(chIdx, fi.id, weight or 100, 0, 0, mixName)
  return ok
end

-- Wgrywanie autentycznego szablonu Multiplex PROFI TX bezposrednio do EdgeTX!
local function etxApplyProfiTemplate(tplName)
  if not (model and model.deleteMixes and model.setOutput) then return false end
  pcall(model.deleteMixes)
  for ch = 1, 16 do
    local o = etxGetOutput(ch)
    o.name = ""
    o.min = -1000; o.max = 1000; o.offset = 0; o.revert = 0; o.curve = 0; o.symetrical = 0
    etxSetOutput(ch, o)
  end

  local lg = (tx and tx.langIdx) or 1
  local function loc(de, en, pl)
    if lg == 2 then return en elseif lg == 3 then return pl else return de end
  end

  local function setCh(ch, nm)
    local o = etxGetOutput(ch)
    o.name = string.sub(nm, 1, 6)
    etxSetOutput(ch, o)
  end

  local cAil  = loc("Quer",  "Ail",   "Lotki")
  local cAilL = loc("QuerL", "AilL",  "LotkL")
  local cAilR = loc("QuerR", "AilR",  "LotkR")
  local cEle  = loc("Hohe",  "Elev",  "Wysok")
  local cRud  = loc("Seite", "Rudd",  "Kier")
  local cGas  = loc("Gas",   "Thr",   "Gaz")
  local cFlpL = loc("FlapL", "FlapL", "KlapL")
  local cFlpR = loc("FlapR", "FlapR", "KlapR")
  local cBrkL = loc("BremL", "BrkL",  "HamL")
  local cBrkR = loc("BremR", "BrkR",  "HamR")
  local cSpl  = loc("Spoil", "Spoil", "Hamul")
  local cCmp  = loc("Komp",  "Comp",  "Komp")
  local cGear = loc("Fahrw", "Gear",  "Podw")

  if tplName == "BASIC" then
    setCh(1, cAil); setCh(2, cEle); setCh(3, cRud); setCh(4, cGas)
    etxAddBasicMix(0, "ail", 100, cAil)
    etxAddBasicMix(1, "ele", 100, cEle)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)

  elseif tplName == "ACRO" then
    setCh(1, cAilL); setCh(2, cEle); setCh(3, cRud); setCh(4, cGas); setCh(5, cAilR)
    etxAddBasicMix(0, "ail", 100, cAilL)
    etxAddBasicMix(1, "ele", 100, cEle)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)
    etxAddBasicMix(4, "ail", -100, cAilR)

  elseif tplName == "SEGLER" then
    setCh(1, cAilL); setCh(2, cEle); setCh(3, cRud); setCh(4, cGas); setCh(5, cAilR)
    etxAddBasicMix(0, "ail", 100, cAilL); etxAddBasicMix(0, HW.sl1Key, 45, cSpl)
    etxAddBasicMix(1, "ele", 100, cEle);  etxAddBasicMix(1, HW.sl1Key, -10, cCmp)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)
    etxAddBasicMix(4, "ail", -100, cAilR); etxAddBasicMix(4, HW.sl1Key, 45, cSpl)

  elseif tplName == "SEGLER+" then
    setCh(1, cAilL); setCh(2, cEle); setCh(3, cRud); setCh(4, cGas)
    setCh(5, cAilR); setCh(6, cFlpL); setCh(7, cFlpR)
    etxAddBasicMix(0, "ail", 100, cAilL); etxAddBasicMix(0, HW.sl1Key, 40, cSpl)
    etxAddBasicMix(1, "ele", 100, cEle);  etxAddBasicMix(1, HW.sl1Key, -12, cCmp)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)
    etxAddBasicMix(4, "ail", -100, cAilR); etxAddBasicMix(4, HW.sl1Key, 40, cSpl)
    etxAddBasicMix(5, HW.sl2Key, 100, cFlpL);   etxAddBasicMix(5, HW.sl1Key, -70, cBrkL)
    etxAddBasicMix(6, HW.sl2Key, 100, cFlpR);   etxAddBasicMix(6, HW.sl1Key, -70, cBrkR)

  elseif tplName == "KLAPPEN4" then
    setCh(1, cAilL); setCh(2, cEle); setCh(3, cRud); setCh(4, cGas)
    setCh(5, cAilR); setCh(6, cFlpL); setCh(7, cFlpR); setCh(8, cBrkL); setCh(9, cBrkR)
    etxAddBasicMix(0, "ail", 100, cAilL); etxAddBasicMix(0, HW.sl2Key, 30, cFlpL)
    etxAddBasicMix(1, "ele", 100, cEle);  etxAddBasicMix(1, HW.sl1Key, -15, cCmp)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)
    etxAddBasicMix(4, "ail", -100, cAilR); etxAddBasicMix(4, HW.sl2Key, 30, cFlpR)
    etxAddBasicMix(5, HW.sl2Key, 100, cFlpL);   etxAddBasicMix(5, "ail", 35, cAilL)
    etxAddBasicMix(6, HW.sl2Key, 100, cFlpR);   etxAddBasicMix(6, "ail", -35, cAilR)
    etxAddBasicMix(7, HW.sl1Key, 100, cBrkL)
    etxAddBasicMix(8, HW.sl1Key, 100, cBrkR)

  elseif tplName == "DELTA" or tplName == "NURFLUGEL" then
    local cDl = (tplName == "DELTA") and loc("DeltaL", "ElevL", "DeltaL") or loc("NurfL", "WingL", "SkrzL")
    local cDr = (tplName == "DELTA") and loc("DeltaR", "ElevR", "DeltaR") or loc("NurfR", "WingR", "SkrzR")
    setCh(1, cDl); setCh(2, cDr); setCh(3, cRud); setCh(4, cGas)
    etxAddBasicMix(0, "ele", 65, cEle); etxAddBasicMix(0, "ail", 50, cAil)
    etxAddBasicMix(1, "ele", 65, cEle); etxAddBasicMix(1, "ail", -50, cAil)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)
    if tplName == "NURFLUGEL" then
      setCh(5, cFlpL); setCh(6, cFlpR)
      etxAddBasicMix(4, HW.sl1Key, -80, cBrkL)
      etxAddBasicMix(5, HW.sl1Key, -80, cBrkR)
    end

  elseif tplName == "F3K_DLG" then
    local cFlp = loc("Woelb", "Cmb", "Klapy")
    setCh(1, cAilL); setCh(2, cEle); setCh(3, cRud); setCh(4, cAilR)
    etxAddBasicMix(0, "ail", 100, cAilL); etxAddBasicMix(0, "thr", -65, cBrkL); etxAddBasicMix(0, HW.sl2Key, 25, cFlp)
    etxAddBasicMix(1, "ele", 100, cEle);  etxAddBasicMix(1, "thr", -10, cCmp)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "ail", -100, cAilR); etxAddBasicMix(3, "thr", -65, cBrkR); etxAddBasicMix(3, HW.sl2Key, 25, cFlp)

  elseif tplName == "JET" then
    setCh(1, cAilL); setCh(2, cEle); setCh(3, cRud); setCh(4, loc("Turb.", "Turb.", "Turbin"))
    setCh(5, cAilR); setCh(6, cFlpL); setCh(7, cGear); setCh(8, cSpl)
    etxAddBasicMix(0, "ail", 100, cAilL)
    etxAddBasicMix(1, "ele", 100, cEle)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)
    etxAddBasicMix(4, "ail", -100, cAilR)
    etxAddBasicMix(5, "sb", 100, cFlpL)
    etxAddBasicMix(6, "sa", 100, cGear)
    etxAddBasicMix(7, HW.sl1Key, 100, cSpl)

  elseif tplName == "HELI120" then
    local cR1 = loc("Roll1", "Ail1", "Tarcz1")
    local cR2 = loc("Roll2", "Ail2", "Tarcz2")
    local cNk = loc("Nick",  "Elev", "Pochyl")
    local cHk = loc("Heck",  "Tail", "Ogon")
    local cGy = loc("Kreis", "Gyro", "Zyro")
    local cPt = loc("Pitch", "Pitch", "Skok")
    setCh(1, cR1); setCh(2, cNk); setCh(3, cR2); setCh(4, cHk); setCh(5, cGas); setCh(6, cGy)
    etxAddBasicMix(0, "ail", 60, cAil);  etxAddBasicMix(0, "ele", -30, cNk); etxAddBasicMix(0, "thr", 60, cPt)
    etxAddBasicMix(1, "ele", 60, cNk);   etxAddBasicMix(1, "thr", 60, cPt)
    etxAddBasicMix(2, "ail", -60, cAil); etxAddBasicMix(2, "ele", -30, cNk); etxAddBasicMix(2, "thr", 60, cPt)
    etxAddBasicMix(3, "rud", 100, cHk)
    etxAddBasicMix(4, "thr", 100, cGas)
    etxAddBasicMix(5, HW.pot1Key,  60, cGy)

  elseif tplName == "HELIFBL" then
    local cHk = loc("Heck",  "Tail",  "Ogon")
    local cGy = loc("Kreis", "Gain",  "Zyro")
    local cPt = loc("Pitch", "Pitch", "Skok")
    local cBk = loc("Bank",  "Bank",  "Bank")
    setCh(1, cAil); setCh(2, cEle); setCh(3, cGas); setCh(4, cHk); setCh(5, cGy); setCh(6, cPt); setCh(7, cBk)
    etxAddBasicMix(0, "ail", 100, cAil)
    etxAddBasicMix(1, "ele", 100, cEle)
    etxAddBasicMix(2, "thr", 100, cGas)
    etxAddBasicMix(3, "rud", 100, cHk)
    etxAddBasicMix(4, HW.pot1Key,  60,  cGy)
    etxAddBasicMix(5, "thr", 100, cPt)
    etxAddBasicMix(6, "sc",  100, cBk)

  elseif tplName == "SCHIFF" then
    local cSt = loc("Ruder", "Ruddr", "Ster")
    local cLt = loc("Licht", "Light", "Swiatl")
    local cHr = loc("Horn",  "Horn",  "Syrena")
    local cAn = loc("Anker", "Anchr", "Kotwic")
    setCh(1, cSt); setCh(2, cGas); setCh(3, cLt); setCh(4, cHr); setCh(5, cAn)
    etxAddBasicMix(0, "rud", 100, cSt)
    etxAddBasicMix(1, "thr", 100, cGas)
    etxAddBasicMix(2, "sa",  100, cLt)
    etxAddBasicMix(3, "sb",  100, cHr)
    etxAddBasicMix(4, "sc",  100, cAn)

  elseif tplName == "PANZER" then
    local cKL = loc("KettL", "TrkL",  "GasiL")
    local cKR = loc("KettR", "TrkR",  "GasiR")
    local cTm = loc("Turm",  "Turr",  "Wieza")
    local cRh = loc("Rohr",  "Barl",  "Lufa")
    local cLn = loc("Lenk",  "Steer", "Skret")
    setCh(1, cKL); setCh(2, cKR); setCh(3, cTm); setCh(4, cRh)
    etxAddBasicMix(0, "thr", 100, cKL); etxAddBasicMix(0, "ail", 50, cLn)
    etxAddBasicMix(1, "thr", 100, cKR); etxAddBasicMix(1, "ail", -50, cLn)
    etxAddBasicMix(2, "rud", 100, cTm)
    etxAddBasicMix(3, "ele", 100, cRh)

  elseif tplName == "WINGSTABI" then
    local cPh = loc("Phase", "Mode", "Tryb")
    local cGn = loc("Empf.", "Gain", "Czul.")
    setCh(1, cAil); setCh(2, cEle); setCh(3, cRud); setCh(4, cGas); setCh(5, cPh); setCh(6, cGn)
    etxAddBasicMix(0, "ail", 100, cAil)
    etxAddBasicMix(1, "ele", 100, cEle)
    etxAddBasicMix(2, "rud", 100, cRud)
    etxAddBasicMix(3, "thr", 100, cGas)
    etxAddBasicMix(4, "sc",  100, cPh)
    etxAddBasicMix(5, HW.pot1Key,  100, cGn)

  else
    -- MULTICOPTER
    local cRl = loc("Roll",  "Roll",  "Przech")
    local cPt = loc("Nick",  "Pitch", "Pochyl")
    local cYw = loc("Gier",  "Yaw",   "Obrot")
    local cMd = loc("Modus", "Mode",  "Tryb")
    setCh(1, cRl); setCh(2, cPt); setCh(3, cGas); setCh(4, cYw); setCh(5, cMd)
    etxAddBasicMix(0, "ail", 100, cRl)
    etxAddBasicMix(1, "ele", 100, cPt)
    etxAddBasicMix(2, "thr", 100, cGas)
    etxAddBasicMix(3, "rud", 100, cYw)
    etxAddBasicMix(4, "sc",  100, cMd)
  end

  local dispNm = (L10N.tplNames[tplName] and L10N.tplNames[tplName][lg]) or tplName
  etxSetModelName(dispNm)
  return true
end

-- ============================================================================
-- TELEMETRIA (100% PRAWDZIWE SENSORY EDGETX)
-- ============================================================================
local TELEM_DEFS = {
  { lamp = 1, probes = { "RxBt", "A1", "BtRx" },      nDE = "Emp.Spannung", nEN = "Rx Voltage",   nPL = "Napiecie RX",  unit = "V" },
  { lamp = 4, probes = { "RQly", "RSSI", "1RSS" },    nDE = "Emp.Qualitat", nEN = "Link Quality", nPL = "Sygnal Link",  unit = "%" },
  { lamp = 1, probes = { "VFAS", "Cels", "BatV" },    nDE = "Antrieb Akku", nEN = "Drive Batt",   nPL = "Pakiet nap.",  unit = "V" },
  { lamp = 5, probes = { "Curr", "A2" },              nDE = "Strom",        nEN = "Current",      nPL = "Prad",         unit = "A" },
  { lamp = 3, probes = { "Fuel", "Bat%" },            nDE = "Tank / Akku%", nEN = "Fuel / Batt%", nPL = "Paliwo / Aku", unit = "%" },
  { lamp = 3, probes = { "Capa", "mAh" },             nDE = "Kapazitat",    nEN = "Capacity",     nPL = "Zuzycie",      unit = "mAh" },
  { lamp = 2, probes = { "Tmp1", "T1", "ESC" },       nDE = "Temperatur 1", nEN = "Temp 1",       nPL = "Temperatura1", unit = "C" },
  { lamp = 2, probes = { "Tmp2", "T2" },              nDE = "Temperatur 2", nEN = "Temp 2",       nPL = "Temperatura2", unit = "C" },
  { lamp = 5, probes = { "RPM" },                     nDE = "Drehzahl",     nEN = "RPM",          nPL = "Obroty",       unit = "rpm" },
  { lamp = 0, probes = { "Alt", "GAlt" },             nDE = "Hohe",         nEN = "Altitude",     nPL = "Wysokosc",     unit = "m" },
  { lamp = 0, probes = { "VSpd" },                    nDE = "Vario",        nEN = "Vario",        nPL = "Wario",        unit = "m/s" },
  { lamp = 0, probes = { "GSpd" },                    nDE = "Geschwind.",   nEN = "GPS Speed",    nPL = "Predkosc GPS", unit = "kmh" }
}

local function buildEmptySensors()
  local list = {}
  for i, d in ipairs(TELEM_DEFS) do
    list[i] = {
      addr = i - 1, lamp = d.lamp, probes = d.probes, foundSrc = nil,
      nDE = d.nDE, nEN = d.nEN, nPL = d.nPL, unit = d.unit,
      present = false, val = 0, minV = nil, maxV = nil, alarm = false
    }
  end
  return list
end

local function probeTelemetrySensors()
  for _, s in ipairs(tx.sensors) do
    s.foundSrc = nil
    if getFieldInfo then
      for _, pName in ipairs(s.probes) do
        local fi = getFieldInfo(pName)
        if fi and fi.id then s.foundSrc = pName; break end
      end
    end
  end
end

-- ============================================================================
-- STAN APLIKACJI PROFI TX 16
-- ============================================================================
tx = {
  screen = "BOOT",         -- BOOT, LANG_SELECT, SAFETY, INFO, MENU, RENAME, CONFIRM_RESET, CONFIRM_TPL
  bootTick = 0,
  sessionStartTick = 0,
  infoIdx = 1,             -- 1:System, 2:Timer, 3:Sens(0-2), 4:Sens(3-5), 5:Sens(6-8), 6:Technik, 7:ServoNum, 8:ServoGraf, 9:TelemGraph, 10:MultiSwitch
  menu = "NONE",
  sub = "ROOT",
  cursor = 1,
  scrollStart = 1,
  editing = false,
  -- Jezyk i SD UI Config
  langIdx = 3,
  sdLoaded = false,
  firstBootLang = false,
  langSkipped = false,
  langCursor = 2,
  sdBadgeTick = 0,
  etxSyncTick = 0,
  dirtySys = false,
  dirtyTick = 0,
  -- Globalne ustawienia UI PROFI TX
  contrast = 0,
  trimGrafik = 0,
  hdMenuRows = 8,
  hdSensPerPage = 6,
  hdFontCompact = false,
  servoShowUs = false,
  showStart = true,
  safetyBoot = true,
  activeGroup = 1,
  rangeTest = false,
  digiUnlocked = false,
  servoClamped = false,
  sounds = { startup = true, tastatur = true, drehscheibe = true, alarmBeep = true, vibAlarm = true },
  -- Progi 5 kontrolek alarmow
  alarmCfg = { akkuMinV = 4.8, tempMaxC = 75, tankMinP = 15, ecuMinLqi = 45, warnMaxA = 60 },
  lampActive  = { false, false, false, false, false },
  lampLatched = { false, false, false, false, false },
  alarmTestEnd = 0,
  lastAlarmBeep = 0,
  -- Zywe dane EdgeTX
  etxVer = "EdgeTX",
  etxRadio = "TX16S",
  etxModelName = "",
  etxFmIdx = 0,
  etxFmName = "FM0",
  txBatV = 0,
  txBatMin = 6.6,
  txBatMax = 8.4,
  txBatWarn = 7.0,
  trims = { 0, 0, 0, 0 },
  timers = {
    { val = 0, start = 0, mode = 0, beep = 0, pers = 0, name = "Timer1" },
    { val = 0, start = 0, mode = 0, beep = 0, pers = 0, name = "Timer2" },
    { val = 0, start = 0, mode = 0, beep = 0, pers = 0, name = "Timer3" }
  },
  sensors = buildEmptySensors(),
  telemLinkAlive = false,
  -- 4 glowne osie Geber (spiete na zywo z EdgeTX Inputs!)
  axes = {
    { src = "ail", nDE = "Querruder",   nEN = "Aileron",  nPL = "Lotki" },
    { src = "ele", nDE = "Hohenruder",  nEN = "Elevator", nPL = "Wysokosc" },
    { src = "rud", nDE = "Seitenruder", nEN = "Rudder",   nPL = "Kierunek" },
    { src = "thr", nDE = "Gas",         nEN = "Throttle", nPL = "Gaz" }
  },
  templates = { "BASIC", "ACRO", "SEGLER", "SEGLER+", "KLAPPEN4", "DELTA", "NURFLUGEL", "F3K_DLG", "JET", "HELI120", "HELIFBL", "WINGSTABI", "MULTICOPTER", "SCHIFF", "PANZER" },
  -- Wybrane indeksy edycji
  selAxis = 1,
  selInpLine = 0,
  selServo = 1,
  selTimer = 1,
  selMagic = 1,
  selFm = 0,
  fmCache = {},
  selSf = 1,
  sfCache = {},
  selGv = 1,
  gvFmIdx = 0,
  gvStepIdx = 2,
  gvCache = {},
  gvReturnMenu = "SETUP",
  gvReturnSub = "ROOT",
  fsModIdx = 0,
  fsModeCache = { [0] = 0, [1] = 0 },
  fsCh = { 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000 },
  fsReturnMenu = "SETUP",
  fsReturnSub = "ROOT",
  dirtyFs = false,
  dirtyFsTick = 0,
  mixList = {},
  selMixEntry = nil,
  mixMoveMode = false,
  addMix = { ch = 1, srcIdx = 1, weight = 100, mpx = 0, swIdx = 1, fmMask = 0, name = "AIL", customName = false },
  fmReturnSub = "DETAIL",
  fmReturnCursor = 8,
  gvReturnCursor = 3,
  selCurve = 1,
  cvReturnMenu = nil,
  cvReturnSub = "ROOT",
  cvPresetIdx = 1,
  cvLiveSrcId = nil,
  tplTarget = "",
  -- Uniwersalny edytor nazw EdgeTX (MODEL: 15 zn., SERVO: 6 zn., MIX/MIX_ADD: 6 zn.)
  renameMode = "MODEL",
  renameTarget = 1,
  renameMaxLen = 15,
  renameRetMenu = "SPEICHER",
  renameRetSub = "ROOT",
  renameChars = {},
  renamePos = 1,
  holdEnter = false
}

-- ============================================================================
-- TRWALY ZAPIS USTAWIEN UI I ALARMOW NA KARTE SD (PTX16_SYS.cfg)
-- ============================================================================
local function readSdFile(fname)
  if not io or not io.open then return nil end
  local f = io.open(SD_DIR_PRIMARY .. fname, "r")
  if not f then f = io.open(SD_DIR_FALLBACK .. fname, "r") end
  if not f then return nil end
  local parts = {}
  for _ = 1, 64 do
    local chunk = io.read(f, 512)
    if not chunk or #chunk == 0 then break end
    parts[#parts + 1] = chunk
  end
  io.close(f)
  return table.concat(parts)
end

local function writeSdFile(fname, content)
  if not io or not io.open then return false end
  local f = io.open(SD_DIR_PRIMARY .. fname, "w")
  if not f then f = io.open(SD_DIR_FALLBACK .. fname, "w") end
  if not f then return false end
  local len = #content
  local pos = 1
  while pos <= len do
    io.write(f, string.sub(content, pos, math.min(len, pos + 511)))
    pos = pos + 512
  end
  io.close(f)
  return true
end

local function toBool(v) return (v == "1" or v == "true") end
local function fromBool(b) return b and "1" or "0" end

local function parseKV(raw)
  local kv = {}
  if not raw then return kv end
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, v = string.match(line, "^([%w_]+)=(.*)$")
    if k and v then kv[k] = v end
  end
  return kv
end

local function saveSystemConfig()
  local lines = {
    "ver=9",
    "reset=0",
    "langIdx=" .. tostring(tx.langIdx),
    "contrast=" .. tostring(tx.contrast),
    "trimGrafik=" .. tostring(tx.trimGrafik),
    "hdRows=" .. tostring(tx.hdMenuRows),
    "hdSens=" .. tostring(tx.hdSensPerPage),
    "hdComp=" .. fromBool(tx.hdFontCompact),
    "srvUs=" .. fromBool(tx.servoShowUs),
    "trmStp=" .. tostring(PRO.TRM.stepIdx),
    "showStart=" .. fromBool(tx.showStart),
    "safetyBoot=" .. fromBool(tx.safetyBoot),
    "activeGroup=" .. tostring(tx.activeGroup),
    "sKey=" .. fromBool(tx.sounds.tastatur),
    "sDial=" .. fromBool(tx.sounds.drehscheibe),
    "sAl=" .. fromBool(tx.sounds.alarmBeep),
    "sVib=" .. fromBool(tx.sounds.vibAlarm),
    "alAkku=" .. string.format("%.1f", tx.alarmCfg.akkuMinV),
    "alTemp=" .. tostring(tx.alarmCfg.tempMaxC),
    "alTank=" .. tostring(tx.alarmCfg.tankMinP),
    "alEcu=" .. tostring(tx.alarmCfg.ecuMinLqi),
    "alWarn=" .. tostring(tx.alarmCfg.warnMaxA),
    "wkEn=" .. fromBool(PRO.wkEn),
    "wkH=" .. tostring(PRO.wkHour),
    "wkM=" .. tostring(PRO.wkMin),
    "pinEn=" .. fromBool(PRO.pinEn),
    "pinCode=" .. PRO.getPinString(),
    "lgAuto=" .. fromBool(PRO.LOG.autoSave)
  }
  if writeSdFile("PTX16_SYS.cfg", table.concat(lines, "\n") .. "\n") then
    tx.dirtySys = false
    tx.sdLoaded = true
    tx.langSkipped = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

local function loadSystemConfig()
  local raw = readSdFile("PTX16_SYS.cfg")
  if not raw then return false end
  local kv = parseKV(raw)
  if kv.reset == "1" then return false end

  local n
  n = tonumber(kv.langIdx);     if n and n >= 1 and n <= #LANGS then tx.langIdx = math.floor(n) end
  n = tonumber(kv.contrast);    if n and n >= -8 and n <= 8 then tx.contrast = math.floor(n) end
  n = tonumber(kv.trimGrafik);  if n and n >= 0 and n <= 5 then tx.trimGrafik = math.floor(n) end
  n = tonumber(kv.hdRows);      if n == 6 or n == 8 then tx.hdMenuRows = n end
  n = tonumber(kv.hdSens);      if n == 4 or n == 6 then tx.hdSensPerPage = n end
  if kv.hdComp then tx.hdFontCompact = toBool(kv.hdComp) end
  if kv.srvUs then tx.servoShowUs = toBool(kv.srvUs) end
  n = tonumber(kv.trmStp); if n and n >= 1 and n <= 4 then PRO.TRM.stepIdx = math.floor(n) end
  GFX.compact = tx.hdFontCompact
  n = tonumber(kv.activeGroup); if n and n >= 1 and n <= 3 then tx.activeGroup = math.floor(n) end
  if kv.showStart then tx.showStart = toBool(kv.showStart) end
  if kv.safetyBoot then tx.safetyBoot = toBool(kv.safetyBoot) end
  if kv.sKey then tx.sounds.tastatur = toBool(kv.sKey) end
  if kv.sDial then tx.sounds.drehscheibe = toBool(kv.sDial) end
  if kv.sAl then tx.sounds.alarmBeep = toBool(kv.sAl) end
  if kv.sVib then tx.sounds.vibAlarm = toBool(kv.sVib) end
  n = tonumber(kv.alAkku); if n then tx.alarmCfg.akkuMinV = n end
  n = tonumber(kv.alTemp); if n then tx.alarmCfg.tempMaxC = math.floor(n) end
  n = tonumber(kv.alTank); if n then tx.alarmCfg.tankMinP = math.floor(n) end
  n = tonumber(kv.alEcu);  if n then tx.alarmCfg.ecuMinLqi = math.floor(n) end
  n = tonumber(kv.alWarn); if n then tx.alarmCfg.warnMaxA = math.floor(n) end
  if kv.wkEn then PRO.wkEn = toBool(kv.wkEn) end
  n = tonumber(kv.wkH); if n and n >= 0 and n <= 23 then PRO.wkHour = math.floor(n) end
  n = tonumber(kv.wkM); if n and n >= 0 and n <= 59 then PRO.wkMin = math.floor(n) end
  if kv.pinEn then PRO.pinEn = toBool(kv.pinEn) end
  if kv.pinCode then PRO.setPinFromString(kv.pinCode) end
  if kv.lgAuto then PRO.LOG.autoSave = toBool(kv.lgAuto) end
  tx.sdLoaded = true
  return true
end

local function performFactoryReset()
  writeSdFile("PTX16_SYS.cfg", "ver=9\nreset=1\n")
  tx.contrast = 0; tx.trimGrafik = 0; tx.hdMenuRows = 8; tx.hdSensPerPage = 6; tx.hdFontCompact = false; tx.servoShowUs = false; GFX.compact = false; tx.showStart = true; tx.safetyBoot = true; tx.activeGroup = 1
  GFX.setViewport(GFX.ox, GFX.oy, GFX.w, GFX.h)
  tx.sounds = { startup = true, tastatur = true, drehscheibe = true, alarmBeep = true, vibAlarm = true }
  tx.alarmCfg = { akkuMinV = 4.8, tempMaxC = 75, tankMinP = 15, ecuMinLqi = 45, warnMaxA = 60 }
  PRO.wkEn = false; PRO.wkRinging = false; PRO.pinEn = false; PRO.pinCode = { 0, 0, 0, 0 }; PRO.TRM.stepIdx = 2; PRO.LOG.autoSave = true
  for i = 1, 5 do tx.lampActive[i] = false; tx.lampLatched[i] = false end
  tx.dirtySys = false; tx.sdLoaded = false; tx.langSkipped = false
  tx.firstBootLang = true; tx.langCursor = 2
  tx.menu = "NONE"; tx.sub = "ROOT"; tx.cursor = 1; tx.editing = false
  tx.screen = "LANG_SELECT"
  playTone(600, 120, 0); playTone(900, 150, 0)
end

local function markDirtySys()
  tx.dirtySys = true
  tx.dirtyTick = getTime()
end

local function sanitizeModelKey(nm)
  local s = string.upper(tostring(nm or "MODEL"))
  s = string.gsub(s, "[^%w_%-]", "_")
  if #s == 0 then s = "MODEL" end
  return string.sub(s, 1, 15)
end

local function loadFailsafeConfig(modelName)
  for c = 1, 16 do tx.fsCh[c] = FS.HOLD end
  local raw = readSdFile("PTX16_FS.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, vals = string.match(line, "^M:([%w_%-]+)=(.*)$")
    if k == key and vals then
      local idx = 1
      for numStr in string.gmatch(vals, "[^,]+") do
        local n = tonumber(numStr)
        if n and idx <= 16 then
          tx.fsCh[idx] = math.floor(n)
        end
        idx = idx + 1
      end
      return true
    end
  end
  return false
end

local function saveFailsafeConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local parts = {}
  for c = 1, 16 do
    parts[c] = tostring(math.floor(tx.fsCh[c] or FS.HOLD))
  end
  local newLine = "M:" .. key .. "=" .. table.concat(parts, ",")
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_FS.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then
          outLines[#outLines + 1] = newLine
          replaced = true
        elseif #outLines < 16 then
          outLines[#outLines + 1] = line
        end
      end
    end
  end
  if not replaced then
    outLines[#outLines + 1] = newLine
  end
  if writeSdFile("PTX16_FS.cfg", table.concat(outLines, "\n") .. "\n") then
    tx.dirtyFs = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

local function loadDigiConfig(modelName)
  for k = 1, 2 do
    DIGI.slots[k].kind = "NONE"; DIGI.slots[k].id = 1; DIGI.slots[k].sub = 0; DIGI.slots[k].fld = 1; DIGI.slots[k].step = 1
  end
  local raw = readSdFile("PTX16_DG.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, vals = string.match(line, "^M:([%w_%-]+)=(.*)$")
    if k == key and vals then
      local sIdx = 1
      for chunk in string.gmatch(vals, "[^;]+") do
        if sIdx <= 2 then
          local kd, a, b, c, st = string.match(chunk, "^([A-Z]+),(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+)$")
          if kd then
            DIGI.slots[sIdx].kind = kd
            DIGI.slots[sIdx].id   = tonumber(a) or 1
            DIGI.slots[sIdx].sub  = tonumber(b) or 0
            DIGI.slots[sIdx].fld  = tonumber(c) or 1
            DIGI.slots[sIdx].step = tonumber(st) or 1
          end
        end
        sIdx = sIdx + 1
      end
      return true
    end
  end
  return false
end

local function saveDigiConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local parts = {}
  for k = 1, 2 do
    local s = DIGI.slots[k]
    parts[k] = string.format("%s,%d,%d,%d,%d", s.kind, math.floor(s.id or 1), math.floor(s.sub or 0), math.floor(s.fld or 1), math.floor(s.step or 1))
  end
  local newLine = "M:" .. key .. "=" .. parts[1] .. ";" .. parts[2]
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_DG.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then
          outLines[#outLines + 1] = newLine
          replaced = true
        elseif #outLines < 16 then
          outLines[#outLines + 1] = line
        end
      end
    end
  end
  if not replaced then outLines[#outLines + 1] = newLine end
  if writeSdFile("PTX16_DG.cfg", table.concat(outLines, "\n") .. "\n") then
    DIGI.dirty = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

function SEQ.loadAdvConfig(modelName)
  local raw = readSdFile("PTX16_ADV.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, sqPart, mpPart = string.match(line, "^M:([%w_%-]+)=S:([^|]+)|P:(.*)$")
    if k == key then
      local sN = {}
      for v in string.gmatch(sqPart or "", "[^,]+") do sN[#sN + 1] = tonumber(v) end
      if #sN >= 12 then
        SEQ.typeIdx   = math.max(1, math.min(3, math.floor(sN[1] or 1)))
        SEQ.swId      = math.floor(sN[2] or 0)
        SEQ.mainCh    = math.max(1, math.min(16, math.floor(sN[3] or 5)))
        SEQ.doorCh    = math.max(0, math.min(16, math.floor(sN[4] or 6)))
        SEQ.doorClose = (sN[5] == 1)
        SEQ.thrCh     = math.max(1, math.min(16, math.floor(sN[6] or 3)))
        SEQ.extDelay  = math.max(0, math.min(120, math.floor(sN[7] or 15)))
        SEQ.extRun    = math.max(0, math.min(120, math.floor(sN[8] or 30)))
        SEQ.retDelay  = math.max(0, math.min(120, math.floor(sN[9] or 10)))
        SEQ.retRun    = math.max(0, math.min(120, math.floor(sN[10] or 30)))
        SEQ.doorRun   = math.max(0, math.min(120, math.floor(sN[11] or 15)))
        SEQ.motSpin   = math.max(0, math.min(120, math.floor(sN[12] or 30)))
        SEQ.motFree   = math.max(0, math.min(120, math.floor(sN[13] or 10)))
      end
      local mN = {}
      for v in string.gmatch(mpPart or "", "[^,]+") do mN[#mN + 1] = tonumber(v) end
      if #mN >= 16 then
        MPOS.ch      = math.max(1, math.min(16, math.floor(mN[1] or 7)))
        MPOS.modeIdx = math.max(1, math.min(3, math.floor(mN[2] or 2)))
        MPOS.sw1Idx  = math.max(1, math.min(#MPOS.SW_NAMES, math.floor(mN[3] or 2)))
        MPOS.sw2Idx  = math.max(1, math.min(#MPOS.SW_NAMES, math.floor(mN[4] or 3)))
        MPOS.cvNum   = math.max(1, math.min(MIX_CV_MAX, math.floor(mN[5] or 16)))
        MPOS.count   = math.max(2, math.min(9, math.floor(mN[6] or 6)))
        MPOS.slow10  = math.max(0, math.min(120, math.floor(mN[7] or 10)))
        for i = 1, 9 do
          MPOS.pos[i] = math.max(-100, math.min(100, math.floor(mN[7 + i] or 0)))
        end
      end
      return true
    end
  end
  return false
end

function SEQ.saveAdvConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local sqStr = string.format("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d",
    SEQ.typeIdx, SEQ.swId, SEQ.mainCh, SEQ.doorCh, SEQ.doorClose and 1 or 0,
    SEQ.thrCh, SEQ.extDelay, SEQ.extRun, SEQ.retDelay, SEQ.retRun,
    SEQ.doorRun, SEQ.motSpin, SEQ.motFree)
  local mpStr = string.format("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d",
    MPOS.ch, MPOS.modeIdx, MPOS.sw1Idx, MPOS.sw2Idx, MPOS.cvNum, MPOS.count, MPOS.slow10,
    MPOS.pos[1] or 0, MPOS.pos[2] or 0, MPOS.pos[3] or 0, MPOS.pos[4] or 0,
    MPOS.pos[5] or 0, MPOS.pos[6] or 0, MPOS.pos[7] or 0, MPOS.pos[8] or 0, MPOS.pos[9] or 0)
  local newLine = "M:" .. key .. "=S:" .. sqStr .. "|P:" .. mpStr
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_ADV.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then
          outLines[#outLines + 1] = newLine
          replaced = true
        elseif #outLines < 16 then
          outLines[#outLines + 1] = line
        end
      end
    end
  end
  if not replaced then outLines[#outLines + 1] = newLine end
  if writeSdFile("PTX16_ADV.cfg", table.concat(outLines, "\n") .. "\n") then
    SEQ.dirty = false
    MPOS.dirty = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

-- ============================================================================
-- MODULY PROFI TX MASTER EDITION v26: VARIO + WECKER + BETRIEBSZEIT + PIN
-- ============================================================================
PRO = {
  -- 1. Vario & Wysokosc w rastrze
  varioEn       = false,
  varioSwId     = 0,     -- 0 = ZAWSZE aktywne gdy varioEn=true
  varioSink10   = -5,    -- -0.5 m/s (opadanie wlasne modelu, zakres -20..0)
  varioDead10   = 2,     -- +/-0.2 m/s (strefa martwa, zakres 0..10)
  varioTone     = true,
  varioRaster   = 50,    -- 0=WYL, 20, 50, 100, 200 m
  RASTERS       = { 0, 20, 50, 100, 200 },
  varioLastBeep = 0,
  varioLastStep = nil,
  varioMaxAlt   = 0,
  varioVspd     = 0,
  varioAlt      = 0,
  varioHasSens  = false,
  varioDirty    = false,
  varioDirtyT   = 0,
  -- 2. Budzik (Wecker)
  wkEn          = false,
  wkHour        = 12,
  wkMin         = 0,
  wkRinging     = false,
  wkLastTrigMin = -1,
  wkLastBeep    = 0,
  -- 3. Nalot modelu (Betriebszeit) i czas pracy radia
  modelSec      = 0,
  radioSec      = 0,
  statLastTick  = 0,
  statSaveTick  = 0,
  statDirty     = false,
  -- 4. Blokada PIN
  pinEn         = false,
  pinCode       = { 0, 0, 0, 0 },
  pinMode       = "UNLOCK", -- UNLOCK lub SET
  pinInput      = { 0, 0, 0, 0 },
  pinPos        = 1,
  pinErrTick    = 0
}

function PRO.fmtDurShort(sec)
  local s = math.max(0, math.floor(sec or 0))
  local h = math.floor(s / 3600)
  local m = math.floor((s % 3600) / 60)
  return string.format("%dh%02d", h, m)
end

function PRO.fmtDurFull(sec)
  local s = math.max(0, math.floor(sec or 0))
  local h = math.floor(s / 3600)
  local m = math.floor((s % 3600) / 60)
  local r = s % 60
  return string.format("%dh%02d:%02d", h, m, r)
end

function PRO.loadStats(modelName)
  PRO.modelSec = 0
  PRO.radioSec = 0
  PRO.statLastTick = getTime()
  PRO.statSaveTick = PRO.statLastTick
  local raw = readSdFile("PTX16_STAT.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local rSec = string.match(line, "^RADIO=(%d+)$")
    if rSec then PRO.radioSec = tonumber(rSec) or 0 end
    local k, mSec = string.match(line, "^M:([%w_%-]+)=(%d+)$")
    if k == key and mSec then PRO.modelSec = tonumber(mSec) or 0 end
  end
  return true
end

function PRO.saveStats()
  local key = sanitizeModelKey(tx.etxModelName)
  local outLines = { "RADIO=" .. tostring(math.floor(PRO.radioSec)) }
  local replaced = false
  local raw = readSdFile("PTX16_STAT.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then
          outLines[#outLines + 1] = "M:" .. key .. "=" .. tostring(math.floor(PRO.modelSec))
          replaced = true
        elseif #outLines < 24 then
          outLines[#outLines + 1] = line
        end
      end
    end
  end
  if not replaced then
    outLines[#outLines + 1] = "M:" .. key .. "=" .. tostring(math.floor(PRO.modelSec))
  end
  if writeSdFile("PTX16_STAT.cfg", table.concat(outLines, "\n") .. "\n") then
    PRO.statDirty = false
    PRO.statSaveTick = getTime()
    return true
  end
  return false
end

function PRO.loadVarioConfig(modelName)
  PRO.varioEn = false; PRO.varioSwId = 0; PRO.varioSink10 = -5; PRO.varioDead10 = 2
  PRO.varioTone = true; PRO.varioRaster = 50; PRO.varioMaxAlt = 0; PRO.varioLastStep = nil
  local raw = readSdFile("PTX16_VAR.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, vals = string.match(line, "^M:([%w_%-]+)=(.*)$")
    if k == key and vals then
      local a = {}
      for v in string.gmatch(vals, "[^,]+") do a[#a + 1] = tonumber(v) end
      if #a >= 6 then
        PRO.varioEn     = (a[1] == 1)
        PRO.varioSwId   = math.floor(a[2] or 0)
        PRO.varioSink10 = math.max(-20, math.min(0, math.floor(a[3] or -5)))
        PRO.varioDead10 = math.max(0, math.min(10, math.floor(a[4] or 2)))
        PRO.varioTone   = (a[5] == 1)
        PRO.varioRaster = math.max(0, math.min(200, math.floor(a[6] or 50)))
      end
      return true
    end
  end
  return false
end

function PRO.saveVarioConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local newLine = string.format("M:%s=%d,%d,%d,%d,%d,%d",
    key, PRO.varioEn and 1 or 0, math.floor(PRO.varioSwId or 0),
    PRO.varioSink10, PRO.varioDead10, PRO.varioTone and 1 or 0, PRO.varioRaster)
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_VAR.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then outLines[#outLines + 1] = newLine; replaced = true
        elseif #outLines < 16 then outLines[#outLines + 1] = line end
      end
    end
  end
  if not replaced then outLines[#outLines + 1] = newLine end
  if writeSdFile("PTX16_VAR.cfg", table.concat(outLines, "\n") .. "\n") then
    PRO.varioDirty = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

function PRO.markVarioDirty()
  PRO.varioDirty = true
  PRO.varioDirtyT = getTime()
end

function PRO.varioSummary()
  if not PRO.varioEn then return tr("off") end
  if PRO.varioRaster > 0 then return string.format("%dm", PRO.varioRaster) end
  return tr("on")
end

function PRO.isVarioActive()
  if not PRO.varioEn then return false end
  if PRO.varioSwId == 0 then return true end
  return etxIsSwitchActive(PRO.varioSwId)
end

function PRO.getPinString()
  return string.format("%d%d%d%d", PRO.pinCode[1] or 0, PRO.pinCode[2] or 0, PRO.pinCode[3] or 0, PRO.pinCode[4] or 0)
end

function PRO.setPinFromString(s)
  if type(s) == "string" and #s == 4 then
    for i = 1, 4 do
      local d = tonumber(string.sub(s, i, i))
      if d and d >= 0 and d <= 9 then PRO.pinCode[i] = d end
    end
  end
end

function PRO.openPinScreen(mode)
  PRO.pinMode = mode or "UNLOCK"
  for i = 1, 4 do
    PRO.pinInput[i] = (PRO.pinMode == "SET") and (PRO.pinCode[i] or 0) or 0
  end
  PRO.pinPos = 1
  PRO.pinErrTick = 0
  tx.screen = "PIN_LOCK"
end

function PRO.drawPinScreen(cBg, cPx)
  local title = (PRO.pinMode == "SET") and tr("pinSetTitle") or tr("pinEntTitle")
  lcd.drawFilledRectangle(LCD_CX - 150, LCD_Y + 10, 300, 22, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 13, title, cBg + GFX.fTinyB + A_CENTER)

  local cellW = 46
  local startX = LCD_CX - (2 * cellW)
  local boxY = LCD_Y + 48
  for i = 1, 4 do
    local cx = startX + (i - 1) * cellW
    local sel = (i == PRO.pinPos)
    local disp = tostring(PRO.pinInput[i] or 0)
    if PRO.pinMode == "UNLOCK" and i < PRO.pinPos then disp = "*" end
    if sel then
      lcd.drawFilledRectangle(cx + 3, boxY, cellW - 6, 36, cPx)
      lcd.drawText(cx + math.floor(cellW / 2), boxY + 6, disp, cBg + GFX.fMidB + A_CENTER)
    else
      lcd.drawRectangle(cx + 3, boxY, cellW - 6, 36, cPx)
      lcd.drawText(cx + math.floor(cellW / 2), boxY + 6, disp, cPx + GFX.fMidB + A_CENTER)
    end
  end

  if PRO.pinErrTick > 0 and (getTime() - PRO.pinErrTick < 180) then
    lcd.drawText(LCD_CX, LCD_Y + 102, tr("pinWrong"), cPx + GFX.fTinyB + A_CENTER)
  elseif PRO.pinMode == "SET" then
    lcd.drawFilledRectangle(LCD_CX - 135, LCD_Y + 98, 125, 22, cPx)
    lcd.drawText(LCD_CX - 72, LCD_Y + 101, tr("btnSet"), cBg + GFX.fTinyB + A_CENTER)
    lcd.drawRectangle(LCD_CX + 10, LCD_Y + 98, 125, 22, cPx)
    lcd.drawText(LCD_CX + 72, LCD_Y + 101, tr("btnCancel"), cPx + GFX.fTinyB + A_CENTER)
  end

  lcd.drawLine(LCD_X + 16, LCD_Y + 136, LCD_X + LCD_W - 16, LCD_Y + 136, DOTTED, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 143, tr("pinHint"), cPx + GFX.fTinyB + A_CENTER)
end

function PRO.drawVarioPanel(cBg, cPx)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  local act = PRO.isVarioActive()
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, act and ("VARIO [" .. tr("on") .. "]") or ("VARIO [" .. tr("off") .. "]"), cBg + GFX.fTinyB + A_CENTER)

  local netV = PRO.varioVspd - (PRO.varioSink10 / 10.0)
  local bx, by, bw, bh = gx + 10, gy + 24, 18, 102
  lcd.drawRectangle(bx, by, bw, bh, cPx)
  local midY = by + math.floor(bh / 2)
  lcd.drawLine(bx - 2, midY, bx + bw + 2, midY, SOLID, cPx)
  if PRO.varioHasSens then
    local cl = math.max(-5.0, math.min(5.0, netV))
    local fh = math.floor((math.abs(cl) / 5.0) * (bh / 2 - 3))
    if cl >= 0 then lcd.drawFilledRectangle(bx + 2, midY - fh, bw - 4, math.max(1, fh), cPx)
    else lcd.drawFilledRectangle(bx + 2, midY, bw - 4, math.max(1, fh), cPx) end
  end

  local txX = gx + 36
  if PRO.varioHasSens then
    lcd.drawText(txX, gy + 26, string.format("%s %+.1fm/s", tr("vrClimbLbl"), PRO.varioVspd), cPx + GFX.fTinyB)
    lcd.drawText(txX, gy + 46, string.format("%s %+.1fm/s", tr("vrNetLbl"), netV), cPx + GFX.fTinyB)
    lcd.drawText(txX, gy + 72, string.format("%s %.0fm", tr("vrAltLbl"), PRO.varioAlt), cPx + GFX.fSmlB)
    lcd.drawText(txX, gy + 104, string.format("%s %.0fm", tr("vrMaxLbl"), PRO.varioMaxAlt), cPx + F_TINY)
  else
    lcd.drawText(txX, gy + 56, tr("vrNoSens"), cPx + GFX.fTinyB)
    lcd.drawText(txX, gy + 76, "VSpd / Alt", cPx + F_TINY)
  end
end

function PRO.tick()
  local now = getTime()
  PRO.fmvTick()
  if PRO.mswTick then PRO.mswTick() end
  if PRO.drvTick then PRO.drvTick() end

  if PRO.statLastTick == 0 then PRO.statLastTick = now end
  local dSec = math.floor((now - PRO.statLastTick) / 100)
  if dSec >= 1 then
    PRO.statLastTick = PRO.statLastTick + dSec * 100
    PRO.radioSec = PRO.radioSec + dSec
    local thrRaw = getValue("ch" .. tostring(GAS.chIdx + 1)) or -1024
    local thrAct
    if GAS.cntrMode or (PRO.CHK and PRO.CHK.thrMode == 2) then
      thrAct = (math.abs(thrRaw) > 120)
    else
      thrAct = (thrRaw > -870)
    end
    local runAct = tx.telemLinkAlive or thrAct
    if runAct then
      PRO.modelSec = PRO.modelSec + dSec
    end
    PRO.statDirty = true
    if PRO.logStepSec then PRO.logStepSec(dSec, runAct) end
    if PRO.grpSampleSec then PRO.grpSampleSec() end
    if PRO.batStepSec then PRO.batStepSec(dSec) end
    if PRO.raceStepSec then PRO.raceStepSec(dSec) end
    if PRO.opsStepSec then PRO.opsStepSec(dSec, runAct) end
  end
  if PRO.statDirty and (now - PRO.statSaveTick >= 6000) then
    PRO.saveStats()
  end

  if PRO.wkEn then
    local dt = getDateTime()
    if dt then
      local curMinId = dt.hour * 60 + dt.min
      if dt.hour == PRO.wkHour and dt.min == PRO.wkMin and PRO.wkLastTrigMin ~= curMinId then
        PRO.wkLastTrigMin = curMinId
        PRO.wkRinging = true
        PRO.wkLastBeep = 0
      end
    end
  else
    PRO.wkRinging = false
  end

  if PRO.wkRinging and (now - PRO.wkLastBeep >= 220) then
    PRO.wkLastBeep = now
    if tx.sounds.alarmBeep then
      playTone(1800, 80, 0)
      playTone(2400, 100, 40)
    end
    if tx.sounds.vibAlarm and playHaptic then playHaptic(35, 0) end
  end

  local sAlt = tx.sensors[10]
  local sVsp = tx.sensors[11]
  local hasAlt = sAlt and sAlt.present
  local hasVsp = sVsp and sVsp.present
  PRO.varioHasSens = hasAlt or hasVsp
  if hasAlt then
    PRO.varioAlt = sAlt.val or 0
    if PRO.varioAlt > PRO.varioMaxAlt then PRO.varioMaxAlt = PRO.varioAlt end
  end
  if hasVsp then PRO.varioVspd = sVsp.val or 0 end

  if PRO.isVarioActive() and PRO.varioHasSens then
    if PRO.varioTone and hasVsp then
      local netV = PRO.varioVspd - (PRO.varioSink10 / 10.0)
      local dead = PRO.varioDead10 / 10.0
      if netV > dead then
        local cl = math.min(5.0, netV)
        local interval = math.max(18, math.floor(68 - cl * 10))
        if (now - PRO.varioLastBeep) >= interval then
          PRO.varioLastBeep = now
          local freq = math.floor(900 + cl * 280)
          playTone(freq, 45, 0)
        end
      elseif netV < -math.max(0.6, dead * 2.0) then
        if (now - PRO.varioLastBeep) >= 85 then
          PRO.varioLastBeep = now
          local freq = math.max(320, math.floor(620 + netV * 45))
          playTone(freq, 70, 0)
        end
      end
    end

    if PRO.varioRaster > 0 and hasAlt then
      local stepNow = math.floor(PRO.varioAlt / PRO.varioRaster)
      if PRO.varioLastStep == nil then
        PRO.varioLastStep = stepNow
      elseif stepNow ~= PRO.varioLastStep then
        PRO.varioLastStep = stepNow
        local announcedAlt = stepNow * PRO.varioRaster
        if playNumber then
          pcall(playNumber, announcedAlt, UNIT_METERS or 9, 0)
        else
          playTone(1500, 60, 0)
        end
      end
    end
  end
end


-- ============================================================================
-- MODULY PROFI TX v28.0: LEHRER/SCHULER (TRN) + MISCHER-ASSISTENT (MXA)
-- ============================================================================
PRO.TRN = {
  MAPS = {
    { name = "AETR", ch = { 1, 2, 4, 3 } },
    { name = "MPX",  ch = { 1, 2, 3, 4 } },
    { name = "TAER", ch = { 2, 3, 4, 1 } }
  },
  OVRS    = { 0, 20, 30, 40 },
  swId    = 0,
  mapIdx  = 1,
  en      = { true, true, true, false },
  weight  = 80,
  ovrIdx  = 2,
  srcIds  = { nil, nil, nil, nil },
  srcKeys = { "tr1", "tr2", "tr3", "tr4" },
  dirty   = false,
  dirtyT  = 0
}

function PRO.trnMarkDirty()
  PRO.TRN.dirty = true
  PRO.TRN.dirtyT = getTime()
end

function PRO.trnProbe()
  local probes = {
    { "tr1", "TR1", "trainer1" },
    { "tr2", "TR2", "trainer2" },
    { "tr3", "TR3", "trainer3" },
    { "tr4", "TR4", "trainer4" }
  }
  for k = 1, 4 do
    PRO.TRN.srcIds[k] = nil
    PRO.TRN.srcKeys[k] = "tr" .. tostring(k)
    if getFieldInfo then
      for _, pNm in ipairs(probes[k]) do
        local ok, fi = pcall(getFieldInfo, pNm)
        if ok and fi and fi.id then
          PRO.TRN.srcIds[k] = fi.id
          PRO.TRN.srcKeys[k] = pNm
          break
        end
      end
    end
  end
  if PRO.TRN.swId == 0 and #MIX_SWITCHES > 1 then
    for _, sw in ipairs(MIX_SWITCHES) do
      if sw.id > 0 and string.sub(sw.label, 1, 2) == "SH" and string.find(sw.label, "v", 1, true) then
        PRO.TRN.swId = sw.id
        break
      end
    end
    if PRO.TRN.swId == 0 then PRO.TRN.swId = MIX_SWITCHES[2].id end
  end
end

function PRO.trnCountLines()
  local cnt = 0
  if not (model and model.getMixesCount and model.getMix) then return 0 end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = 0, n - 1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx and mx.name == "TR_LS" then cnt = cnt + 1 end
    end
  end
  return cnt
end

function PRO.trnIsOverridden()
  local thr = PRO.TRN.OVRS[PRO.TRN.ovrIdx] or 0
  if thr <= 0 then return false end
  local ailP = math.abs(((getValue("ail") or 0) / 1024.0) * 100.0)
  local eleP = math.abs(((getValue("ele") or 0) / 1024.0) * 100.0)
  return (ailP > thr or eleP > thr)
end

function PRO.trnIsStudentActive()
  if PRO.trnCountLines() <= 0 then return false end
  if PRO.TRN.swId == 0 then return false end
  if not etxIsSwitchActive(PRO.TRN.swId) then return false end
  if PRO.trnIsOverridden() then return false end
  return true
end

function PRO.trnSummary()
  local n = PRO.trnCountLines()
  if n > 0 then
    if PRO.trnIsStudentActive() then return tr("on") .. " (" .. tostring(n) .. ")" end
    return tostring(n) .. " CH"
  end
  return tr("off")
end

function PRO.trnRemoveFromEdgeTx()
  if not (model and model.deleteMix and model.getMix) then return end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = n - 1, 0, -1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx and mx.name == "TR_LS" then
        pcall(model.deleteMix, ch, ln)
      end
    end
  end
  tx.etxSyncTick = getTime()
end

function PRO.trnApplyToEdgeTx()
  PRO.trnProbe()
  if PRO.TRN.swId == 0 then return false end
  PRO.trnRemoveFromEdgeTx()

  local effSw = PRO.TRN.swId
  local ovrPct = PRO.TRN.OVRS[PRO.TRN.ovrIdx] or 0
  if ovrPct > 0 then
    if not LOGIC_SW_IDS[10] then probeMixSourcesAndSwitches() end
    local ailOk, ailFi = pcall(getFieldInfo, "ail")
    local eleOk, eleFi = pcall(getFieldInfo, "ele")
    if ailOk and ailFi and ailFi.id and eleOk and eleFi and eleFi.id
      and LOGIC_SW_IDS[10] and LOGIC_SW_IDS[11] and LOGIC_SW_IDS[12] and LOGIC_SW_IDS[13] then
      etxSetLogicalSwitch(11, { func = LS_FUNC_APOS or 5, v1 = ailFi.id, v2 = ovrPct, ["and"] = 0, duration = 0, delay = 0 })
      etxSetLogicalSwitch(12, { func = LS_FUNC_APOS or 5, v1 = eleFi.id, v2 = ovrPct, ["and"] = 0, duration = 0, delay = 0 })
      etxSetLogicalSwitch(13, { func = LS_FUNC_OR or 8, v1 = LOGIC_SW_IDS[11], v2 = LOGIC_SW_IDS[12], ["and"] = 0, duration = 0, delay = 0 })
      etxSetLogicalSwitch(10, { func = LS_FUNC_AND or 7, v1 = PRO.TRN.swId, v2 = -LOGIC_SW_IDS[13], ["and"] = 0, duration = 0, delay = 0 })
      effSw = LOGIC_SW_IDS[10]
    end
  end

  local map = PRO.TRN.MAPS[PRO.TRN.mapIdx] or PRO.TRN.MAPS[1]
  local added = 0
  for k = 1, 4 do
    if PRO.TRN.en[k] and PRO.TRN.srcIds[k] then
      if MIXOP.countTotal() < MIXOP.MAX_TOTAL then
        local chIdx = (map.ch[k] or k) - 1
        local ok = etxInsertCustomMix(chIdx, PRO.TRN.srcIds[k], PRO.TRN.weight, 2, effSw, "TR_LS", 0)
        if ok then added = added + 1 end
      end
    end
  end
  PRO.trnMarkDirty()
  return added > 0
end

function PRO.loadTrnConfig(modelName)
  PRO.TRN.mapIdx = 1
  PRO.TRN.en = { true, true, true, false }
  PRO.TRN.weight = 80
  PRO.TRN.ovrIdx = 2
  local raw = readSdFile("PTX16_TRN.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, vals = string.match(line, "^M:([%w_%-]+)=(.*)$")
    if k == key and vals then
      local a = {}
      for v in string.gmatch(vals, "[^,]+") do a[#a + 1] = tonumber(v) end
      if #a >= 8 then
        PRO.TRN.swId   = math.floor(a[1] or 0)
        PRO.TRN.mapIdx = math.max(1, math.min(#PRO.TRN.MAPS, math.floor(a[2] or 1)))
        PRO.TRN.en[1]  = (a[3] == 1)
        PRO.TRN.en[2]  = (a[4] == 1)
        PRO.TRN.en[3]  = (a[5] == 1)
        PRO.TRN.en[4]  = (a[6] == 1)
        PRO.TRN.weight = math.max(30, math.min(100, math.floor(a[7] or 80)))
        PRO.TRN.ovrIdx = math.max(1, math.min(#PRO.TRN.OVRS, math.floor(a[8] or 2)))
      end
      return true
    end
  end
  return false
end

function PRO.saveTrnConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local newLine = string.format("M:%s=%d,%d,%d,%d,%d,%d,%d,%d",
    key, math.floor(PRO.TRN.swId or 0), PRO.TRN.mapIdx,
    PRO.TRN.en[1] and 1 or 0, PRO.TRN.en[2] and 1 or 0,
    PRO.TRN.en[3] and 1 or 0, PRO.TRN.en[4] and 1 or 0,
    PRO.TRN.weight, PRO.TRN.ovrIdx)
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_TRN.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then outLines[#outLines + 1] = newLine; replaced = true
        elseif #outLines < 16 then outLines[#outLines + 1] = line end
      end
    end
  end
  if not replaced then outLines[#outLines + 1] = newLine end
  if writeSdFile("PTX16_TRN.cfg", table.concat(outLines, "\n") .. "\n") then
    PRO.TRN.dirty = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

function PRO.drawTrainerPanel(cBg, cPx)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  local swAct = (PRO.TRN.swId ~= 0) and etxIsSwitchActive(PRO.TRN.swId)
  local isOvr = swAct and PRO.trnIsOverridden()
  local stTxt = isOvr and tr("trOvrBan") or (swAct and tr("trActBan") or tr("trStbyBan"))
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, stTxt, cBg + GFX.fTinyB + A_CENTER)

  local map = PRO.TRN.MAPS[PRO.TRN.mapIdx] or PRO.TRN.MAPS[1]
  local axLbls = { "AIL", "ELE", "RUD", "THR" }
  local anySrc = false
  for k = 1, 4 do
    local y = gy + 24 + (k - 1) * 21
    local enMark = PRO.TRN.en[k] and "*" or " "
    lcd.drawText(gx + 6, y, string.format("%s%s", axLbls[k], enMark), cPx + GFX.fTinyB)
    local raw = PRO.TRN.srcIds[k] and (getValue(PRO.TRN.srcKeys[k]) or 0) or 0
    if PRO.TRN.srcIds[k] then anySrc = true end
    local pct = math.max(-100, math.min(100, math.floor((raw / 1024.0) * 100 + 0.5)))
    local bx, bw, bh = gx + 48, 76, 10
    local mid = bx + math.floor(bw / 2)
    lcd.drawRectangle(bx, y + 2, bw, bh, cPx)
    lcd.drawLine(mid, y + 1, mid, y + 12, SOLID, cPx)
    local fw = math.floor((math.abs(pct) / 100.0) * (bw / 2 - 2))
    if pct >= 0 then
      if fw > 0 then lcd.drawFilledRectangle(mid, y + 4, fw, bh - 4, cPx) end
    else
      if fw > 0 then lcd.drawFilledRectangle(mid - fw, y + 4, fw, bh - 4, cPx) end
    end
    lcd.drawText(gx + gw - 5, y, "C" .. tostring(map.ch[k]), cPx + F_TINY + A_RIGHT)
  end

  lcd.drawLine(gx + 6, gy + 111, gx + gw - 6, gy + 111, DOTTED, cPx)
  if not anySrc then
    lcd.drawText(gx + math.floor(gw / 2), gy + 116, tr("trNoSig"), cPx + F_TINY + A_CENTER)
  else
    local ovrPct = PRO.TRN.OVRS[PRO.TRN.ovrIdx] or 0
    local ft = string.format("ETX:%d  OVR:%s", PRO.trnCountLines(), (ovrPct > 0) and (ovrPct .. "%") or tr("off"))
    lcd.drawText(gx + math.floor(gw / 2), gy + 116, ft, cPx + GFX.fTinyB + A_CENTER)
  end
end

-- (PRO.MXA 12x ladowane z PTX16_MODS/mxa.lua)

local function flushPendingSaves(force)
  if tx.dirtySys and (not tx.langSkipped) then
    if force or (getTime() - tx.dirtyTick >= 120) then
      saveSystemConfig()
    end
  end
  if tx.dirtyFs then
    if force or (getTime() - tx.dirtyFsTick >= 100) then
      saveFailsafeConfig()
    end
  end
  if DIGI.dirty then
    if force or (getTime() - DIGI.dirtyTick >= 100) then
      saveDigiConfig()
    end
  end
  if SEQ.dirty or MPOS.dirty then
    local dt = SEQ.dirty and (getTime() - SEQ.dirtyTick) or (getTime() - MPOS.dirtyTick)
    if force or dt >= 100 then
      SEQ.saveAdvConfig()
    end
  end
  if PRO.varioDirty then
    if force or (getTime() - PRO.varioDirtyT >= 100) then
      PRO.saveVarioConfig()
    end
  end
  if PRO.TRN.dirty then
    if force or (getTime() - PRO.TRN.dirtyT >= 100) then
      PRO.saveTrnConfig()
    end
  end
  if PRO.MXA.dirty then
    if force or (getTime() - PRO.MXA.dirtyT >= 100) then
      PRO.mxaSaveConfig()
    end
  end
  if PRO.FMV.dirty then
    if force or (getTime() - PRO.FMV.dirtyT >= 100) then
      PRO.fmvSaveConfig()
    end
  end
  if PRO.CHK.dirty then
    if force or (getTime() - PRO.CHK.dirtyT >= 100) then
      PRO.chkSaveConfig()
    end
  end
  if PRO.MSW and PRO.MSW.dirty then
    if force or (getTime() - PRO.MSW.dirtyT >= 100) then
      PRO.mswSaveConfig()
    end
  end
  if PRO.BAT and PRO.BAT.dirty then
    if force or (getTime() - PRO.BAT.dirtyT >= 100) then
      PRO.extSaveConfig()
    end
  end
  if PRO.DRV and PRO.DRV.dirty then
    if force or (getTime() - PRO.DRV.dirtyT >= 100) then
      PRO.drvSaveConfig()
    end
  end
  if PRO.OPS and PRO.OPS.dirty then
    if force or (getTime() - PRO.OPS.dirtyT >= 100) then
      PRO.opsSaveConfig()
    end
  end
  if force and PRO.statDirty then
    PRO.saveStats()
  end
end

-- ============================================================================
-- MODULY PROFI TX v28.3: PWM MIKROSEKUNDY (988..2012us) + BACKUP PTX16_BKP.cfg
-- ============================================================================
PRO.BKP_FILES = {
  "PTX16_SYS.cfg",
  "PTX16_FS.cfg",
  "PTX16_DG.cfg",
  "PTX16_ADV.cfg",
  "PTX16_VAR.cfg",
  "PTX16_TRN.cfg",
  "PTX16_MXA.cfg",
  "PTX16_FMV.cfg",
  "PTX16_CHK.cfg",
  "PTX16_LOG.cfg",
  "PTX16_MSW.cfg",
  "PTX16_EXT.cfg",
  "PTX16_DRV.cfg",
  "PTX16_OPS.cfg",
  "PTX16_STAT.cfg"
}
PRO.bkpCount  = 0
PRO.bkpStatus = ""

function PRO.chToUs(ch, outObj)
  local raw = getValue("ch" .. tostring(ch)) or 0
  local o = outObj or etxGetOutput(ch)
  local ppm = (o and o.ppmCenter) or 0
  local us = math.floor(1500 + ppm + (raw * 0.5) + 0.5)
  return math.max(700, math.min(2300, us))
end

function PRO.probeBackup()
  local raw = readSdFile("PTX16_BKP.cfg")
  if not raw then
    PRO.bkpCount = 0
    return 0
  end
  local cnt = 0
  for _ in string.gmatch(raw, "<<<BEGIN:[%w_%.-]+>>>") do
    cnt = cnt + 1
  end
  PRO.bkpCount = cnt
  return cnt
end

function PRO.exportFullProfile()
  flushPendingSaves(true)
  if not tx.langSkipped then saveSystemConfig() end
  local out = { "# PROFITX16 FULL UI BACKUP " .. APP_VERSION }
  local saved = 0
  for _, fn in ipairs(PRO.BKP_FILES) do
    local data = readSdFile(fn)
    if data and #data > 0 then
      local trimmed = string.gsub(data, "[\r\n]+$", "")
      out[#out + 1] = "<<<BEGIN:" .. fn .. ">>>"
      out[#out + 1] = trimmed
      out[#out + 1] = "<<<END:" .. fn .. ">>>"
      saved = saved + 1
    end
  end
  if saved > 0 and writeSdFile("PTX16_BKP.cfg", table.concat(out, "\n") .. "\n") then
    PRO.bkpCount = saved
    PRO.bkpStatus = "OK " .. tostring(saved) .. "/" .. tostring(#PRO.BKP_FILES)
    tx.sdBadgeTick = getTime()
    return true, saved
  end
  PRO.bkpStatus = "ERR"
  return false, 0
end

function PRO.importFullProfile()
  local raw = readSdFile("PTX16_BKP.cfg")
  if not raw or #raw == 0 then
    PRO.bkpCount = 0
    return false, 0
  end
  local allowed = {}
  for _, fn in ipairs(PRO.BKP_FILES) do allowed[fn] = true end

  local curFile = nil
  local buf = {}
  local restored = 0
  for line in string.gmatch(raw, "[^\r\n]+") do
    local bName = string.match(line, "^<<<BEGIN:([%w_%.-]+)>>>$")
    local eName = string.match(line, "^<<<END:([%w_%.-]+)>>>$")
    if bName and allowed[bName] then
      curFile = bName
      buf = {}
    elseif eName and curFile == eName then
      local payload = table.concat(buf, "\n")
      if #payload > 0 then payload = payload .. "\n" end
      if writeSdFile(curFile, payload) then
        restored = restored + 1
      end
      curFile = nil
      buf = {}
    elseif curFile then
      buf[#buf + 1] = line
    end
  end

  if restored > 0 then
    loadSystemConfig()
    GFX.compact = tx.hdFontCompact
    GFX.setViewport(GFX.ox, GFX.oy, GFX.w, GFX.h)
    loadFailsafeConfig(tx.etxModelName)
    loadDigiConfig(tx.etxModelName)
    DIGI.syncLastRaw()
    SEQ.loadAdvConfig(tx.etxModelName)
    SEQ.ensureDefaults()
    PRO.loadVarioConfig(tx.etxModelName)
    PRO.loadTrnConfig(tx.etxModelName)
    PRO.trnProbe()
    PRO.mxaLoadConfig(tx.etxModelName)
    PRO.fmvLoadConfig(tx.etxModelName)
    PRO.chkLoadConfig(tx.etxModelName)
    PRO.logLoadConfig(tx.etxModelName)
    if PRO.mswLoadConfig then PRO.mswLoadConfig(tx.etxModelName) end
  if PRO.extLoadConfig then PRO.extLoadConfig(tx.etxModelName) end
    if PRO.drvLoadConfig then PRO.drvLoadConfig(tx.etxModelName) end
    if PRO.opsLoadConfig then PRO.opsLoadConfig(tx.etxModelName) end
    PRO.MAP.dirty = true
    PRO.loadStats(tx.etxModelName)
    tx.dirtySys = false; tx.dirtyFs = false; DIGI.dirty = false
    SEQ.dirty = false; MPOS.dirty = false; PRO.varioDirty = false
    PRO.TRN.dirty = false; PRO.MXA.dirty = false; PRO.FMV.dirty = false; PRO.CHK.dirty = false; PRO.MSW.dirty = false; PRO.statDirty = false
    PRO.bkpCount = restored
    PRO.bkpStatus = "IMP " .. tostring(restored) .. "/" .. tostring(#PRO.BKP_FILES)
    tx.sdBadgeTick = getTime()
    return true, restored
  end
  return false, 0
end

-- ============================================================================
-- MODULY PROFI TX v28.4: ALERTY GLOSOWE FAZ LOTU (FM0..8) + TRYMERY CYFROWE
-- ============================================================================
PRO.FMV = {
  PRESETS    = { "fm0", "fm1", "fm2", "fm3", "fm4", "normal", "termik", "speed", "land", "start", "acro", "cruise", "launch", "hold" },
  en         = false,
  items      = {},
  lastFm     = nil,
  bannerTick = 0,
  bannerFm   = 0,
  bannerTag  = "",
  dirty      = false,
  dirtyT     = 0
}

function PRO.fmvResetDefaults()
  PRO.FMV.en = false
  PRO.FMV.items = {}
  for f = 0, 8 do
    PRO.FMV.items[f] = { mode = 0, track = "fm" .. tostring(f) }
  end
  PRO.FMV.lastFm = nil
  PRO.FMV.dirty = false
end

PRO.fmvResetDefaults()

function PRO.fmvGet(fmIdx)
  local f = math.max(0, math.min(8, math.floor(fmIdx or 0)))
  if not PRO.FMV.items[f] then
    PRO.FMV.items[f] = { mode = 0, track = "fm" .. tostring(f) }
  end
  return PRO.FMV.items[f]
end

function PRO.fmvMarkDirty()
  PRO.FMV.dirty = true
  PRO.FMV.dirtyT = getTime()
end

function PRO.fmvModeTag(fmIdx)
  local it = PRO.fmvGet(fmIdx)
  if it.mode == 1 then return "V"
  elseif it.mode == 2 then return "T"
  elseif it.mode == 3 then return "VT"
  else return "" end
end

function PRO.fmvCountActive()
  local cnt = 0
  for f = 0, 8 do
    if PRO.fmvGet(f).mode > 0 then cnt = cnt + 1 end
  end
  return cnt
end

function PRO.fmvPlay(fmIdx, showBanner)
  local f = math.max(0, math.min(8, math.floor(fmIdx or 0)))
  local it = PRO.fmvGet(f)
  local md = it.mode or 0
  if md == 0 then return false end

  if md == 1 or md == 3 then
    local trk = string.lower(string.gsub(it.track or "", "[^%w_%-]", ""))
    if #trk == 0 then trk = "fm" .. tostring(f) end
    if playFile then
      local lc = (tx.langIdx == 1 and "de") or (tx.langIdx == 2 and "en") or "pl"
      local ok = pcall(playFile, "/SOUNDS/" .. lc .. "/" .. trk .. ".wav")
      if not ok then
        ok = pcall(playFile, "/SOUNDS/" .. lc .. "/SYSTEM/" .. trk .. ".wav")
      end
      if not ok then pcall(playFile, trk .. ".wav") end
    end
  end

  if md == 2 or md == 3 then
    local baseF = 820 + f * 150
    if f == 0 then
      playTone(880, 75, 0)
    elseif f == 1 then
      playTone(1040, 55, 0); playTone(1320, 75, 30)
    elseif f == 2 then
      playTone(1180, 50, 0); playTone(1480, 50, 25); playTone(1860, 75, 25)
    else
      playTone(baseF, 55, 0); playTone(math.min(2500, baseF + 320), 75, 30)
    end
  end

  if showBanner then
    PRO.FMV.bannerFm = f
    PRO.FMV.bannerTick = getTime()
    PRO.FMV.bannerTag = (md == 1 and "WAV") or (md == 2 and "TON") or "WAV+TON"
  end
  return true
end

function PRO.fmvLoadConfig(modelName)
  PRO.fmvResetDefaults()
  local raw = readSdFile("PTX16_FMV.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, body = string.match(line, "^M:([%w_%-]+)=(.*)$")
    if k == key and body then
      local enStr, rest = string.match(body, "^([01])|(.*)$")
      if enStr then
        PRO.FMV.en = (enStr == "1")
        local f = 0
        for part in string.gmatch(rest or "", "[^;]+") do
          if f <= 8 then
            local mStr, trk = string.match(part, "^(%d):(.*)$")
            if mStr then
              local it = PRO.fmvGet(f)
              it.mode = math.max(0, math.min(3, tonumber(mStr) or 0))
              if trk and #trk > 0 then it.track = string.sub(trk, 1, 8) end
            end
          end
          f = f + 1
        end
        return true
      end
    end
  end
  return false
end

function PRO.fmvSaveConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local parts = {}
  for f = 0, 8 do
    local it = PRO.fmvGet(f)
    local cleanTrk = string.gsub(it.track or ("fm" .. f), "[^%w_%-]", "")
    if #cleanTrk == 0 then cleanTrk = "fm" .. tostring(f) end
    parts[#parts + 1] = string.format("%d:%s", it.mode or 0, string.sub(cleanTrk, 1, 8))
  end
  local newLine = string.format("M:%s=%d|%s", key, PRO.FMV.en and 1 or 0, table.concat(parts, ";"))
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_FMV.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then outLines[#outLines + 1] = newLine; replaced = true
        elseif #outLines < 16 then outLines[#outLines + 1] = line end
      end
    end
  end
  if not replaced then outLines[#outLines + 1] = newLine end
  if writeSdFile("PTX16_FMV.cfg", table.concat(outLines, "\n") .. "\n") then
    PRO.FMV.dirty = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

function PRO.fmvTick()
  local curFm = tx.etxFmIdx or 0
  if PRO.FMV.lastFm == nil then
    PRO.FMV.lastFm = curFm
    return
  end
  if curFm ~= PRO.FMV.lastFm then
    PRO.FMV.lastFm = curFm
    if PRO.FMV.en and (tx.screen == "INFO" or tx.screen == "MENU") then
      PRO.fmvPlay(curFm, true)
    end
  end
end

-- ============================================================================
-- KALIBRACJA I PODGLAD TRYMEROW CYFROWYCH + TRANSFER TRIM -> SUBTRIM (PRO.TRM)
-- ============================================================================
PRO.TRM = {
  AXES = {
    { key = "trim-ail", src = "ail", lbl = "AIL", etxIdx = 3, defCh = 1 },
    { key = "trim-ele", src = "ele", lbl = "ELE", etxIdx = 1, defCh = 2 },
    { key = "trim-rud", src = "rud", lbl = "RUD", etxIdx = 0, defCh = 4 },
    { key = "trim-thr", src = "thr", lbl = "THR", etxIdx = 2, defCh = 3 }
  },
  RAW_STEPS = { 2, 4, 8, 16 },  -- kroki raw (1..4 klikniecia cyfrowe)
  SUB_STEPS = { 1, 2, 5, 10 },  -- kroki subtrim 0.1% / 0.2% / 0.5% / 1.0%
  stepIdx   = 2,
  fmIdx     = 0,
  msgTick   = 0,
  msgText   = ""
}

function PRO.trmHasNativeApi()
  return (model ~= nil and model.getTrimValue ~= nil and model.setTrimValue ~= nil)
end

function PRO.trmGetRaw(axIdx, fmIdx)
  local ax = PRO.TRM.AXES[axIdx]
  if not ax then return 0 end
  local f = (fmIdx ~= nil) and fmIdx or (tx.etxFmIdx or 0)
  if PRO.trmHasNativeApi() then
    local ok, v = pcall(model.getTrimValue, f, ax.etxIdx)
    if ok and type(v) == "number" then
      return math.max(-1024, math.min(1024, math.floor(v)))
    end
  end
  local live = getValue(ax.key) or 0
  return math.max(-1024, math.min(1024, math.floor(live)))
end

function PRO.trmSetRaw(axIdx, fmIdx, newRaw)
  local ax = PRO.TRM.AXES[axIdx]
  if not ax then return false end
  local v = math.max(-512, math.min(512, math.floor(newRaw or 0)))
  if PRO.trmHasNativeApi() then
    local ok = pcall(model.setTrimValue, fmIdx or (tx.etxFmIdx or 0), ax.etxIdx, v)
    if ok then tx.etxSyncTick = getTime(); return true end
  end
  return false
end

function PRO.trmFindOutputCh(axIdx)
  local ax = PRO.TRM.AXES[axIdx]
  if not ax then return 1 end
  local srcId = nil
  if getFieldInfo then
    local ok, fi = pcall(getFieldInfo, ax.src)
    if ok and fi and fi.id then srcId = fi.id end
  end
  local inpIdx = etxFindInputForStick(ax.src)
  local inpSrcId = nil
  if inpIdx and getFieldInfo then
    local ok2, fi2 = pcall(getFieldInfo, "input" .. tostring(inpIdx + 1))
    if ok2 and fi2 and fi2.id then inpSrcId = fi2.id end
  end
  local list = etxListAllMixes()
  for _, e in ipairs(list) do
    local s = e.mix and e.mix.source
    if (srcId and s == srcId) or (inpSrcId and s == inpSrcId) then
      return e.ch
    end
  end
  return ax.defCh
end

function PRO.trmStepAxis(axIdx, dir)
  local f = PRO.TRM.fmIdx or (tx.etxFmIdx or 0)
  if PRO.trmHasNativeApi() then
    local cur = PRO.trmGetRaw(axIdx, f)
    local stp = PRO.TRM.RAW_STEPS[PRO.TRM.stepIdx] or 4
    return PRO.trmSetRaw(axIdx, f, cur + dir * stp)
  else
    local ch = PRO.trmFindOutputCh(axIdx)
    local o = etxGetOutput(ch)
    local stp = PRO.TRM.SUB_STEPS[PRO.TRM.stepIdx] or 2
    o.offset = math.max(-1000, math.min(1000, (o.offset or 0) + dir * stp))
    return etxSetOutput(ch, o)
  end
end

function PRO.trmZeroAxis(axIdx)
  local f = PRO.TRM.fmIdx or (tx.etxFmIdx or 0)
  if PRO.trmHasNativeApi() then
    local cur = PRO.trmGetRaw(axIdx, f)
    if cur ~= 0 then
      return PRO.trmSetRaw(axIdx, f, 0)
    end
  end
  local ch = PRO.trmFindOutputCh(axIdx)
  local o = etxGetOutput(ch)
  o.offset = 0
  return etxSetOutput(ch, o)
end

function PRO.trmTransferToSubtrim(axIdx)
  local f = PRO.TRM.fmIdx or (tx.etxFmIdx or 0)
  local raw = PRO.trmGetRaw(axIdx, f)
  local delta = math.floor((raw / 512.0) * 250.0 + (raw >= 0 and 0.5 or -0.5))
  if delta == 0 then return false end
  local ch = PRO.trmFindOutputCh(axIdx)
  local o = etxGetOutput(ch)
  o.offset = math.max(-1000, math.min(1000, (o.offset or 0) + delta))
  local ok = etxSetOutput(ch, o)
  if ok then
    PRO.trmSetRaw(axIdx, f, 0)
    PRO.TRM.msgTick = getTime()
    PRO.TRM.msgText = string.format("CH%02d %s", ch, tr("trmSubSaved"))
  end
  return ok
end

function PRO.trmTransferAll()
  local cnt = 0
  for i = 1, 4 do
    if PRO.trmTransferToSubtrim(i) then cnt = cnt + 1 end
  end
  if cnt > 0 then
    PRO.TRM.msgTick = getTime()
    PRO.TRM.msgText = tostring(cnt) .. "x " .. tr("trmSubSaved")
  end
  return cnt
end

function PRO.trmSummaryTag()
  local nz = 0
  for i = 1, 4 do
    if math.abs(PRO.trmGetRaw(i, tx.etxFmIdx or 0)) >= 2 then nz = nz + 1 end
  end
  if nz == 0 then return "0/4" end
  return tostring(nz) .. "/4 *"
end

function PRO.trmFormatAxisVal(axIdx)
  local f = PRO.TRM.fmIdx or (tx.etxFmIdx or 0)
  local raw = PRO.trmGetRaw(axIdx, f)
  local clicks = math.floor((raw / 4.0) + (raw >= 0 and 0.5 or -0.5))
  local ch = PRO.trmFindOutputCh(axIdx)
  if PRO.trmHasNativeApi() then
    return string.format("%+d (C%d)", clicks, ch)
  else
    local o = etxGetOutput(ch)
    local subP = (o.offset or 0) / 10.0
    if raw ~= 0 then
      return string.format("%+d / %+.1f%%", clicks, subP)
    end
    return string.format("0 / %+.1f%%", subP)
  end
end

function PRO.drawTrimPanel(cBg, cPx)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  local f = PRO.TRM.fmIdx or (tx.etxFmIdx or 0)
  local modeTag = PRO.trmHasNativeApi() and "TRM" or "SUB"
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("FM%d  %s  x%d", f, modeTag, math.floor((PRO.TRM.RAW_STEPS[PRO.TRM.stepIdx] or 4) / 2)), cBg + GFX.fTinyB + A_CENTER)

  for i = 1, 4 do
    local ax = PRO.TRM.AXES[i]
    local y = gy + 23 + (i - 1) * 21
    local raw = PRO.trmGetRaw(i, f)
    local clicks = math.floor((raw / 4.0) + (raw >= 0 and 0.5 or -0.5))
    lcd.drawText(gx + 6, y, ax.lbl, cPx + GFX.fTinyB)
    local bx, bw, bh = gx + 36, 78, 10
    local mid = bx + math.floor(bw / 2)
    lcd.drawRectangle(bx, y + 2, bw, bh, cPx)
    lcd.drawLine(mid, y + 1, mid, y + 12, SOLID, cPx)
    local cl = math.max(-512, math.min(512, raw))
    local fw = math.floor((math.abs(cl) / 512.0) * (bw / 2 - 2))
    if cl >= 0 then
      if fw > 0 then lcd.drawFilledRectangle(mid, y + 4, fw, bh - 4, cPx) end
    else
      if fw > 0 then lcd.drawFilledRectangle(mid - fw, y + 4, fw, bh - 4, cPx) end
    end
    local rTxt = (clicks == 0) and "0" or string.format("%+d", clicks)
    lcd.drawText(gx + gw - 5, y, rTxt, cPx + GFX.fTinyB + A_RIGHT)
    if clicks == 0 then
      lcd.drawFilledRectangle(mid - 1, y + 4, 3, 6, cPx)
    end
  end

  lcd.drawLine(gx + 6, gy + 109, gx + gw - 6, gy + 109, DOTTED, cPx)
  if PRO.TRM.msgTick > 0 and (getTime() - PRO.TRM.msgTick < 180) then
    lcd.drawText(gx + math.floor(gw / 2), gy + 114, PRO.TRM.msgText, cPx + GFX.fTinyB + A_CENTER)
  else
    local t5 = math.floor(((getValue("trim-t5") or getValue("t5") or 0) / 512.0) * 100 + 0.5)
    local t6 = math.floor(((getValue("trim-t6") or getValue("t6") or 0) / 512.0) * 100 + 0.5)
    lcd.drawText(gx + math.floor(gw / 2), gy + 114, string.format("T5:%+d%%  T6:%+d%%", t5, t6), cPx + F_TINY + A_CENTER)
  end
end

-- ============================================================================
-- MODULY PROFI TX v28.5: AKTYWNA CHECKLISTA SAFETY (PRO.CHK) + MODEL MAP (PRO.MAP)
-- ============================================================================
PRO.CHK = {
  thrMode     = 1, -- 0=WYL, 1=DOL (-100%), 2=SRODEK (0%)
  autoPass    = false,
  sw          = { 0, 0, 0, 0 },
  retMenu     = nil,
  retSub      = nil,
  retCursor   = 1,
  okSinceTick = 0,
  msgTick     = 0,
  dirty       = false,
  dirtyT      = 0
}

function PRO.chkResetDefaults(modelName)
  local nm = string.upper(tostring(modelName or (tx and tx.etxModelName) or ""))
  local isBoat = (string.find(nm, "SCHIFF", 1, true) ~= nil or string.find(nm, "BOOT", 1, true) ~= nil
    or string.find(nm, "PANZER", 1, true) ~= nil or string.find(nm, "LODZ", 1, true) ~= nil
    or string.find(nm, "CZOLG", 1, true) ~= nil)
  PRO.CHK.thrMode  = isBoat and 2 or 1
  PRO.CHK.autoPass = false
  PRO.CHK.sw       = { 0, 0, 0, 0 }
  PRO.CHK.dirty    = false
end

function PRO.chkMarkDirty()
  PRO.CHK.dirty = true
  PRO.CHK.dirtyT = getTime()
  if PRO.MAP then PRO.MAP.dirty = true end
end

function PRO.chkLoadConfig(modelName)
  PRO.chkResetDefaults(modelName)
  local raw = readSdFile("PTX16_CHK.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, vals = string.match(line, "^M:([%w_%-]+)=(.*)$")
    if k == key and vals then
      local a = {}
      for v in string.gmatch(vals, "[^,]+") do a[#a + 1] = tonumber(v) end
      if #a >= 6 then
        PRO.CHK.thrMode  = math.max(0, math.min(2, math.floor(a[1] or 1)))
        PRO.CHK.autoPass = (a[2] == 1)
        for i = 1, 4 do
          PRO.CHK.sw[i] = math.floor(a[2 + i] or 0)
        end
      end
      return true
    end
  end
  return false
end

function PRO.chkSaveConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local newLine = string.format("M:%s=%d,%d,%d,%d,%d,%d",
    key, PRO.CHK.thrMode or 0, PRO.CHK.autoPass and 1 or 0,
    math.floor(PRO.CHK.sw[1] or 0), math.floor(PRO.CHK.sw[2] or 0),
    math.floor(PRO.CHK.sw[3] or 0), math.floor(PRO.CHK.sw[4] or 0))
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_CHK.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then outLines[#outLines + 1] = newLine; replaced = true
        elseif #outLines < 16 then outLines[#outLines + 1] = line end
      end
    end
  end
  if not replaced then outLines[#outLines + 1] = newLine end
  if writeSdFile("PTX16_CHK.cfg", table.concat(outLines, "\n") .. "\n") then
    PRO.CHK.dirty = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

function PRO.chkCountRules()
  local c = (PRO.CHK.thrMode > 0) and 1 or 0
  for i = 1, 4 do
    if (PRO.CHK.sw[i] or 0) ~= 0 then c = c + 1 end
  end
  return c
end

function PRO.chkSummaryTag()
  if not tx.safetyBoot then return tr("off") end
  return tr("on") .. " (" .. tostring(PRO.chkCountRules()) .. ")"
end

function PRO.chkEval()
  local items = {}
  local failCnt = 0

  if PRO.CHK.thrMode > 0 then
    local raw = getValue("thr") or 0
    local pct = math.max(-100, math.min(100, math.floor((raw / 1024.0) * 100 + 0.5)))
    local ok = false
    local req = ""
    if PRO.CHK.thrMode == 1 then
      ok = (pct <= -85)
      req = "-100%"
    else
      ok = (math.abs(pct) <= 15)
      req = "0%"
    end
    if not ok then failCnt = failCnt + 1 end
    items[#items + 1] = {
      lbl = tr("sfThrRow"),
      req = req,
      cur = string.format("%+d%%", pct),
      ok  = ok
    }
  end

  for i = 1, 4 do
    local sid = PRO.CHK.sw[i] or 0
    if sid ~= 0 then
      local ok = etxIsSwitchActive(sid)
      if not ok then failCnt = failCnt + 1 end
      local sLbl = etxGetSwitchLabel(sid)
      items[#items + 1] = {
        lbl = tr("chkSwSlot") .. tostring(i) .. ": " .. sLbl,
        req = sLbl,
        cur = ok and tr("btnOk") or "!",
        ok  = ok
      }
    end
  end

  return (failCnt == 0), items, failCnt
end

function PRO.chkCaptureCurrent()
  probeMixSourcesAndSwitches()
  local thrRaw = getValue("thr") or 0
  local thrPct = math.floor((thrRaw / 1024.0) * 100 + 0.5)
  if thrPct <= -70 then
    PRO.CHK.thrMode = 1
  elseif math.abs(thrPct) <= 25 then
    PRO.CHK.thrMode = 2
  end

  -- Zbierz najpierw przelaczniki fizyczne uzywane w tym modelu, a potem SA..SH
  local usedBase = {}
  if PRO.mapBuild then
    PRO.mapBuild()
    for _, it in ipairs(PRO.MAP.items) do
      if it.cat == "SW" then usedBase[#usedBase + 1] = it.name end
    end
  end
  local order = {}
  local seenB = {}
  for _, b in ipairs(usedBase) do
    if not seenB[b] then seenB[b] = true; order[#order + 1] = b end
  end
  for _, b in ipairs({ "SF", "SA", "SB", "SC", "SD", "SE", "SG", "SH" }) do
    if not seenB[b] then seenB[b] = true; order[#order + 1] = b end
  end

  local picked = {}
  for _, base in ipairs(order) do
    if #picked >= 4 then break end
    for _, sw in ipairs(MIX_SWITCHES) do
      if sw.id > 0 and string.sub(sw.label, 1, 2) == base and etxIsSwitchActive(sw.id) then
        picked[#picked + 1] = sw.id
        break
      end
    end
  end
  for i = 1, 4 do PRO.CHK.sw[i] = picked[i] or 0 end
  PRO.chkSaveConfig()
  PRO.CHK.msgTick = getTime()
  return #picked
end

function PRO.openSafetyScreen(retMenu, retSub, retCursor)
  PRO.CHK.retMenu     = retMenu
  PRO.CHK.retSub      = retSub
  PRO.CHK.retCursor   = retCursor or 1
  PRO.CHK.okSinceTick = 0
  tx.screen = "SAFETY"
end

function PRO.leaveSafetyScreen()
  if PRO.CHK.retMenu then
    tx.screen = "MENU"
    tx.menu   = PRO.CHK.retMenu
    tx.sub    = PRO.CHK.retSub or "ROOT"
    tx.cursor = PRO.CHK.retCursor or 1
    PRO.CHK.retMenu = nil; PRO.CHK.retSub = nil
  else
    tx.screen = "INFO"
  end
end

function PRO.drawSafetyScreen(cBg, cPx)
  local allOk, items, failCnt = PRO.chkEval()
  local now = getTime()

  -- Automatyczne przejscie przy starcie, jesli wlaczone Auto-Pass i wszystkie warunki OK
  if allOk and PRO.CHK.autoPass and (not PRO.CHK.retMenu) then
    if PRO.CHK.okSinceTick == 0 then
      PRO.CHK.okSinceTick = now
    elseif (now - PRO.CHK.okSinceTick) >= 35 then
      playTone(1500, 45, 0)
      PRO.leaveSafetyScreen()
      return
    end
  else
    PRO.CHK.okSinceTick = 0
  end

  local hdrTag = allOk and (" [" .. tr("btnOk") .. "]") or (" [! " .. tostring(failCnt) .. "]")
  lcd.drawFilledRectangle(LCD_X + 10, LCD_Y + 6, LCD_W - 20, 20, cPx)
  lcd.drawText(LCD_X + 16, LCD_Y + 8, tr("sfTitle") .. hdrTag, cBg + GFX.fTinyB)
  lcd.drawText(LCD_X + LCD_W - 16, LCD_Y + 8, string.sub(tx.etxModelName, 1, 12), cBg + GFX.fTinyB + A_RIGHT)

  if #items == 0 then
    lcd.drawText(LCD_CX, LCD_Y + 46, tr("sfHfOff"), cPx + GFX.fSmlB + A_CENTER)
    lcd.drawText(LCD_CX, LCD_Y + 82, tr("sfLine1"), cPx + GFX.fTinyB + A_CENTER)
    lcd.drawText(LCD_CX, LCD_Y + 104, tr("sfLine2"), cPx + GFX.fTinyB + A_CENTER)
  else
    local y0 = LCD_Y + 32
    local rowH = 21
    for i = 1, math.min(5, #items) do
      local it = items[i]
      local ry = y0 + (i - 1) * rowH
      if not it.ok then
        lcd.drawFilledRectangle(LCD_X + 14, ry, LCD_W - 28, 18, cPx)
        lcd.drawText(LCD_X + 20, ry + 1, it.lbl, cBg + GFX.fTinyB)
        lcd.drawText(LCD_X + LCD_W - 20, ry + 1, it.cur .. " -> " .. it.req .. " [!]", cBg + GFX.fTinyB + A_RIGHT)
      else
        lcd.drawRectangle(LCD_X + 14, ry, LCD_W - 28, 18, cPx)
        lcd.drawText(LCD_X + 20, ry + 1, it.lbl, cPx + GFX.fTinyB)
        lcd.drawText(LCD_X + LCD_W - 20, ry + 1, it.cur .. " [OK]", cPx + GFX.fTinyB + A_RIGHT)
      end
    end
  end

  lcd.drawLine(LCD_X + 14, LCD_Y + 142, LCD_X + LCD_W - 14, LCD_Y + 142, DOTTED, cPx)
  local footTxt
  if allOk then
    footTxt = (PRO.CHK.autoPass and not PRO.CHK.retMenu) and tr("sfAutoOk") or tr("sfReadyHint")
  else
    footTxt = tr("sfWarnHint")
  end
  lcd.drawText(LCD_CX, LCD_Y + 147, footTxt, cPx + GFX.fTinyB + A_CENTER)
end

function PRO.drawChkPanel(cBg, cPx)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  local allOk, items = PRO.chkEval()
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, allOk and ("SAFETY: " .. tr("chkReady")) or ("SAFETY: " .. tr("chkWarn")), cBg + GFX.fTinyB + A_CENTER)

  local thrRaw = getValue("thr") or 0
  local thrPct = math.max(-100, math.min(100, math.floor((thrRaw / 1024.0) * 100 + 0.5)))
  lcd.drawText(gx + 6, gy + 22, string.format("THR: %+d%%", thrPct), cPx + GFX.fTinyB)
  local bx, bw, bh = gx + 84, 76, 10
  lcd.drawRectangle(bx, gy + 24, bw, bh, cPx)
  local fill = math.floor(((thrPct + 100) / 200.0) * (bw - 4))
  if fill > 0 then lcd.drawFilledRectangle(bx + 2, gy + 26, fill, bh - 4, cPx) end

  local y = gy + 41
  for i = 1, 4 do
    local sid = PRO.CHK.sw[i] or 0
    local lbl = (sid ~= 0) and etxGetSwitchLabel(sid) or "---"
    local st  = (sid == 0) and "-" or (etxIsSwitchActive(sid) and tr("btnOk") or "!")
    if sid ~= 0 and not etxIsSwitchActive(sid) then
      lcd.drawFilledRectangle(gx + 6, y, gw - 12, 14, cPx)
      lcd.drawText(gx + 10, y, string.format("S%d: %s", i, lbl), cBg + F_TINY)
      lcd.drawText(gx + gw - 10, y, "[!]", cBg + GFX.fTinyB + A_RIGHT)
    else
      lcd.drawText(gx + 10, y, string.format("S%d: %s", i, lbl), cPx + F_TINY)
      lcd.drawText(gx + gw - 10, y, st, cPx + GFX.fTinyB + A_RIGHT)
    end
    y = y + 16
  end

  lcd.drawLine(gx + 6, gy + 109, gx + gw - 6, gy + 109, DOTTED, cPx)
  if PRO.CHK.msgTick > 0 and (getTime() - PRO.CHK.msgTick < 180) then
    lcd.drawText(gx + math.floor(gw / 2), gy + 114, tr("chkCaptOk"), cPx + GFX.fTinyB + A_CENTER)
  else
    lcd.drawText(gx + math.floor(gw / 2), gy + 114, string.format("%s: %d", tr("chkReady"), #items), cPx + F_TINY + A_CENTER)
  end
end

-- ============================================================================
-- MAPA PRZYPISAN MODELU (PRO.MAP): SKANER PRZELACZNIKOW, POKRETEL I LOGIKI
-- ============================================================================
PRO.MAP = {
  filterIdx    = 1, -- 1=WSZ., 2=PRZEL., 3=POKR., 4=LOGIK
  items        = {},
  totalCount   = 0,
  dirty        = true,
  lastSyncTick = -1,
  retMenu      = "SPEICHER",
  retSub       = "ROOT",
  retCursor    = 7
}

function PRO.mapBaseFromSwLabel(lbl)
  if not lbl or lbl == "---" then return nil, nil end
  local clean = string.gsub(lbl, "^!", "")
  local lsNum = string.match(clean, "^L(%d%d?)$")
  if lsNum then
    return string.format("L%02d", tonumber(lsNum)), "LS"
  end
  local sw2 = string.match(clean, "^(S[A-L])")
  if sw2 then return sw2, "SW" end
  local sw3 = string.match(clean, "^(SW[1-6])")
  if sw3 then return sw3, "SW" end
  return nil, nil
end

function PRO.mapBaseFromSrcLabel(lbl)
  if not lbl then return nil, nil end
  if lbl == "S1" or lbl == "S2" or lbl == "LS" or lbl == "RS" or lbl == "6POS" or lbl == "T5" or lbl == "T6" then
    return lbl, "POT"
  end
  if string.match(lbl, "^S[A-L]$") then return lbl, "SW" end
  return nil, nil
end

function PRO.mapBuild()
  local byKey = {}
  local function addBind(base, cat, desc)
    if not base or not cat or not desc then return end
    local rec = byKey[base]
    if not rec then
      rec = { name = base, cat = cat, binds = {}, seen = {} }
      byKey[base] = rec
    end
    if not rec.seen[desc] then
      rec.seen[desc] = true
      rec.binds[#rec.binds + 1] = desc
    end
  end

  local function addSwId(swId, descPrefix)
    if not swId or swId == 0 then return end
    local sLbl = etxGetSwitchLabel(swId)
    local base, cat = PRO.mapBaseFromSwLabel(sLbl)
    if base then addBind(base, cat, descPrefix .. " (" .. sLbl .. ")") end
  end

  -- 1. Miksery EdgeTX (zrodla + przelaczniki aktywujace)
  local mList = etxListAllMixes()
  for _, e in ipairs(mList) do
    local mx = e.mix
    local mNm = (mx.name and #mx.name > 0) and mx.name or ("L" .. tostring(e.line + 1))
    local sLbl = etxGetSourceLabel(mx.source)
    local sBase, sCat = PRO.mapBaseFromSrcLabel(sLbl)
    if sBase then
      addBind(sBase, sCat, string.format("MIX CH%02d %s", e.ch, mNm))
    end
    if mx.switch and mx.switch ~= 0 then
      addSwId(mx.switch, string.format("MIX CH%02d %s", e.ch, mNm))
    end
  end

  -- 1b. Wejscia D/R i Expo (GEBER Inputs: przelaczniki na liniach D/R)
  for _, ax in ipairs(tx.axes) do
    local inpIdx = etxFindInputForStick(ax.src)
    if inpIdx then
      local icnt = PRO.inpGetCount(inpIdx)
      for ln = 0, icnt - 1 do
        local _, inp = PRO.inpGetLine(inpIdx, ln)
        if inp and inp.switch and inp.switch ~= 0 then
          addSwId(inp.switch, string.format("D/R %s L%d", string.upper(ax.src), ln + 1))
        end
      end
    end
  end

  -- 2. Fazy lotu FM1..FM8
  for f = 1, FM_MAX_COUNT - 1 do
    local fm = etxGetFlightMode(f)
    if fm and fm.switch and fm.switch ~= 0 then
      local fnm = (fm.name and #fm.name > 0) and (" " .. string.sub(fm.name, 1, 6)) or ""
      addSwId(fm.switch, "FM" .. tostring(f) .. fnm)
    end
  end

  -- 3. Funkcje specjalne SF1..SF16
  for i = 1, SF.MAX do
    local cf = SF.get(i)
    if cf and (cf.switch or 0) ~= 0 then
      local meta = SF.getFuncMeta(cf.func)
      local tag = string.format("SF%02d %s", i, string.sub(SF.funcLabel(meta), 1, 7))
      addSwId(cf.switch, tag)
    end
  end

  -- 4. Przelaczniki logiczne L01..L16
  for i = 1, 16 do
    local ls = etxGetLogicalSwitch(i)
    local meta = etxGetLsFuncMeta(ls.func)
    if meta.kind ~= "none" then
      local lTag = string.format("L%02d %s", i, meta.label)
      if meta.kind == "sw_sw" then
        addSwId(ls.v1, lTag)
        addSwId(ls.v2, lTag)
      elseif meta.kind == "src_val" or meta.kind == "src_src" then
        local b1, c1 = PRO.mapBaseFromSrcLabel(etxGetLsSourceLabel(ls.v1))
        if b1 then addBind(b1, c1, lTag) end
        if meta.kind == "src_src" then
          local b2, c2 = PRO.mapBaseFromSrcLabel(etxGetLsSourceLabel(ls.v2))
          if b2 then addBind(b2, c2, lTag) end
        end
      end
      if ls["and"] and ls["and"] ~= 0 then
        addSwId(ls["and"], lTag .. "&")
      end
    end
  end

  -- 5. Pokretla DIGI S1 / S2
  for k = 1, 2 do
    local s = DIGI.slots[k]
    if s and s.kind ~= "NONE" then
      addBind("S" .. tostring(k), "POT", "DIGI: " .. DIGI.getTargetLabel(s))
    end
  end

  -- 6. Moduly PROFI TX (Vario, Trainer, Sequencer, MultiPos, Checklista SAFETY)
  if PRO.varioEn and PRO.varioSwId ~= 0 then addSwId(PRO.varioSwId, "VARIO") end
  if PRO.trnCountLines() > 0 and PRO.TRN.swId ~= 0 then addSwId(PRO.TRN.swId, "L/S TRN") end
  if SEQ.countActiveLines() > 0 and SEQ.swId ~= 0 then addSwId(SEQ.swId, "SEQ CH" .. tostring(SEQ.mainCh)) end
  if MPOS.countActiveLines() > 0 then
    if MPOS.modeIdx == 2 then
      addBind("6POS", "POT", "MPOS CH" .. tostring(MPOS.ch))
    else
      local n1 = MPOS.SW_NAMES[MPOS.sw1Idx]
      if n1 then addBind(n1, "SW", "MPOS CH" .. tostring(MPOS.ch)) end
      if MPOS.modeIdx == 3 then
        local n2 = MPOS.SW_NAMES[MPOS.sw2Idx]
        if n2 then addBind(n2, "SW", "MPOS CH" .. tostring(MPOS.ch)) end
      end
    end
  end
  if tx.safetyBoot then
    for i = 1, 4 do
      if (PRO.CHK.sw[i] or 0) ~= 0 then addSwId(PRO.CHK.sw[i], "SAFETY") end
    end
  end
  if PRO.MSW and PRO.MSW.items then
    for i = 1, PRO.MSW.count do
      local it = PRO.MSW.items[i]
      if it and (it.swId or 0) ~= 0 then addSwId(it.swId, string.format("MSW F%02d", i)) end
    end
  end
  if PRO.RACE and (PRO.RACE.swId or 0) ~= 0 then
    addSwId(PRO.RACE.swId, "RACE TMR")
  end

  -- Uporzadkowana lista koncowa: POKRETLA -> PRZELACZNIKI -> LOGIKA
  local fixedOrder = { "S1","S2","LS","RS","6POS","T5","T6","SA","SB","SC","SD","SE","SF","SG","SH","SI","SJ","SK","SL","SW1","SW2","SW3","SW4","SW5","SW6" }
  for n = 1, 16 do fixedOrder[#fixedOrder + 1] = string.format("L%02d", n) end

  local res = {}
  local total = 0
  for _, nm in ipairs(fixedOrder) do
    local rec = byKey[nm]
    if rec then
      res[#res + 1] = rec
      total = total + #rec.binds
    end
  end
  PRO.MAP.items = res
  PRO.MAP.totalCount = total
  PRO.MAP.dirty = false
  PRO.MAP.lastSyncTick = tx.etxSyncTick or 0
  return res
end

function PRO.mapEnsureFresh()
  if PRO.MAP.dirty or PRO.MAP.lastSyncTick ~= (tx.etxSyncTick or 0) then
    PRO.mapBuild()
  end
end

function PRO.mapSummaryTag()
  PRO.mapEnsureFresh()
  return tostring(#PRO.MAP.items) .. tr("mpActUnit")
end

function PRO.mapFilteredList()
  PRO.mapEnsureFresh()
  local f = PRO.MAP.filterIdx or 1
  if f == 1 then return PRO.MAP.items end
  local want = (f == 2) and "SW" or ((f == 3) and "POT" or "LS")
  local out = {}
  for _, it in ipairs(PRO.MAP.items) do
    if it.cat == want then out[#out + 1] = it end
  end
  return out
end

function PRO.mapLiveState(it)
  if not it then return "---", nil end
  if it.cat == "POT" then
    local kMap = { S1 = HW.pot1Key, S2 = HW.pot2Key, LS = HW.sl1Key, RS = HW.sl2Key, ["6POS"] = HW.pos6Key, T5 = "trim-t5", T6 = "trim-t6" }
    local raw = getValue(kMap[it.name] or string.lower(it.name)) or 0
    local denom = (it.name == "T5" or it.name == "T6") and 512.0 or 1024.0
    local pct = math.max(-100, math.min(100, math.floor((raw / denom) * 100 + 0.5)))
    return string.format("%+d%%", pct), pct
  elseif it.cat == "LS" then
    local n = tonumber(string.sub(it.name, 2)) or 1
    local act = etxIsLogicalSwitchActive(n)
    return act and tr("on") or tr("off"), nil
  else
    for _, sw in ipairs(MIX_SWITCHES) do
      if sw.id > 0 and string.sub(sw.label, 1, #it.name) == it.name and etxIsSwitchActive(sw.id) then
        return sw.label, nil
      end
    end
    return "---", nil
  end
end

function PRO.drawMapPanel(cBg, cPx, filtered)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)

  local selIt = (tx.cursor >= 3) and filtered[tx.cursor - 2] or nil
  if not selIt then
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, tr("mpSummary"), cBg + GFX.fTinyB + A_CENTER)
    local swC, potC, lsC = 0, 0, 0
    for _, it in ipairs(PRO.MAP.items) do
      if it.cat == "SW" then swC = swC + 1
      elseif it.cat == "POT" then potC = potC + 1
      else lsC = lsC + 1 end
    end
    lcd.drawText(gx + 8, gy + 26, (L10N.get(L10N.mapFilters, 2) or "SW") .. ": " .. tostring(swC), cPx + GFX.fTinyB)
    lcd.drawText(gx + 8, gy + 44, (L10N.get(L10N.mapFilters, 3) or "POT") .. ": " .. tostring(potC), cPx + GFX.fTinyB)
    lcd.drawText(gx + 8, gy + 62, (L10N.get(L10N.mapFilters, 4) or "LS") .. ": " .. tostring(lsC), cPx + GFX.fTinyB)
    lcd.drawText(gx + 8, gy + 82, "DIGI: " .. tostring(DIGI.countActive()) .. "/2", cPx + F_TINY)
    lcd.drawText(gx + 8, gy + 96, "SAFETY: " .. PRO.chkSummaryTag(), cPx + F_TINY)
    lcd.drawLine(gx + 6, gy + 112, gx + gw - 6, gy + 112, DOTTED, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 116, tr("mpTotal") .. tostring(PRO.MAP.totalCount), cPx + GFX.fTinyB + A_CENTER)
    return
  end

  local liveStr, livePct = PRO.mapLiveState(selIt)
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + 6, gy + 3, selIt.name, cBg + GFX.fTinyB)
  lcd.drawText(gx + gw - 6, gy + 3, "[" .. liveStr .. "]", cBg + GFX.fTinyB + A_RIGHT)

  local listY = gy + 22
  local maxShow = 6
  if livePct ~= nil then
    local bx, bw, bh = gx + 8, gw - 16, 10
    local mid = bx + math.floor(bw / 2)
    lcd.drawRectangle(bx, gy + 22, bw, bh, cPx)
    lcd.drawLine(mid, gy + 21, mid, gy + 32, SOLID, cPx)
    local fw = math.floor((math.abs(livePct) / 100.0) * (bw / 2 - 2))
    if livePct >= 0 then
      if fw > 0 then lcd.drawFilledRectangle(mid, gy + 24, fw, bh - 4, cPx) end
    else
      if fw > 0 then lcd.drawFilledRectangle(mid - fw, gy + 24, fw, bh - 4, cPx) end
    end
    listY = gy + 37
    maxShow = 5
  end

  local shown = math.min(maxShow, #selIt.binds)
  for i = 1, shown do
    lcd.drawText(gx + 6, listY + (i - 1) * 14, string.sub(selIt.binds[i], 1, 22), cPx + F_TINY)
  end
  if #selIt.binds > maxShow then
    lcd.drawText(gx + gw - 6, gy + 114, "+" .. tostring(#selIt.binds - maxShow) .. "...", cPx + GFX.fTinyB + A_RIGHT)
  else
    lcd.drawLine(gx + 6, gy + 111, gx + gw - 6, gy + 111, DOTTED, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 115, tr("mpTotal") .. tostring(#selIt.binds), cPx + F_TINY + A_CENTER)
  end
end

-- (PRO.LOG + PRO.GRP ladowane z PTX16_MODS/log_grp.lua)

-- ============================================================================
-- MODULY PROFI TX v28.7: MULTI-LINIA D/R & EXPO (PRO.INP) + MULTISWITCH 16 (PRO.MSW)
-- ============================================================================
function PRO.inpGetCount(inpIdx)
  if not (inpIdx and model and model.getInputsCount) then return 0 end
  local ok, cnt = pcall(model.getInputsCount, inpIdx)
  return (ok and type(cnt) == "number" and cnt > 0) and cnt or 0
end

function PRO.inpGetLine(inpIdx, lineIdx)
  local cnt = PRO.inpGetCount(inpIdx)
  if cnt <= 0 or not (model and model.getInput) then return 0, nil end
  local ln = math.max(0, math.min(cnt - 1, math.floor(lineIdx or 0)))
  local ok, inp = pcall(model.getInput, inpIdx, ln)
  if ok and type(inp) == "table" then return ln, inp end
  return 0, nil
end

function PRO.inpIsLineActive(inp)
  if not inp then return false end
  local swOk = (not inp.switch or inp.switch == 0 or etxIsSwitchActive(inp.switch))
  local fmOk = etxFmMaskIsActive(inp.flightModes or 0, tx.etxFmIdx or 0)
  return swOk and fmOk
end

function PRO.inpGetActiveLine(inpIdx)
  local cnt = PRO.inpGetCount(inpIdx)
  for ln = 0, cnt - 1 do
    local _, inp = PRO.inpGetLine(inpIdx, ln)
    if inp and PRO.inpIsLineActive(inp) then
      return ln, inp
    end
  end
  return PRO.inpGetLine(inpIdx, 0)
end

function PRO.inpAddLine(inpIdx, baseLineIdx)
  if not (inpIdx and model and model.insertInput) then return false, 0 end
  local cnt = PRO.inpGetCount(inpIdx)
  if cnt >= 6 then return false, baseLineIdx or 0 end
  local _, baseInp = PRO.inpGetLine(inpIdx, baseLineIdx or 0)
  if not baseInp then return false, 0 end
  local clone = MIXOP.clone(baseInp)
  clone.weight      = 70
  clone.curveType   = 1
  clone.curveValue  = 25
  clone.offset      = 0
  clone.switch      = 0
  clone.flightModes = etxFmMaskOnly(tx.etxFmIdx or 0)
  -- W EdgeTX linie warunkowe (SW/FM) musza stac NAD domyslna linia na dole -> wstawiamy na pozycje 0
  local ok = pcall(model.insertInput, inpIdx, 0, clone)
  if ok then
    tx.etxSyncTick = getTime()
    return true, 0
  end
  return false, baseLineIdx or 0
end

function PRO.inpDeleteLine(inpIdx, lineIdx)
  if not (inpIdx and model and model.deleteInput) then return false, 0 end
  local cnt = PRO.inpGetCount(inpIdx)
  if cnt <= 1 then return false, 0 end
  local ln = math.max(0, math.min(cnt - 1, math.floor(lineIdx or 0)))
  local ok = pcall(model.deleteInput, inpIdx, ln)
  if ok then
    tx.etxSyncTick = getTime()
    return true, math.max(0, ln - 1)
  end
  return false, ln
end

function PRO.inpMoveLineUp(inpIdx, lineIdx)
  if not (inpIdx and model and model.insertInput and model.deleteInput) then return false, lineIdx end
  local cnt = PRO.inpGetCount(inpIdx)
  local ln = math.max(0, math.min(cnt - 1, math.floor(lineIdx or 0)))
  if ln <= 0 then return false, 0 end
  local _, inp = PRO.inpGetLine(inpIdx, ln)
  if not inp then return false, ln end
  local clone = MIXOP.clone(inp)
  local ok = pcall(model.insertInput, inpIdx, ln - 1, clone)
  if ok then
    pcall(model.deleteInput, inpIdx, ln + 1)
    tx.etxSyncTick = getTime()
    return true, ln - 1
  end
  return false, ln
end

-- ============================================================================
-- LADOWANIE 4 MODULOW FUNKCJONALNYCH (mxa, msw, log_grp, pro_ext) -> PTX16_MODS
-- ============================================================================
local PTX_ENV = {
  PRO = PRO, tx = tx, GFX = GFX, lcd = lcd, L10N = L10N, tr = tr, onOff = onOff,
  F_TINY = F_TINY, A_CENTER = A_CENTER, A_RIGHT = A_RIGHT,
  LCD_X = LCD_X, LCD_Y = LCD_Y, LCD_W = LCD_W, LCD_CX = LCD_CX,
  GV = GV, MIXOP = MIXOP, SRVOPS = SRVOPS, SEQ = SEQ, MPOS = MPOS,
  FS = FS, DIGI = DIGI, GAS = GAS, SF = SF, HW = HW,
  readSdFile = readSdFile, writeSdFile = writeSdFile, sanitizeModelKey = sanitizeModelKey,
  etxGetOutput = etxGetOutput, etxSetOutput = etxSetOutput,
  etxInsertCustomMix = etxInsertCustomMix, etxSaveMix = etxSaveMix,
  etxGetSwitchLabel = etxGetSwitchLabel, etxIsSwitchActive = etxIsSwitchActive,
  etxFormatFmMask = etxFormatFmMask, etxFormatFmRootTag = etxFormatFmRootTag,
  etxGetLogicalSwitch = etxGetLogicalSwitch, etxSetLogicalSwitch = etxSetLogicalSwitch,
  etxReadCurveData = etxReadCurveData, etxSaveFullCurve = etxSaveFullCurve,
  etxGetFlightModeName = etxGetFlightModeName,
  getMixSources = function() return MIX_SOURCES end,
  getMixSwitches = function() return MIX_SWITCHES end
}

local function initPtxMod(fname)
  local reg = loadPtxMod(fname)
  if type(reg) == "function" then pcall(reg, PTX_ENV) end
end
initPtxMod("mxa.lua")
initPtxMod("msw.lua")
initPtxMod("log_grp.lua")
initPtxMod("pro_ext.lua")
initPtxMod("drive_pro.lua")
initPtxMod("scale_ops.lua")
PRO.modsLoaded = MODS_LOADED

-- ============================================================================
-- POMOCNIKI NAZW, DZWIEKOW I EDYTORA NAZWY EDGETX
-- ============================================================================
local CHARSET = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-+_."

local function axisName(a)
  if tx.langIdx == 2 then return a.nEN end
  if tx.langIdx == 3 then return a.nPL end
  return a.nDE
end

local function sensName(s)
  if tx.langIdx == 2 then return s.nEN end
  if tx.langIdx == 3 then return s.nPL end
  return s.nDE
end

local function beepKey()  if tx.sounds.tastatur then playTone(1650, 22, 0) end end
local function beepDial() if tx.sounds.drehscheibe then playTone(1350, 14, 0) end end
local function beepSave() playTone(1400, 45, 0); playTone(2100, 65, 0) end

local function openRenameEditor(mode, target, retMenu, retSub)
  tx.renameMode    = mode or "MODEL"
  tx.renameTarget  = target or 1
  tx.renameRetMenu = retMenu or tx.menu
  tx.renameRetSub  = retSub or tx.sub

  local curName = ""
  if tx.renameMode == "MODEL" then
    tx.renameMaxLen = 15
    curName = etxGetModelName()
  elseif tx.renameMode == "SERVO" then
    tx.renameMaxLen = 6
    local o = etxGetOutput(tx.renameTarget)
    curName = (o and o.name) or ""
  elseif tx.renameMode == "MIX" then
    tx.renameMaxLen = 6
    local e = tx.selMixEntry
    if e then
      local okm, mx = pcall(model.getMix, e.chIdx, e.line)
      if okm and mx and mx.name then curName = mx.name end
    end
  elseif tx.renameMode == "MIX_ADD" then
    tx.renameMaxLen = 6
    curName = tx.addMix.name or ""
  elseif tx.renameMode == "CURVE" then
    tx.renameMaxLen = 3
    local _, cvNm = etxReadCurveData(tx.renameTarget)
    curName = cvNm or ""
  elseif tx.renameMode == "FM" then
    tx.renameMaxLen = 10
    local fm = etxGetFlightMode(tx.renameTarget)
    curName = (fm and fm.name) or ""
  elseif tx.renameMode == "SF_TRACK" then
    tx.renameMaxLen = 8
    local cf = SF.get(tx.renameTarget)
    curName = (cf and cf.name) or ""
  elseif tx.renameMode == "FM_VOICE" then
    tx.renameMaxLen = 8
    local it = PRO.fmvGet(tx.renameTarget)
    curName = (it and it.track) or ""
  elseif tx.renameMode == "MSW" then
    tx.renameMaxLen = 7
    local it = PRO.MSW.items[tx.renameTarget]
    curName = (it and it.name) or ""
  elseif tx.renameMode == "MSW_SC" then
    tx.renameMaxLen = 6
    local sc = PRO.MSW.scenes[tx.renameTarget]
    curName = (sc and sc.name) or ""
  elseif tx.renameMode == "OPS_PACK" then
    tx.renameMaxLen = 15
    curName = (PRO.OPS and PRO.OPS.meta.pack) or ""
  elseif tx.renameMode == "OPS_BAL" then
    tx.renameMaxLen = 15
    curName = (PRO.OPS and PRO.OPS.meta.ballast) or ""
  elseif tx.renameMode == "OPS_PROP" then
    tx.renameMaxLen = 15
    curName = (PRO.OPS and PRO.OPS.meta.prop) or ""
  elseif tx.renameMode == "OPS_CHK" then
    tx.renameMaxLen = 18
    curName = (PRO.OPS and PRO.OPS.chk.items[tx.renameTarget]) or ""
  end

  tx.renameChars = {}
  for i = 1, tx.renameMaxLen do
    local ch = string.upper(string.sub(curName, i, i))
    if #ch == 0 or not string.find(CHARSET, ch, 1, true) then ch = " " end
    tx.renameChars[i] = ch
  end
  tx.renamePos = 1
  tx.editing = false
  tx.screen = "RENAME"
end

local function commitRename()
  local s = table.concat(tx.renameChars)
  s = string.match(s, "^%s*(.-)%s*$") or ""
  if tx.renameMode == "MODEL" then
    if #s == 0 then s = "MODEL" end
    etxSetModelName(s)
  elseif tx.renameMode == "SERVO" then
    local o = etxGetOutput(tx.renameTarget)
    o.name = string.sub(s, 1, 6)
    etxSetOutput(tx.renameTarget, o)
  elseif tx.renameMode == "MIX" then
    local e = tx.selMixEntry
    if e then
      local okm, mx = pcall(model.getMix, e.chIdx, e.line)
      if okm and mx then
        mx.name = string.sub(s, 1, 6)
        etxSaveMix(e.chIdx, e.line, mx)
      end
    end
  elseif tx.renameMode == "MIX_ADD" then
    tx.addMix.name = string.sub(s, 1, 6)
    tx.addMix.customName = (#tx.addMix.name > 0)
  elseif tx.renameMode == "CURVE" then
    local yArr, _, sm = etxReadCurveData(tx.renameTarget)
    etxSaveFullCurve(tx.renameTarget, yArr, string.sub(s, 1, 3), sm)
  elseif tx.renameMode == "FM" then
    local fm = etxGetFlightMode(tx.renameTarget)
    fm.name = string.sub(s, 1, 10)
    etxSetFlightMode(tx.renameTarget, fm)
  elseif tx.renameMode == "SF_TRACK" then
    local cf = SF.get(tx.renameTarget)
    cf.name = string.lower(string.sub(s, 1, 8))
    SF.set(tx.renameTarget, cf)
  elseif tx.renameMode == "FM_VOICE" then
    local it = PRO.fmvGet(tx.renameTarget)
    local clean = string.lower(string.gsub(s, "[^%w_%-]", ""))
    it.track = (#clean > 0) and string.sub(clean, 1, 8) or ("fm" .. tostring(tx.renameTarget))
    PRO.fmvMarkDirty()
  elseif tx.renameMode == "MSW" then
    local it = PRO.MSW.items[tx.renameTarget]
    if it then
      local clean = string.gsub(s, "[,;|\r\n]", "")
      it.name = (#clean > 0) and string.sub(clean, 1, 7) or PRO.mswDefaultName(tx.renameTarget)
      PRO.mswMarkDirty()
    end
  elseif tx.renameMode == "MSW_SC" then
    local sc = PRO.MSW.scenes[tx.renameTarget]
    if sc then
      local clean = string.gsub(s, "[,;|\r\n]", "")
      sc.name = (#clean > 0) and string.sub(clean, 1, 6) or ("S" .. tostring(tx.renameTarget))
      PRO.mswMarkDirty()
    end
  elseif tx.renameMode == "OPS_PACK" and PRO.OPS then
    PRO.OPS.meta.pack = string.sub(s, 1, 15); PRO.opsMarkDirty()
  elseif tx.renameMode == "OPS_BAL" and PRO.OPS then
    PRO.OPS.meta.ballast = string.sub(s, 1, 15); PRO.opsMarkDirty()
  elseif tx.renameMode == "OPS_PROP" and PRO.OPS then
    PRO.OPS.meta.prop = string.sub(s, 1, 15); PRO.opsMarkDirty()
  elseif tx.renameMode == "OPS_CHK" and PRO.OPS then
    PRO.OPS.chk.items[tx.renameTarget] = (#s > 0) and string.sub(s, 1, 18) or ("Pkt " .. tostring(tx.renameTarget))
    PRO.opsMarkDirty()
  end
  beepSave()
  tx.screen = "MENU"
  tx.menu = tx.renameRetMenu
  tx.sub = tx.renameRetSub
end

local function stepRenameChar(dir)
  local cur = tx.renameChars[tx.renamePos] or " "
  local pos = string.find(CHARSET, cur, 1, true) or 1
  local n = #CHARSET
  local nxt = ((pos - 1 + dir) % n) + 1
  tx.renameChars[tx.renamePos] = string.sub(CHARSET, nxt, nxt)
end

-- ============================================================================
-- ZYWE DANE EDGETX + KONTROLKI ALARMOW
-- ============================================================================
local function hasAnyLamp()
  for i = 1, 5 do if tx.lampActive[i] or tx.lampLatched[i] then return true end end
  return false
end

local function clearAlarmLamps()
  for i = 1, 5 do tx.lampLatched[i] = false; tx.lampActive[i] = false end
  tx.alarmTestEnd = 0
  playTone(1200, 60, 0)
end

local function updateLiveEdgeTxData()
  local now = getTime()

  -- Live synchronizacja nazwy modelu EdgeTX (wykrywa przelaczenie modelu w EdgeTX!)
  local liveName = etxGetModelName()
  if liveName ~= tx.etxModelName then
    if tx.etxModelName and #tx.etxModelName > 0 and PRO.LOG.cur.active and PRO.LOG.cur.dur >= 15 and PRO.LOG.autoSave then
      PRO.logCommitCurrent("A", tx.etxModelName)
    end
    tx.etxModelName = liveName
    tx.fmCache = {}
    tx.sfCache = {}
    tx.gvCache = {}
    SRVOPS.cleanupAllTags()
    tx.fsModIdx = FS.detectActiveModule()
    loadFailsafeConfig(liveName)
    loadDigiConfig(liveName)
    DIGI.syncLastRaw()
    probeTelemetrySensors()
    probeMixSourcesAndSwitches()
    GAS.init()
    SEQ.loadAdvConfig(liveName)
    SEQ.ensureDefaults()
    PRO.loadVarioConfig(liveName)
    PRO.loadTrnConfig(liveName)
    PRO.trnProbe()
    PRO.mxaLoadConfig(liveName)
    PRO.fmvLoadConfig(liveName)
    PRO.chkLoadConfig(liveName)
    PRO.logLoadConfig(liveName)
    if PRO.mswLoadConfig then PRO.mswLoadConfig(liveName) end
    if PRO.extLoadConfig then PRO.extLoadConfig(liveName) end
    if PRO.drvLoadConfig then PRO.drvLoadConfig(liveName) end
    if PRO.opsLoadConfig then PRO.opsLoadConfig(liveName) end
    if PRO.AUD then PRO.AUD.items = {} end
    if PRO.grpResetAll then PRO.grpResetAll() end
    PRO.MAP.dirty = true
    PRO.loadStats(liveName)
  end

  -- Aktywna faza lotu z EdgeTX (getFlightMode)
  if getFlightMode then
    local ok, fmIdx, fmNm = pcall(getFlightMode)
    if ok and fmIdx ~= nil then
      tx.etxFmIdx = fmIdx
      tx.etxFmName = (fmNm and #fmNm > 0) and fmNm or ("FM" .. tostring(fmIdx))
    end
  end

  -- Prawdziwe trymery EdgeTX
  tx.trims[1] = math.max(-20, math.min(20, math.floor(((getValue("trim-ail") or 0) / 512.0) * 20)))
  tx.trims[2] = math.max(-20, math.min(20, math.floor(((getValue("trim-ele") or 0) / 512.0) * 20)))
  tx.trims[3] = math.max(-20, math.min(20, math.floor(((getValue("trim-rud") or 0) / 512.0) * 20)))
  tx.trims[4] = math.max(-20, math.min(20, math.floor(((getValue("trim-thr") or 0) / 512.0) * 20)))

  -- Prawdziwe wyjscia CH1..CH16 z EdgeTX
  local out = {}
  for i = 1, 16 do
    local v = getValue("ch" .. i) or 0
    out[i] = math.max(-110, math.min(110, math.floor((v / 1024.0) * 100 + 0.5)))
  end

  -- Prawdziwe timery EdgeTX T1..T3
  if model and model.getTimer then
    for i = 1, 3 do
      local ok, mt = pcall(model.getTimer, i - 1)
      if ok and mt then
        tx.timers[i].val   = mt.value or 0
        tx.timers[i].start = mt.start or 0
        tx.timers[i].mode  = mt.mode or 0
        tx.timers[i].beep  = mt.countdownBeep or 0
        tx.timers[i].pers  = mt.persistent or 0
        tx.timers[i].name  = (mt.name and #mt.name > 0) and mt.name or ("Timer" .. i)
      end
    end
  end

  -- Bateria TX & Link
  tx.txBatV = getValue("tx-voltage") or 0
  local rssiVal = (getRSSI and (getRSSI() or 0)) or 0
  tx.telemLinkAlive = (rssiVal > 0)

  -- Ewaluacja 5 kontrolek alarmow (AKKU, TEMP, TANK, ECU, WARN)
  for k = 1, 5 do tx.lampActive[k] = false end
  if tx.txBatV > 1.0 and tx.txBatV < tx.txBatWarn then
    tx.lampActive[1] = true; tx.lampLatched[1] = true
  end

  for _, s in ipairs(tx.sensors) do
    s.alarm = false
    local v = nil
    if s.foundSrc then v = getValue(s.foundSrc)
    elseif s.addr == 1 and rssiVal > 0 then v = rssiVal end

    if v ~= nil and (tx.telemLinkAlive or v ~= 0) then
      s.present = true; s.val = v
      if s.minV == nil or v < s.minV then s.minV = v end
      if s.maxV == nil or v > s.maxV then s.maxV = v end

      if s.addr == 0 and tx.alarmCfg.akkuMinV > 0 and v > 0.1 and v < tx.alarmCfg.akkuMinV then
        s.alarm = true; tx.lampActive[1] = true; tx.lampLatched[1] = true
      elseif (s.addr == 6 or s.addr == 7) and tx.alarmCfg.tempMaxC > 0 and v >= tx.alarmCfg.tempMaxC then
        s.alarm = true; tx.lampActive[2] = true; tx.lampLatched[2] = true
      elseif s.addr == 4 and tx.alarmCfg.tankMinP > 0 and v <= tx.alarmCfg.tankMinP then
        s.alarm = true; tx.lampActive[3] = true; tx.lampLatched[3] = true
      elseif s.addr == 1 and tx.alarmCfg.ecuMinLqi > 0 and v > 0 and v < tx.alarmCfg.ecuMinLqi then
        s.alarm = true; tx.lampActive[4] = true; tx.lampLatched[4] = true
      elseif s.addr == 3 and tx.alarmCfg.warnMaxA > 0 and v >= tx.alarmCfg.warnMaxA then
        s.alarm = true; tx.lampActive[5] = true; tx.lampLatched[5] = true
      end
    else
      s.present = false
    end
  end

  if tx.alarmTestEnd > now then
    local step = 5 - math.floor((tx.alarmTestEnd - now) / 60)
    if step < 1 then step = 1 elseif step > 5 then step = 5 end
    for k = 1, step do tx.lampActive[k] = true; tx.lampLatched[k] = true end
  end

  local anyAct = tx.lampActive[1] or tx.lampActive[2] or tx.lampActive[3] or tx.lampActive[4] or tx.lampActive[5]
  if anyAct and (now - tx.lastAlarmBeep >= 250) then
    tx.lastAlarmBeep = now
    if tx.sounds.alarmBeep then playTone(2200, 90, 0) end
    if tx.sounds.vibAlarm and playHaptic then playHaptic(25, 0) end
  end

  DIGI.tick()
  SRVOPS.tick()
  PRO.tick()
  flushPendingSaves(false)
  return out
end

-- ============================================================================
-- RYSOWANIE OBUDOWY PROFI TX 16 + 5 AKTYWNYCH KONTROLEK LED
-- ============================================================================
-- (LCD_X..LCD_CX zdefiniowane w naglowku)

local function drawHardwareFrame()
  local cBg, cPx, cDim = getLcdColors(tx.contrast)
  lcd.clear(C_CHASSIS)

  lcd.drawFilledRectangle(0, 0, 480, 17, C_GLOSS)
  lcd.drawText(12, 1, "MULTIPLEX", C_ALU + GFX.fTinyB)
  local langBadge = (tx.screen == "LANG_SELECT") and "--" or LANG_CODES[tx.langIdx]
  lcd.drawText(LCD_CX, 1, "PROFI TX 16  MASTER EDITION [" .. langBadge .. "]", C_LED_YEL + GFX.fTinyB + A_CENTER)

  -- Zielony znacznik [ETX] (zapis do EdgeTX) lub [SD] (zapis na karte SD)
  local now = getTime()
  if tx.etxSyncTick > 0 and (now - tx.etxSyncTick < 140) then
    lcd.drawText(452, 1, "ETX", C_LED_GRN + GFX.fTinyB + A_RIGHT)
  elseif tx.sdBadgeTick > 0 and (now - tx.sdBadgeTick < 140) then
    lcd.drawText(452, 1, "SD", C_LED_GRN + GFX.fTinyB + A_RIGHT)
  end

  local ledCol = C_LED_YEL
  if tx.rangeTest or tx.screen == "SAFETY" or hasAnyLamp() then ledCol = C_LED_RED end
  lcd.drawFilledCircle(465, 8, 5, ledCol)
  lcd.drawCircle(465, 8, 6, C_ALU)

  lcd.drawFilledRectangle(LCD_X - 3, LCD_Y - 3, LCD_W + 6, LCD_H + 6, C_BEZEL)
  lcd.drawFilledRectangle(LCD_X, LCD_Y, LCD_W, LCD_H, cBg)
  lcd.drawFilledTriangle(LCD_CX - 7, LCD_Y, LCD_CX + 7, LCD_Y, LCD_CX, LCD_Y + 5, C_BEZEL)

  local wy = LCD_Y + LCD_H + 4
  local wLabels = { tr("w1"), tr("w2"), tr("w3"), tr("w4"), tr("w5") }
  local blinkOn = (now % 60 < 35)
  for i = 1, 5 do
    local wx = 114 + (i - 1) * 51
    if tx.lampActive[i] then
      lcd.drawFilledRectangle(wx, wy, 44, 15, blinkOn and C_LED_RED or C_LED_DARKR)
      lcd.drawRectangle(wx, wy, 44, 15, C_WHITE)
      lcd.drawText(wx + 22, wy + 1, wLabels[i], GFX.fTinyB + A_CENTER + C_WHITE)
    elseif tx.lampLatched[i] then
      lcd.drawFilledRectangle(wx, wy, 44, 15, C_LED_DARKR)
      lcd.drawRectangle(wx, wy, 44, 15, C_LED_RED)
      lcd.drawText(wx + 22, wy + 1, wLabels[i], GFX.fTinyB + A_CENTER + C_WHITE)
    else
      lcd.drawRectangle(wx, wy, 44, 15, C_BEZEL)
      lcd.drawText(wx + 22, wy + 1, wLabels[i], F_TINY + A_CENTER + lcd.RGB(100, 108, 116))
    end
  end

  return cBg, cPx, cDim
end

local function drawSingleTrim(x, y, len, horiz, stepVal, style, cPx)
  local half = math.floor(len / 2)
  local offset = math.floor((stepVal / 20.0) * (half - 4))
  if style == 3 or style == 5 then
    if horiz then
      lcd.drawLine(x, y + 4, x + len, y + 4, SOLID, cPx)
      lcd.drawLine(x, y + 1, x, y + 4, SOLID, cPx)
      lcd.drawLine(x + len, y + 1, x + len, y + 4, SOLID, cPx)
      lcd.drawLine(x + half, y, x + half, y + 7, SOLID, cPx)
      local mx = x + half + offset
      if style == 3 then lcd.drawFilledTriangle(mx - 4, y, mx + 4, y, mx, y + 4, cPx)
      else lcd.drawFilledRectangle(mx - 2, y, 5, 4, cPx) end
    else
      lcd.drawLine(x + 4, y, x + 4, y + len, SOLID, cPx)
      lcd.drawLine(x + 1, y, x + 4, y, SOLID, cPx)
      lcd.drawLine(x + 1, y + len, x + 4, y + len, SOLID, cPx)
      lcd.drawLine(x, y + half, x + 7, y + half, SOLID, cPx)
      local my = y + half - offset
      lcd.drawFilledRectangle(x, my - 2, 4, 5, cPx)
    end
  else
    if horiz then
      lcd.drawRectangle(x, y, len, 7, cPx)
      lcd.drawLine(x + half, y - 2, x + half, y + 8, SOLID, cPx)
      local mx = x + half + offset
      if style == 2 then lcd.drawRectangle(mx - 3, y - 1, 7, 9, cPx)
      else lcd.drawFilledRectangle(mx - 2, y + 1, 5, 5, cPx) end
    else
      lcd.drawRectangle(x, y, 7, len, cPx)
      lcd.drawLine(x - 2, y + half, x + 8, y + half, SOLID, cPx)
      local my = y + half - offset
      if style == 2 then lcd.drawRectangle(x - 1, my - 3, 9, 7, cPx)
      else lcd.drawFilledRectangle(x + 1, my - 2, 5, 5, cPx) end
    end
  end
end

local function drawAllTrims(cPx)
  drawSingleTrim(LCD_X + 6,  LCD_Y + 24, 118, false, tx.trims[2], tx.trimGrafik, cPx)
  drawSingleTrim(LCD_X + LCD_W - 13, LCD_Y + 24, 118, false, tx.trims[4], tx.trimGrafik, cPx)
  drawSingleTrim(LCD_X + 28, LCD_Y + LCD_H - 12, 132, true, tx.trims[3], tx.trimGrafik, cPx)
  drawSingleTrim(LCD_X + LCD_W - 28 - 132, LCD_Y + LCD_H - 12, 132, true, tx.trims[1], tx.trimGrafik, cPx)
end

-- ============================================================================
-- 8 EKRANOW INFORMACYJNYCH PROFI TX (100% LIVE EDGETX)
-- ============================================================================
local function fmtTime(sec)
  local neg = sec < 0
  sec = math.abs(math.floor(sec))
  return string.format("%s%d:%02d:%02d", neg and "-" or "", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

local function getBatPct()
  if tx.txBatV <= 0.1 then return 0 end
  return math.max(0, math.min(100, math.floor(((tx.txBatV - tx.txBatMin) / (tx.txBatMax - tx.txBatMin)) * 100 + 0.5)))
end

local function getSessionStr()
  local s = math.max(0, math.floor((getTime() - tx.sessionStartTick) / 100))
  return string.format("%dh%02d", math.floor(s / 3600), math.floor((s % 3600) / 60))
end

local function drawInfoSystem(cBg, cPx)
  local dt = getDateTime() or { hour = 0, min = 0, sec = 0 }

  lcd.drawText(LCD_X + 7, LCD_Y + 4, "<", cPx + GFX.fTinyB)
  lcd.drawText(LCD_X + LCD_W - 7, LCD_Y + 4, ">", cPx + GFX.fTinyB + A_RIGHT)

  local lx, ly = LCD_CX - 5, LCD_Y + 6
  lcd.drawRectangle(lx, ly + 5, 10, 6, cPx)
  if tx.digiUnlocked then
    lcd.drawLine(lx + 7, ly + 1, lx + 7, ly + 5, SOLID, cPx)
    lcd.drawLine(lx + 7, ly + 1, lx + 12, ly + 1, SOLID, cPx)
    lcd.drawText(LCD_X + 20, LCD_Y + 3, DIGI.formatTopBar(1), cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 3, DIGI.formatTopBar(2), cPx + GFX.fTinyB + A_RIGHT)
  else
    lcd.drawRectangle(lx + 2, ly + 1, 6, 4, cPx)
    if DIGI.slots[1].kind ~= "NONE" then
      lcd.drawText(LCD_X + 20, LCD_Y + 3, "D1:" .. DIGI.getTargetLabel(DIGI.slots[1]), cPx + F_TINY)
    end
    if DIGI.slots[2].kind ~= "NONE" then
      lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 3, "D2:" .. DIGI.getTargetLabel(DIGI.slots[2]), cPx + F_TINY + A_RIGHT)
    end
  end

  local batPct = getBatPct()
  local s0, s1 = tx.sensors[1], tx.sensors[2]

  if GFX.isHD then
    lcd.drawText(LCD_CX, LCD_Y + 16, string.format("%d:%02d:%02d", dt.hour, dt.min, dt.sec), cPx + GFX.fSmlB + A_CENTER)

    local c1x, c1w = LCD_X + 20, 104
    local c2x, c2w = LCD_X + 130, 196
    local c3x, c3w = LCD_X + 332, 104

    -- LEWY PANEL HD: TX-AKKU + BUDZIK / CZAS RADIA
    lcd.drawFilledRectangle(c1x, LCD_Y + 40, c1w, 15, cPx)
    lcd.drawText(c1x + 4, LCD_Y + 40, tr("txAkku"), cBg + GFX.fTinyB)
    if PRO.pinEn then
      lcd.drawText(c1x + c1w - 4, LCD_Y + 40, "PIN", cBg + GFX.fTinyB + A_RIGHT)
    end
    lcd.drawText(c1x + 4, LCD_Y + 58, batPct .. "%", cPx + GFX.fTinyB)
    lcd.drawRectangle(c1x + 46, LCD_Y + 60, 28, 9, cPx)
    lcd.drawFilledRectangle(c1x + 48, LCD_Y + 62, math.floor(24 * batPct / 100), 5, cPx)
    lcd.drawFilledRectangle(c1x + 74, LCD_Y + 62, 2, 5, cPx)
    lcd.drawText(c1x + 4, LCD_Y + 74, (tx.txBatV > 0.1) and string.format("%.1fV", tx.txBatV) or "-.-V", cPx + GFX.fSmlB)
    if PRO.wkEn then
      lcd.drawText(c1x + 4, LCD_Y + 97, string.format("%s %02d:%02d", tr("hdWkShort"), PRO.wkHour, PRO.wkMin), cPx + GFX.fTinyB)
    else
      lcd.drawText(c1x + 4, LCD_Y + 97, tr("hdRadShort") .. " " .. PRO.fmtDurShort(PRO.radioSec), cPx + F_TINY)
    end

    -- SRODKOWY PANEL HD: MODEL + FAZA + NALOT + MODUL RF/FS
    lcd.drawFilledRectangle(c2x, LCD_Y + 36, c2w, 16, cPx)
    lcd.drawText(c2x + 5, LCD_Y + 36, tx.etxModelName, cBg + GFX.fTinyB)
    if PRO.trnCountLines() > 0 then
      local lsTag = PRO.trnIsStudentActive() and "L/S*" or "L/S"
      lcd.drawText(c2x + c2w - 4, LCD_Y + 36, lsTag, cBg + GFX.fTinyB + A_RIGHT)
    end
    lcd.drawText(c2x + 4, LCD_Y + 55, "FM" .. tx.etxFmIdx .. "^" .. tx.activeGroup .. " " .. string.sub(tx.etxFmName, 1, 10), cPx + GFX.fTinyB)
    lcd.drawText(c2x + 4, LCD_Y + 71, tr("hdModShort") .. ": " .. PRO.fmtDurShort(PRO.modelSec) .. " (" .. getSessionStr() .. ")", cPx + F_TINY)
    local modTbl = FS.getModule(tx.fsModIdx or 0)
    local rfStr = FS.getModuleTypeLabel(modTbl) .. " / " .. FS.summaryTag()
    lcd.drawText(c2x + 4, LCD_Y + 87, rfStr, cPx + GFX.fTinyB)
    lcd.drawText(c2x + 4, LCD_Y + 102, tr("liveBarLbl"), cPx + F_TINY)

    local mx, my = c2x + 156, LCD_Y + 78
    lcd.drawLine(mx - 22, my, mx + 24, my - 2, SOLID, cPx)
    lcd.drawLine(mx - 22, my + 1, mx + 24, my - 1, SOLID, cPx)
    lcd.drawLine(mx - 6, my - 1, mx + 10, my - 11, SOLID, cPx)
    lcd.drawLine(mx + 10, my - 11, mx + 16, my - 1, SOLID, cPx)
    lcd.drawLine(mx - 22, my, mx - 26, my - 10, SOLID, cPx)
    lcd.drawLine(mx + 24, my - 4, mx + 24, my + 3, SOLID, cPx)

    -- PRAWY PANEL HD: 4 KLUCZOWE CZUJNIKI TELEMETRII NA PULPICIE
    lcd.drawFilledRectangle(c3x, LCD_Y + 40, c3w, 15, cPx)
    lcd.drawText(c3x + 4, LCD_Y + 40, tr("sensoren"), cBg + GFX.fTinyB)
    local sBat = tx.sensors[3]
    local sAlt = tx.sensors[10]
    local sCur = tx.sensors[4]
    local s3 = (sBat and sBat.present) and sBat or ((sCur and sCur.present) and sCur or sBat)
    local s4 = (sAlt and sAlt.present) and sAlt or tx.sensors[5]

    lcd.drawText(c3x + 4, LCD_Y + 58, "Rx:", cPx + F_TINY)
    lcd.drawText(c3x + c3w - 3, LCD_Y + 57, s0.present and string.format("%.1fV", s0.val) or "-.-V", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(c3x + 4, LCD_Y + 73, "Lnk:", cPx + F_TINY)
    lcd.drawText(c3x + c3w - 3, LCD_Y + 72, s1.present and (math.floor(s1.val) .. "%") or "---", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(c3x + 4, LCD_Y + 88, (s3 == sCur) and "Cur:" or "Bat:", cPx + F_TINY)
    lcd.drawText(c3x + c3w - 3, LCD_Y + 87, (s3 and s3.present) and string.format("%.1f%s", s3.val, s3.unit) or "-.-", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(c3x + 4, LCD_Y + 103, (s4 == sAlt) and "Alt:" or "Fl:", cPx + F_TINY)
    lcd.drawText(c3x + c3w - 3, LCD_Y + 102, (s4 and s4.present) and string.format("%.0f%s", s4.val, s4.unit) or "---", cPx + GFX.fTinyB + A_RIGHT)

    -- DOLNY PASEK STATUSU HD (LUB PRIORYTETOWY BANER ALARMU)
    if PRO.wkRinging then
      local bl = (getTime() % 60 < 35)
      if bl then lcd.drawFilledRectangle(LCD_CX - 110, LCD_Y + 126, 220, 18, cPx) end
      lcd.drawText(LCD_CX, LCD_Y + 128, tr("wkRingBan"), (bl and cBg or cPx) + GFX.fTinyB + A_CENTER)
    elseif tx.rangeTest and (getTime() % 100 < 50) then
      lcd.drawFilledRectangle(LCD_CX - 84, LCD_Y + 126, 168, 18, cPx)
      lcd.drawText(LCD_CX, LCD_Y + 128, tr("rangeWarn"), cBg + GFX.fTinyB + A_CENTER)
    elseif hasAnyLamp() then
      lcd.drawFilledRectangle(LCD_CX - 96, LCD_Y + 126, 192, 18, cPx)
      lcd.drawText(LCD_CX, LCD_Y + 128, tr("alarmClear"), cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawLine(LCD_X + 20, LCD_Y + 120, LCD_X + LCD_W - 20, LCD_Y + 120, DOTTED, cPx)
      local swGas, isGasCut = GAS.getNotAusInfo()
      local gasTxt = (swGas == 0) and (tr("hdGasLbl") .. ":" .. tr("off")) or (isGasCut and (tr("hdGasLbl") .. ":" .. tr("hdGasCut")) or (tr("hdGasLbl") .. ":" .. tr("btnOk")))
      local vrTxt = "VR:" .. PRO.varioSummary()
      local p2Txt = "T2 " .. fmtTime(tx.timers[2].val)
      local p2Inv = false
      if PRO.RACE and (PRO.RACE.state == 1 or PRO.RACE.state == 2) then
        p2Txt = (PRO.RACE.state == 1 and "P " or "RC ") .. PRO.raceFmt(PRO.RACE.remSec)
        p2Inv = not PRO.RACE.paused
      elseif PRO.BAT and PRO.BAT.en then
        p2Txt = string.format("mAh %d%%", PRO.batRemPct())
        p2Inv = (PRO.batUsedPct() >= PRO.BAT.warnPct)
      end
      local pills = {
        { txt = "T1 " .. fmtTime(tx.timers[1].val), inv = false },
        { txt = p2Txt, inv = p2Inv },
        { txt = gasTxt, inv = isGasCut },
        { txt = vrTxt, inv = PRO.isVarioActive() }
      }
      local pw, ph, py = 101, 20, LCD_Y + 125
      for i = 1, 4 do
        local px = LCD_X + 20 + (i - 1) * (pw + 4)
        if pills[i].inv then
          lcd.drawFilledRectangle(px, py, pw, ph, cPx)
          lcd.drawText(px + math.floor(pw / 2), py + 3, pills[i].txt, cBg + GFX.fTinyB + A_CENTER)
        else
          lcd.drawRectangle(px, py, pw, ph, cPx)
          lcd.drawText(px + math.floor(pw / 2), py + 3, pills[i].txt, cPx + GFX.fTinyB + A_CENTER)
        end
      end
    end
  else
    lcd.drawText(LCD_CX, LCD_Y + 18, string.format("%d:%02d:%02d", dt.hour, dt.min, dt.sec), cPx + GFX.fSmlB + A_CENTER)

    local c1x, c1w = LCD_X + 20, 100
    local c2x, c2w = LCD_X + 126, 204
    local c3x, c3w = LCD_X + 336, 100

    -- TX-AKKU
    lcd.drawFilledRectangle(c1x, LCD_Y + 62, c1w, 16, cPx)
    lcd.drawText(c1x + 4, LCD_Y + 63, tr("txAkku"), cBg + GFX.fTinyB)
    lcd.drawText(c1x + 4, LCD_Y + 81, batPct .. "%", cPx + GFX.fTinyB)
    lcd.drawRectangle(c1x + 44, LCD_Y + 83, 26, 9, cPx)
    lcd.drawFilledRectangle(c1x + 46, LCD_Y + 85, math.floor(22 * batPct / 100), 5, cPx)
    lcd.drawFilledRectangle(c1x + 70, LCD_Y + 85, 2, 5, cPx)
    lcd.drawText(c1x + 4, LCD_Y + 100, (tx.txBatV > 0.1) and string.format("%.1fV", tx.txBatV) or "-.-V", cPx + GFX.fSmlB)

    -- MODEL (100% zsynchronizowany z EdgeTX!)
    lcd.drawFilledRectangle(c2x, LCD_Y + 45, c2w, 16, cPx)
    lcd.drawText(c2x + 5, LCD_Y + 46, tx.etxModelName, cBg + GFX.fTinyB)
    if PRO.trnCountLines() > 0 then
      local lsTag = PRO.trnIsStudentActive() and "L/S*" or "L/S"
      lcd.drawText(c2x + c2w - 4, LCD_Y + 46, lsTag, cBg + GFX.fTinyB + A_RIGHT)
    end
    lcd.drawText(c2x + 4, LCD_Y + 65, tr("liveBarLbl"), cPx + GFX.fTinyB)
    lcd.drawText(c2x + 4, LCD_Y + 82, getSessionStr(), cPx + GFX.fTinyB)
    lcd.drawText(c2x + 4, LCD_Y + 100, "FM" .. tx.etxFmIdx .. "^" .. tx.activeGroup .. " " .. string.sub(tx.etxFmName, 1, 9), cPx + GFX.fTinyB)

    local mx, my = c2x + 158, LCD_Y + 82
    lcd.drawLine(mx - 24, my, mx + 26, my - 2, SOLID, cPx)
    lcd.drawLine(mx - 24, my + 1, mx + 26, my - 1, SOLID, cPx)
    lcd.drawLine(mx - 6, my - 1, mx + 12, my - 11, SOLID, cPx)
    lcd.drawLine(mx + 12, my - 11, mx + 18, my - 1, SOLID, cPx)
    lcd.drawLine(mx - 24, my, mx - 28, my - 10, SOLID, cPx)
    lcd.drawLine(mx + 26, my - 4, mx + 26, my + 3, SOLID, cPx)

    -- SENSOREN
    lcd.drawFilledRectangle(c3x, LCD_Y + 62, c3w, 16, cPx)
    lcd.drawText(c3x + 4, LCD_Y + 63, tr("sensoren"), cBg + GFX.fTinyB)
    lcd.drawText(c3x + 4, LCD_Y + 80, s0.present and string.format("%.1f%s", s0.val, s0.unit) or "-.- V", cPx + GFX.fSmlB)
    lcd.drawText(c3x + 4, LCD_Y + 106, s1.present and string.format("%d%s", math.floor(s1.val), s1.unit) or "---", cPx + GFX.fTinyB)

    if PRO.wkRinging then
      local bl = (getTime() % 60 < 35)
      if bl then lcd.drawFilledRectangle(LCD_CX - 94, LCD_Y + 124, 188, 16, cPx) end
      lcd.drawText(LCD_CX, LCD_Y + 125, tr("wkRingBan"), (bl and cBg or cPx) + GFX.fTinyB + A_CENTER)
    elseif tx.rangeTest and (getTime() % 100 < 50) then
      lcd.drawFilledRectangle(LCD_CX - 66, LCD_Y + 124, 132, 16, cPx)
      lcd.drawText(LCD_CX, LCD_Y + 125, tr("rangeWarn"), cBg + GFX.fTinyB + A_CENTER)
    elseif hasAnyLamp() then
      lcd.drawFilledRectangle(LCD_CX - 82, LCD_Y + 124, 164, 16, cPx)
      lcd.drawText(LCD_CX, LCD_Y + 125, tr("alarmClear"), cBg + GFX.fTinyB + A_CENTER)
    end
  end

  drawAllTrims(cPx)
end

local function drawInfoTimers(cBg, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 5, tx.etxModelName, cPx + GFX.fTinyB + A_CENTER)
  local c1x, c1w, c2x, c3x, c3w = LCD_X + 20, 96, LCD_X + 122, LCD_X + 340, 96

  lcd.drawFilledRectangle(c1x, LCD_Y + 46, c1w, 16, cPx)
  lcd.drawText(c1x + 4, LCD_Y + 47, tr("txAkku"), cBg + GFX.fTinyB)
  lcd.drawText(c1x + 4, LCD_Y + 67, getBatPct() .. "%", cPx + GFX.fTinyB)
  lcd.drawText(c1x + 4, LCD_Y + 86, (tx.txBatV > 0.1) and string.format("%.1fV", tx.txBatV) or "-.-V", cPx + GFX.fSmlB)

  local stepY = GFX.isHD and 31 or 38
  for i = 1, 3 do
    local t = tx.timers[i]
    local ty = LCD_Y + 24 + (i - 1) * stepY
    lcd.drawText(c2x, ty + 4, "T" .. i, cPx + GFX.fTinyB)
    lcd.drawText(c2x + 28, ty, fmtTime(t.val), cPx + GFX.fValBig)
    if GFX.isHD then
      local mStr = L10N.get(L10N.tmModes, t.mode) or ""
      lcd.drawText(c2x + 210, ty + 4, string.sub(t.name, 1, 6) .. " [" .. mStr .. "]", cPx + F_TINY + A_RIGHT)
    else
      lcd.drawText(c2x + 150, ty + 4, string.sub(t.name, 1, 6), cPx + F_TINY)
    end
  end

  lcd.drawFilledRectangle(c3x, LCD_Y + 46, c3w, 16, cPx)
  lcd.drawText(c3x + 4, LCD_Y + 47, tr("sensoren"), cBg + GFX.fTinyB)
  local s0, s1 = tx.sensors[1], tx.sensors[2]
  lcd.drawText(c3x + 4, LCD_Y + 66, s0.present and string.format("%.1fV", s0.val) or "-.-V", cPx + GFX.fSmlB)
  lcd.drawText(c3x + 4, LCD_Y + 92, s1.present and (math.floor(s1.val) .. "%") or "---", cPx + GFX.fTinyB)

  if GFX.isHD then
    lcd.drawLine(LCD_X + 20, LCD_Y + 120, LCD_X + LCD_W - 20, LCD_Y + 120, DOTTED, cPx)
    local wkTxt = PRO.wkEn and string.format("%s %02d:%02d", tr("hdWkShort"), PRO.wkHour, PRO.wkMin) or (tr("hdWkShort") .. ": " .. tr("off"))
    local bars = {
      tr("hdModShort") .. ": " .. PRO.fmtDurFull(PRO.modelSec),
      tr("hdRadShort") .. ": " .. PRO.fmtDurShort(PRO.radioSec),
      wkTxt
    }
    local bw, bh, by = 136, 20, LCD_Y + 125
    for i = 1, 3 do
      local bx = LCD_X + 20 + (i - 1) * (bw + 4)
      lcd.drawRectangle(bx, by, bw, bh, cPx)
      lcd.drawText(bx + math.floor(bw / 2), by + 3, bars[i], cPx + GFX.fTinyB + A_CENTER)
    end
  end

  drawAllTrims(cPx)
end

local function drawInfoSensors(cBg, cPx, pageSlot)
  local function fmtSensNum(s, v)
    local u = s.unit or ""
    if u == "V" or u == "A" or u == "m/s" then
      return string.format("%.1f", v or 0)
    end
    return string.format("%.0f", v or 0)
  end

  local perPage = GFX.isHD and ((tx.hdSensPerPage == 4) and 4 or 6) or 3
  local totalPages = (perPage == 6) and 2 or 3
  local pSlot = math.max(1, math.min(totalPages, pageSlot or 1))
  local startIdx = (pSlot - 1) * perPage + 1
  local endAddr = math.min(#tx.sensors, startIdx + perPage - 1) - 1

  lcd.drawText(LCD_X + 22, LCD_Y + 4, string.format("%d/%d", pSlot, totalPages), cPx + GFX.fTinyB)
  lcd.drawText(LCD_CX, LCD_Y + 4, tx.etxModelName, cPx + GFX.fTinyB + A_CENTER)
  if tx.holdEnter then
    lcd.drawText(LCD_X + LCD_W - 22, LCD_Y + 4, "MIN / MAX", cPx + GFX.fTinyB + A_RIGHT)
  elseif GFX.isHD then
    lcd.drawText(LCD_X + LCD_W - 22, LCD_Y + 4, string.format("#%d-%d", startIdx - 1, endAddr), cPx + GFX.fTinyB + A_RIGHT)
  end

  if perPage == 6 then
    lcd.drawLine(LCD_X + 20, LCD_Y + 19, LCD_X + LCD_W - 20, LCD_Y + 19, SOLID, cPx)
    lcd.drawLine(LCD_CX, LCD_Y + 23, LCD_CX, LCD_Y + 148, DOTTED, cPx)
    local colW = 202
    local colX = { LCD_X + 20, LCD_CX + 6 }
    for i = 0, 5 do
      local s = tx.sensors[startIdx + i]
      if s then
        local col = i % 2
        local row = math.floor(i / 2)
        local cx = colX[col + 1]
        local cy = LCD_Y + 24 + row * 42
        local ch = 37
        if s.alarm then
          lcd.drawFilledRectangle(cx, cy, colW, ch, cPx)
        else
          lcd.drawRectangle(cx, cy, colW, ch, cPx)
        end
        local fg = s.alarm and cBg or cPx
        lcd.drawText(cx + 5, cy + 2, string.format("%d %s", s.addr, sensName(s)), fg + GFX.fTinyB)
        if s.present then
          if tx.holdEnter and s.minV ~= nil then
            lcd.drawText(cx + colW - 5, cy + 18, string.format("%s/%s %s", fmtSensNum(s, s.minV), fmtSensNum(s, s.maxV), s.unit), fg + GFX.fTinyB + A_RIGHT)
          else
            lcd.drawText(cx + colW - 5, cy + 13, string.format("%s %s", fmtSensNum(s, s.val), s.unit), fg + GFX.fValBig + A_RIGHT)
          end
        else
          lcd.drawText(cx + colW - 5, cy + 17, "-.- " .. s.unit, fg + F_TINY + A_RIGHT)
        end
      end
    end
  elseif perPage == 4 then
    lcd.drawLine(LCD_X + 20, LCD_Y + 19, LCD_X + LCD_W - 20, LCD_Y + 19, SOLID, cPx)
    for r = 0, 3 do
      local s = tx.sensors[startIdx + r]
      local sy = LCD_Y + 24 + r * 32
      if s then
        if s.alarm then
          lcd.drawFilledRectangle(LCD_X + 20, sy, LCD_W - 40, 27, cPx)
        elseif r < 3 then
          lcd.drawLine(LCD_X + 22, sy + 29, LCD_X + LCD_W - 22, sy + 29, DOTTED, cPx)
        end
        local fg = s.alarm and cBg or cPx
        lcd.drawText(LCD_X + 26, sy + 6, string.format("%2d  %s", s.addr, sensName(s)), fg + GFX.fTinyB)
        if s.present then
          if tx.holdEnter and s.minV ~= nil then
            lcd.drawText(LCD_X + LCD_W - 24, sy + 6, string.format("%s/%s %s", fmtSensNum(s, s.minV), fmtSensNum(s, s.maxV), s.unit), fg + GFX.fTinyB + A_RIGHT)
          else
            lcd.drawText(LCD_X + LCD_W - 24, sy + 2, string.format("%s %s", fmtSensNum(s, s.val), s.unit), fg + GFX.fValBig + A_RIGHT)
          end
        else
          lcd.drawText(LCD_X + LCD_W - 24, sy + 6, "-.- " .. s.unit, fg + F_TINY + A_RIGHT)
        end
      end
    end
  else
    for r = 0, 2 do
      local s = tx.sensors[startIdx + r]
      local sy = LCD_Y + 28 + r * 38
      if s then
        if s.alarm then lcd.drawFilledRectangle(LCD_X + 20, sy - 2, LCD_W - 40, 28, cPx) end
        local fg = s.alarm and cBg or cPx
        lcd.drawText(LCD_X + 26, sy + 4, string.format("%d  %s", s.addr, sensName(s)), fg + GFX.fTinyB)
        if s.present then
          if tx.holdEnter and s.minV ~= nil then
            lcd.drawText(LCD_X + LCD_W - 24, sy + 4, string.format("%s/%s %s", fmtSensNum(s, s.minV), fmtSensNum(s, s.maxV), s.unit), fg + GFX.fTinyB + A_RIGHT)
          else
            lcd.drawText(LCD_X + LCD_W - 24, sy, string.format("%s %s", fmtSensNum(s, s.val), s.unit), fg + GFX.fSmlB + A_RIGHT)
          end
        else
          lcd.drawText(LCD_X + LCD_W - 24, sy + 2, "-.- " .. s.unit, fg + F_TINY + A_RIGHT)
        end
      end
    end
  end
  drawAllTrims(cPx)
end

local function drawInfoTechnik(cPx)
  lcd.drawText(LCD_X + 12, LCD_Y + 4, tx.etxRadio .. "  /  " .. tr("subSysLbl"), cPx + GFX.fTinyB)
  lcd.drawText(LCD_X + LCD_W - 12, LCD_Y + 4, LANG_CODES[tx.langIdx], cPx + GFX.fTinyB + A_RIGHT)
  lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

  local rowsL = {
    { tr("tVolt"),     (tx.txBatV > 0.1) and string.format("%.2f V (%d%%)", tx.txBatV, getBatPct()) or "-.- V" },
    { tr("tRange"),    string.format("%.1f..%.1f V", tx.txBatMin, tx.txBatMax) },
    { tr("tWarnV"),    string.format("%.1f V", tx.txBatWarn) },
    { tr("tSess"),     PRO.fmtDurShort(PRO.modelSec) },
    { tr("tModelEtx"), string.sub(tx.etxModelName, 1, 11) },
    { tr("tSdFile"),   tx.langSkipped and tr("sdSkip") or (tx.sdLoaded and tr("btnOk") or tr("sdNew")) }
  }
  local rowsR = {
    { tr("tType"),   HW.boardTag .. " " .. tostring(GFX.w) .. "x" .. tostring(GFX.h) },
    { tr("tOsVer"),  string.sub(tx.etxVer, 1, 10) },
    { tr("tEmuVer"), FW_VERSION .. " ME " .. APP_VERSION },
    { tr("tLang"),   LANGS[tx.langIdx] },
    { tr("tLink"),   tx.telemLinkAlive and tr("online") or tr("offline") },
    { tr("tAlarms"), PRO.fmtDurShort(PRO.radioSec) }
  }

  if GFX.isHD then
    local modTbl = FS.getModule(tx.fsModIdx or 0)
    local mTag = ((tx.fsModIdx or 0) == 0 and tr("fsModInt") or tr("fsModExt")) .. " " .. FS.getModuleTypeLabel(modTbl)
    rowsL[7] = { tr("tFmGrp"),   "FM" .. tx.etxFmIdx .. " (" .. tr("grpShort") .. tx.activeGroup .. ")" }
    rowsL[8] = { tr("tMixLsSf"), string.format("%d / %d / %d", MIXOP.countTotal(), etxCountConfiguredLogicalSwitches(), SF.countConfigured()) }
    rowsR[7] = { tr("tRfFs"),    mTag .. " / " .. FS.summaryTag() }
    rowsR[8] = { tr("tModsLbl"), tostring(PRO.modsLoaded or 0) .. "/7  " .. tostring(tx.hdMenuRows) .. "/" .. tostring(tx.hdSensPerPage) }
  end

  local nRows = GFX.isHD and 8 or 6
  local rStep = GFX.isHD and 18 or 23
  local rTop  = GFX.isHD and (LCD_Y + 23) or (LCD_Y + 25)
  for i = 1, nRows do
    local ry = rTop + (i - 1) * rStep
    lcd.drawText(LCD_X + 12, ry, rowsL[i][1], cPx + F_TINY)
    lcd.drawText(LCD_X + 220, ry, rowsL[i][2], cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + 236, ry, rowsR[i][1], cPx + F_TINY)
    lcd.drawText(LCD_X + LCD_W - 12, ry, rowsR[i][2], cPx + GFX.fTinyB + A_RIGHT)
  end
  lcd.drawLine(LCD_CX - 6, LCD_Y + 23, LCD_CX - 6, LCD_Y + 165, DOTTED, cPx)
end

local function drawInfoServoNum(cPx, out)
  local showUs = tx.servoShowUs
  lcd.drawText(LCD_X + 12, LCD_Y + 4, showUs and tr("srvNumUs") or tr("srvNum"), cPx + GFX.fTinyB)
  lcd.drawText(LCD_X + LCD_W - 12, LCD_Y + 4, string.sub(tx.etxModelName, 1, 11) .. (showUs and " [us]" or " [%]"), cPx + GFX.fTinyB + A_RIGHT)
  lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)
  if GFX.isHD then
    lcd.drawLine(LCD_CX, LCD_Y + 23, LCD_CX, LCD_Y + 165, DOTTED, cPx)
    for i = 1, 16 do
      local col = (i <= 8) and 0 or 1
      local row = (i - 1) % 8
      local cx = (col == 0) and (LCD_X + 12) or (LCD_CX + 6)
      local ry = LCD_Y + 24 + row * 18
      local o = etxGetOutput(i)
      local nm = (o and o.name and #o.name > 0) and string.sub(o.name, 1, 6) or ("CH" .. tostring(i))
      local val = out[i] or 0
      lcd.drawText(cx, ry, string.format("%02d %-6s", i, nm), cPx + GFX.fTinyB)
      local bx, bw, bh = cx + 82, 70, 10
      local midX = bx + math.floor(bw / 2)
      lcd.drawRectangle(bx, ry + 2, bw, bh, cPx)
      lcd.drawLine(midX, ry + 1, midX, ry + 12, SOLID, cPx)
      local cl = math.max(-100, math.min(100, val))
      local fw = math.floor((math.abs(cl) / 100.0) * (bw / 2 - 2))
      if cl >= 0 then
        if fw > 0 then lcd.drawFilledRectangle(midX, ry + 4, fw, bh - 4, cPx) end
      else
        if fw > 0 then lcd.drawFilledRectangle(midX - fw, ry + 4, fw, bh - 4, cPx) end
      end
      local vTxt = showUs and string.format("%4dus", PRO.chToUs(i, o)) or string.format("%+4d%%", val)
      lcd.drawText(cx + 210, ry, vTxt, cPx + GFX.fTinyB + A_RIGHT)
    end
  else
    for i = 1, 16 do
      local col = math.floor((i - 1) / 6)
      local row = (i - 1) % 6
      local lineTxt = showUs and string.format("%2d: %4dus", i, PRO.chToUs(i)) or string.format("%2d:  %+4d%%", i, out[i] or 0)
      lcd.drawText(LCD_X + 18 + col * 148, LCD_Y + 26 + row * 23, lineTxt, cPx + GFX.fTinyB)
    end
  end
end

local function drawInfoServoGraf(cPx, out)
  local showUs = tx.servoShowUs
  lcd.drawText(LCD_X + 12, LCD_Y + 4, showUs and tr("srvGrafUs") or tr("srvGraf"), cPx + GFX.fTinyB)
  local rightHdr = showUs and "988..1500..2012us" or (GFX.isHD and (tx.etxModelName .. " [%]") or "REV: %/us")
  lcd.drawText(LCD_X + LCD_W - 12, LCD_Y + 4, rightHdr, cPx + GFX.fTinyB + A_RIGHT)
  if GFX.isHD then
    lcd.drawLine(LCD_X + 14, LCD_Y + 54, LCD_X + LCD_W - 14, LCD_Y + 54, DOTTED, cPx)
    lcd.drawLine(LCD_X + 14, LCD_Y + 116, LCD_X + LCD_W - 14, LCD_Y + 116, DOTTED, cPx)
  end
  for i = 1, 16 do
    local bx, by, bh = LCD_X + 16 + (i - 1) * 27, LCD_Y + 23, 124
    lcd.drawRectangle(bx, by, 19, bh, cPx)
    local midY = by + bh / 2
    lcd.drawLine(bx - 2, midY, bx + 20, midY, SOLID, cPx)
    local val = math.max(-100, math.min(100, out[i] or 0))
    local barH = math.floor((math.abs(val) / 100.0) * (bh / 2 - 2))
    if val >= 0 then lcd.drawFilledRectangle(bx + 2, midY - barH, 15, barH, cPx)
    else lcd.drawFilledRectangle(bx + 2, midY + 1, 15, barH, cPx) end
    lcd.drawText(bx + 10, by + bh + 3, tostring(i), cPx + GFX.fTinyB + A_CENTER)
  end
end

-- ============================================================================
-- KOMPLETNY SYSTEM MENU PROFI TX 16 (BEZPOSREDNI ZAPIS DO EDGETX)
-- ============================================================================
local function drawCurveDiagram(points, stickNorm, cPx, minPct, maxPct, revFlag, subPct, activePtIdx)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  lcd.drawLine(gx, gy + gh / 2, gx + gw, gy + gh / 2, DOTTED, cPx)
  lcd.drawLine(gx + gw / 2, gy, gx + gw / 2, gy + gh, DOTTED, cPx)

  local pts = points
  if not pts then
    -- Wykres liniowy 2P dla limitow min/max/subtrim/rev
    local pL = (minPct or -100)
    local pM = (subPct or 0)
    local pR = (maxPct or 100)
    if revFlag then pL, pR = -pL, -pR; pM = -pM end
    pts = { math.max(-100, math.min(100, pL)), math.max(-100, math.min(100, pM)), math.max(-100, math.min(100, pR)) }
  end

  local n = #pts
  for i = 1, n - 1 do
    local x1 = gx + ((i - 1) / (n - 1)) * (gw - 4) + 2
    local y1 = gy + gh / 2 - (math.max(-100, math.min(100, pts[i])) / 100.0) * (gh / 2 - 4)
    local x2 = gx + (i / (n - 1)) * (gw - 4) + 2
    local y2 = gy + gh / 2 - (math.max(-100, math.min(100, pts[i + 1])) / 100.0) * (gh / 2 - 4)
    lcd.drawLine(x1, y1, x2, y2, SOLID, cPx)
    lcd.drawFilledRectangle(x1 - 2, y1 - 2, 4, 4, cPx)
  end
  local lx = gx + (gw - 4) + 2
  local ly = gy + gh / 2 - (math.max(-100, math.min(100, pts[n])) / 100.0) * (gh / 2 - 4)
  lcd.drawFilledRectangle(lx - 2, ly - 2, 4, 4, cPx)

  if activePtIdx and activePtIdx >= 1 and activePtIdx <= n then
    local ax = gx + ((activePtIdx - 1) / (n - 1)) * (gw - 4) + 2
    local ay = gy + gh / 2 - (math.max(-100, math.min(100, pts[activePtIdx])) / 100.0) * (gh / 2 - 4)
    lcd.drawRectangle(ax - 4, ay - 4, 9, 9, cPx)
    lcd.drawLine(ax, gy + 2, ax, gy + gh - 2, DOTTED, cPx)
  end

  if stickNorm then
    local clamped = math.max(-1.0, math.min(1.0, stickNorm))
    local sx = gx + ((clamped + 1.0) / 2.0) * (gw - 4) + 2
    lcd.drawLine(sx, gy + 2, sx, gy + gh - 2, DOTTED, cPx)
  end
end

local function getMenuLayout()
  if GFX.isHD and tx.hdMenuRows == 8 then
    return 8, LCD_Y + 24, 18, 16, 1
  end
  return 6, LCD_Y + 25, 23, 19, 1
end

local function drawMenuPage(title, rows, cBg, cPx, graphFn)
  lcd.drawText(LCD_X + 12, LCD_Y + 4, title, cPx + GFX.fTinyB)
  lcd.drawText(LCD_X + LCD_W - 12, LCD_Y + 4, tr("grpShort") .. tx.activeGroup, cPx + GFX.fTinyB + A_RIGHT)
  lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

  if tx.cursor > #rows then tx.cursor = #rows end
  if tx.cursor < 1 then tx.cursor = 1 end

  local maxVis, rowTop, rowStep, rowH, txtOff = getMenuLayout()
  local startIdx = 1
  if tx.cursor > maxVis then startIdx = tx.cursor - maxVis + 1 end
  tx.scrollStart = startIdx

  local wList = graphFn and 258 or (LCD_W - 20)

  for idx = startIdx, math.min(#rows, startIdx + maxVis - 1) do
    local r = rows[idx]
    local ry = rowTop + (idx - startIdx) * rowStep
    local sel = (idx == tx.cursor)
    if sel then lcd.drawFilledRectangle(LCD_X + 10, ry - 1, wList, rowH, cPx) end
    local fg = sel and cBg or cPx
    local rowFnt = (GFX.isHD and (maxVis == 8 or graphFn)) and GFX.fTiny or GFX.fTinyB
    lcd.drawText(LCD_X + 14, ry + txtOff, r.lbl, fg + rowFnt)
    if r.val and r.val ~= "" then
      local vs = tostring(r.val)
      if sel and tx.editing then vs = "[" .. vs .. "]" end
      lcd.drawText(LCD_X + 10 + wList - 6, ry + txtOff, vs, fg + rowFnt + A_RIGHT)
    end
  end

  -- Pasek przewijania dla dluzszych list (> maxVis wierszy)
  if #rows > maxVis then
    local sbX = graphFn and (LCD_X + 271) or (LCD_X + LCD_W - 7)
    local sbY = LCD_Y + 24
    local sbH = 140
    lcd.drawLine(sbX + 1, sbY, sbX + 1, sbY + sbH, DOTTED, cPx)
    local thumbH = math.max(12, math.floor((maxVis / #rows) * sbH))
    local maxStart = math.max(1, #rows - maxVis)
    local thumbY = sbY + math.floor(((startIdx - 1) / maxStart) * (sbH - thumbH))
    lcd.drawFilledRectangle(sbX, thumbY, 3, thumbH, cPx)
  end

  if graphFn then graphFn() end
end

-- (TIMER_MODES/BEEPS/PERS w L10N)

local function renderMenuSystem(cBg, cPx, out)
  -- 1. HAUPTMENU SETUP
  if tx.menu == "SETUP" then
    if tx.sub == "ROOT" then
      drawMenuPage(tr("mSetup"), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("sLaut"),     val = onOff(tx.sounds.alarmBeep) },
        { lbl = tr("sMlink"),    val = tx.telemLinkAlive and tr("online") or tr("offline") },
        { lbl = tr("sPhasen"),   val = tx.etxFmName },
        { lbl = tr("sSensorik"), val = "5 LED" },
        { lbl = tr("sVario"),    val = PRO.varioSummary() },
        { lbl = tr("sGeberZ"),   val = tr("liveTag") },
        { lbl = tr("sMagic"),    val = etxCountConfiguredLogicalSwitches() .. "/16" },
        { lbl = tr("sSpecFunc"), val = SF.countConfigured() .. "/16" },
        { lbl = tr("sGvars"),    val = GV.countNonZero(tx.etxFmIdx) .. "/9" },
        { lbl = tr("sFailsafe"), val = FS.summaryTag() },
        { lbl = tr("sDigi"),     val = DIGI.countActive() .. "/2" },
        { lbl = tr("sSender"),   val = PRO.pinEn and "PIN" or tr("txShort") },
        { lbl = tr("sBenutzer"), val = LANG_CODES[tx.langIdx] },
        { lbl = tr("sTrainer"),  val = PRO.trnSummary() }
      }, cBg, cPx)
    elseif tx.sub == "LAUT" then
      drawMenuPage(tr("tLaut"), {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("lBeepKey"),   val = onOff(tx.sounds.tastatur) },
        { lbl = tr("lBeepDial"),  val = onOff(tx.sounds.drehscheibe) },
        { lbl = tr("lBeepAlarm"), val = onOff(tx.sounds.alarmBeep) },
        { lbl = tr("lVibAlarm"),  val = onOff(tx.sounds.vibAlarm) }
      }, cBg, cPx)
    elseif tx.sub == "MLINK" then
      local s0, s1 = tx.sensors[1], tx.sensors[2]
      drawMenuPage(tr("tMlink"), {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("mlRange"),  val = onOff(tx.rangeTest) },
        { lbl = tr("mlLinkSt"), val = s1.present and (math.floor(s1.val) .. "%") or "---" },
        { lbl = tr("mlRxBt"),    val = s0.present and string.format("%.1fV", s0.val) or "-.-V" },
        { lbl = tr("mlRescan"),  val = "ENTER" },
        { lbl = tr("tmGraphGo"), val = "INFO 9" }
      }, cBg, cPx)
    elseif tx.sub == "PHASEN" then
      local apiTag = etxCanWriteFlightMode() and "" or " [RO]"
      local fmvStat = PRO.FMV.en and (tr("on") .. " (" .. tostring(PRO.fmvCountActive()) .. ")") or tr("off")
      local rows = {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("phCur"),      val = "FM" .. tx.etxFmIdx .. " " .. string.sub(tx.etxFmName, 1, 9) },
        { lbl = tr("phGrp"),      val = tr("grpShort") .. tx.activeGroup },
        { lbl = tr("phVoiceAll"), val = fmvStat }
      }
      for fmIdx = 0, FM_MAX_COUNT - 1 do
        local fm = etxGetFlightMode(fmIdx)
        local isAct = (fmIdx == (tx.etxFmIdx or 0))
        local star = isAct and "*" or " "
        local nm = (fm.name and #fm.name > 0) and string.sub(fm.name, 1, 7) or "---"
        local swStr = (fmIdx == 0) and "DEF" or etxGetSwitchLabel(fm.switch)
        local vTag = PRO.fmvModeTag(fmIdx)
        local vPart = (#vTag > 0) and ("<" .. vTag .. ">") or ""
        local fadeStr = string.format("%.1f/%.1fs", (fm.fadeIn or 0) / 10.0, (fm.fadeOut or 0) / 10.0)
        table.insert(rows, {
          lbl = string.format("FM%d%s %-7s [%s] %s", fmIdx, star, nm, swStr, vPart),
          val = fadeStr
        })
      end
      drawMenuPage(tr("tPhasen") .. apiTag, rows, cBg, cPx)
    elseif tx.sub == "PHASEN_DETAIL" then
      local fmIdx = tx.selFm
      local fm = etxGetFlightMode(fmIdx)
      local fmv = PRO.fmvGet(fmIdx)
      local isAct = (fmIdx == (tx.etxFmIdx or 0))
      local apiTag = etxCanWriteFlightMode() and "" or " RO"
      local nmDisp = (fm.name and #fm.name > 0) and fm.name or "---"
      local swDisp
      if fmIdx == 0 then
        swDisp = tr("phDefSw")
      else
        local swId = fm.switch or 0
        swDisp = (swId ~= 0) and (etxGetSwitchLabel(swId) .. (etxIsSwitchActive(swId) and (" [" .. tr("on") .. "]") or "")) or "---"
      end
      local titleStr = string.format("FM%d%s%s [%s]", fmIdx, (#(fm.name or "") > 0) and (":" .. string.sub(fm.name, 1, 8)) or "", apiTag, onOff(isAct))
      drawMenuPage(titleStr, {
        { lbl = tr("exit"),        val = "" },
        { lbl = tr("phSel"),       val = "FM" .. tostring(fmIdx) .. (isAct and " *" or "") },
        { lbl = tr("phName"),      val = nmDisp },
        { lbl = tr("phSwitch"),    val = swDisp },
        { lbl = tr("phFadeIn"),    val = string.format("%.1fs", (fm.fadeIn or 0) / 10.0) },
        { lbl = tr("phFadeOut"),   val = string.format("%.1fs", (fm.fadeOut or 0) / 10.0) },
        { lbl = tr("phVoiceMode"), val = L10N.get(L10N.fmvModes, fmv.mode) or tr("off") },
        { lbl = tr("phVoiceTrk"),  val = (fmv.track and #fmv.track > 0) and (fmv.track .. ".wav") or "---" },
        { lbl = tr("phVoiceTest"), val = (fmv.mode > 0) and "ENTER" or "---" },
        { lbl = tr("phReset"),     val = tr("btnDel") }
      }, cBg, cPx)
    elseif tx.sub == "SENSORIK" then
      drawMenuPage(tr("tSensorik"), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("alAkku"),    val = string.format("%.1fV", tx.alarmCfg.akkuMinV) },
        { lbl = tr("alTemp"),    val = tx.alarmCfg.tempMaxC .. " C" },
        { lbl = tr("alTank"),    val = tx.alarmCfg.tankMinP .. " %" },
        { lbl = tr("alEcu"),     val = tostring(tx.alarmCfg.ecuMinLqi) },
        { lbl = tr("alWarn"),    val = tx.alarmCfg.warnMaxA .. " A" },
        { lbl = tr("alBatMenu"), val = PRO.batSummaryTag() },
        { lbl = tr("alTest"),    val = "ENTER" },
        { lbl = tr("alClear"),   val = "ENTER" }
      }, cBg, cPx)
    elseif tx.sub == "BAT_MAH" then
      local cVal = ((PRO.BAT.cells or 0) == 0)
        and ("AUTO" .. ((PRO.BAT.detCells or 0) > 0 and (" (" .. PRO.BAT.detCells .. "S)") or ""))
        or (tostring(PRO.BAT.cells) .. "S")
      drawMenuPage(tr("tBatMah"), {
        { lbl = tr("exit"),    val = "" },
        { lbl = tr("btEnable"),val = onOff(PRO.BAT.en) },
        { lbl = tr("btChem"),  val = L10N.get(L10N.batChems, PRO.BAT.chem or 1) or "LiPo" },
        { lbl = tr("btCells"), val = cVal },
        { lbl = tr("btSag"),   val = tostring(PRO.BAT.sagSec or 3) .. " s" },
        { lbl = tr("btCap"),   val = tostring(PRO.BAT.capMah) .. " mAh" },
        { lbl = tr("btWarn"),  val = tostring(PRO.BAT.warnPct) .. "%" },
        { lbl = tr("btSrc"),   val = L10N.get(L10N.batSrcs, PRO.BAT.srcMode) or "AUTO" },
        { lbl = tr("btUsed"),  val = string.format("%d mAh (%d%%)", math.floor(PRO.BAT.usedMah + 0.5), PRO.batUsedPct()) },
        { lbl = tr("btReset"), val = tr("btnDel") }
      }, cBg, cPx, function()
        PRO.drawBatPanel(cBg, cPx)
      end)
    elseif tx.sub == "AUDIT" then
      if #PRO.AUD.items == 0 then PRO.audRun() end
      local rows = {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("audRescan"), val = PRO.audSummaryTag() }
      }
      for _, it in ipairs(PRO.AUD.items) do
        local tag = (it.sev == 2) and tr("audErrTag") or ((it.sev == 1) and tr("audWrnTag") or tr("audAllOk"))
        rows[#rows + 1] = { lbl = it.lbl, val = tag }
      end
      drawMenuPage(tr("tAudit"), rows, cBg, cPx, function()
        PRO.drawAuditPanel(cBg, cPx)
      end)
    elseif tx.sub == "VARIO" then
      local swDisp = (PRO.varioSwId == 0) and tr("vrAlwaysOn") or (etxGetSwitchLabel(PRO.varioSwId) .. (etxIsSwitchActive(PRO.varioSwId) and (" [" .. tr("on") .. "]") or ""))
      local rasDisp = (PRO.varioRaster == 0) and tr("off") or (tostring(PRO.varioRaster) .. " m")
      drawMenuPage(tr("tVario"), {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("vrEnable"), val = onOff(PRO.varioEn) },
        { lbl = tr("vrSwitch"), val = swDisp },
        { lbl = tr("vrSink"),   val = string.format("%+.1fm/s", PRO.varioSink10 / 10.0) },
        { lbl = tr("vrDead"),   val = string.format("%.1fm/s", PRO.varioDead10 / 10.0) },
        { lbl = tr("vrTone"),   val = onOff(PRO.varioTone) },
        { lbl = tr("vrRaster"), val = rasDisp },
        { lbl = tr("vrRstMax"), val = string.format("%.0fm", PRO.varioMaxAlt) }
      }, cBg, cPx, function()
        PRO.drawVarioPanel(cBg, cPx)
      end)
    elseif tx.sub == "GEBERZ" then
      drawMenuPage(tr("tGeberZ"), {
        { lbl = tr("exit"), val = "" },
        { lbl = "AIL", val = string.format("%+d%%", math.floor(((getValue("ail") or 0) / 1024) * 100)) },
        { lbl = "ELE", val = string.format("%+d%%", math.floor(((getValue("ele") or 0) / 1024) * 100)) },
        { lbl = "RUD", val = string.format("%+d%%", math.floor(((getValue("rud") or 0) / 1024) * 100)) },
        { lbl = "THR", val = string.format("%+d%%", math.floor(((getValue("thr") or 0) / 1024) * 100)) },
        { lbl = "S1 / S2", val = math.floor(((getValue(HW.pot1Key) or 0)/1024)*100) .. "/" .. math.floor(((getValue(HW.pot2Key) or 0)/1024)*100) },
        { lbl = "LS / RS", val = math.floor(((getValue(HW.sl1Key) or 0)/1024)*100) .. "/" .. math.floor(((getValue(HW.sl2Key) or 0)/1024)*100) },
        { lbl = tr("spMapMenu"), val = PRO.mapSummaryTag() }
      }, cBg, cPx)
    elseif tx.sub == "MAGIC" then
      local rows = { { lbl = tr("exit"), val = "" } }
      for i = 1, 16 do
        local ls = etxGetLogicalSwitch(i)
        local isAct = etxIsLogicalSwitchActive(i)
        local isSet = (ls.func or 0) ~= (LS_FUNC_NONE or 0)
        local star = isAct and "*" or " "
        local sumStr = etxFormatLsSummary(ls)
        local valStr = isAct and tr("on") or (isSet and tr("off") or "---")
        table.insert(rows, {
          lbl = string.format("L%02d%s %s", i, star, string.sub(sumStr, 1, 20)),
          val = valStr
        })
      end
      drawMenuPage(tr("tMagic"), rows, cBg, cPx)
    elseif tx.sub == "MAGIC_DETAIL" then
      local idx = tx.selMagic
      local ls = etxGetLogicalSwitch(idx)
      local meta = etxGetLsFuncMeta(ls.func)
      local isAct = etxIsLogicalSwitchActive(idx)
      local titleStr = string.format("%s L%02d [%s]", tr("msTitlePref"), idx, onOff(isAct))
      local rows = {
        { lbl = tr("exit"),   val = "" },
        { lbl = tr("msFunc"), val = meta.label }
      }
      if meta.kind ~= "none" then
        if meta.kind == "sw_sw" then
          local v1Lbl = etxGetSwitchLabel(ls.v1)
          local v2Lbl = etxGetSwitchLabel(ls.v2)
          table.insert(rows, { lbl = tr("msV1Sw"), val = (ls.v1 and ls.v1 ~= 0) and (v1Lbl .. (etxIsSwitchActive(ls.v1) and (" [" .. tr("on") .. "]") or "")) or "---" })
          table.insert(rows, { lbl = tr("msV2Sw"), val = (ls.v2 and ls.v2 ~= 0) and (v2Lbl .. (etxIsSwitchActive(ls.v2) and (" [" .. tr("on") .. "]") or "")) or "---" })
        elseif meta.kind == "src_val" then
          table.insert(rows, { lbl = tr("msV1Src"), val = etxFormatLsLiveSource(ls.v1) })
          table.insert(rows, { lbl = tr("msV2Val"), val = etxFormatLsV2(ls.v1, ls.v2) })
        elseif meta.kind == "src_src" then
          table.insert(rows, { lbl = tr("msV1Src"), val = etxFormatLsLiveSource(ls.v1) })
          table.insert(rows, { lbl = tr("msV2Src"), val = etxFormatLsLiveSource(ls.v2) })
        elseif meta.kind == "timer" then
          table.insert(rows, { lbl = tr("msTOn"),  val = string.format("%.1fs", (ls.v1 or 0) / 10.0) })
          table.insert(rows, { lbl = tr("msTOff"), val = string.format("%.1fs", (ls.v2 or 0) / 10.0) })
        else
          table.insert(rows, { lbl = "V1", val = tostring(math.floor(ls.v1 or 0)) })
          table.insert(rows, { lbl = "V2", val = tostring(math.floor(ls.v2 or 0)) })
        end
        local andId = ls["and"] or 0
        local andLbl = etxGetSwitchLabel(andId)
        table.insert(rows, { lbl = tr("msAndSw"), val = (andId ~= 0) and (andLbl .. (etxIsSwitchActive(andId) and (" [" .. tr("on") .. "]") or "")) or "---" })
        local durVal = ls.duration or 0
        table.insert(rows, { lbl = tr("msDur"),   val = (durVal > 0) and string.format("%.1fs", durVal / 10.0) or "---" })
        table.insert(rows, { lbl = tr("msDelay"), val = string.format("%.1fs", (ls.delay or 0) / 10.0) })
        table.insert(rows, { lbl = tr("msClear"), val = tr("btnDel") })
      end
      drawMenuPage(titleStr, rows, cBg, cPx)
    elseif tx.sub == "SF" then
      local apiTag = SF.canWrite() and "" or " [RO]"
      local rows = { { lbl = tr("exit"), val = "" } }
      for i = 1, SF.MAX do
        local cf = SF.get(i)
        local lStr, vStr = SF.formatRow(i, cf)
        table.insert(rows, { lbl = lStr, val = vStr })
      end
      drawMenuPage(tr("tSpecFunc") .. apiTag, rows, cBg, cPx)
    elseif tx.sub == "SF_DETAIL" then
      local idx = tx.selSf
      local cf = SF.get(idx)
      local swId = cf.switch or 0
      local isAct = (swId ~= 0) and etxIsSwitchActive(swId)
      local apiTag = SF.canWrite() and "" or " RO"
      local meta = SF.getFuncMeta(cf.func)
      local swDisp = (swId ~= 0) and (SF.getSwitchLabel(swId) .. (isAct and (" [" .. tr("on") .. "]") or "")) or "---"
      local titleStr = string.format("SF%02d%s [%s]", idx, apiTag, (swId == 0) and tr("off") or (isAct and tr("on") or tr("btnArm")))
      local rows = {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("sfSwitch"), val = swDisp },
        { lbl = tr("sfFunc"),   val = SF.funcLabel(meta) }
      }
      if meta.kind == "override" then
        local chNum = (math.floor(cf.param or 0) % 16) + 1
        local chO = etxGetOutput(chNum)
        local chNm = (chO.name and #chO.name > 0) and (" " .. chO.name) or ""
        table.insert(rows, { lbl = tr("sfOvrCh"),  val = "CH" .. chNum .. chNm })
        table.insert(rows, { lbl = tr("sfOvrVal"), val = string.format("%+d%%", math.floor(cf.value or 0)) })
        table.insert(rows, { lbl = tr("sfActive"), val = onOff((cf.active or 0) ~= 0) })
      elseif meta.kind == "track" then
        local tn = (cf.name and #cf.name > 0) and cf.name or "---"
        table.insert(rows, { lbl = tr("sfTrack"),  val = tn })
        table.insert(rows, { lbl = tr("sfRepeat"), val = SF.formatRepeat(cf.active) })
        table.insert(rows, { lbl = tr("sfTest"),   val = "ENTER" })
      elseif meta.kind == "value" then
        table.insert(rows, { lbl = tr("sfValSrc"), val = SF.formatValSource(cf.value, true) })
        table.insert(rows, { lbl = tr("sfRepeat"), val = SF.formatRepeat(cf.active) })
        table.insert(rows, { lbl = tr("sfTest"),   val = "ENTER" })
      elseif meta.kind == "sound" then
        local sn = SF.SOUNDS[cf.value or 0] or tostring(cf.value or 0)
        table.insert(rows, { lbl = tr("sfSound"),  val = sn })
        table.insert(rows, { lbl = tr("sfRepeat"), val = SF.formatRepeat(cf.active) })
        table.insert(rows, { lbl = tr("sfTest"),   val = "ENTER" })
      elseif meta.kind == "reset" then
        local rt = SF.RESETS[cf.value or 0] or ("#" .. tostring(cf.value or 0))
        table.insert(rows, { lbl = tr("sfResetTgt"), val = rt })
        table.insert(rows, { lbl = tr("sfActive"),   val = onOff((cf.active or 0) ~= 0) })
      elseif meta.kind == "haptic" then
        table.insert(rows, { lbl = tr("sfHapVal"), val = "P" .. tostring(math.floor(cf.value or 0) % 4) })
        table.insert(rows, { lbl = tr("sfRepeat"), val = SF.formatRepeat(cf.active) })
        table.insert(rows, { lbl = tr("sfTest"),   val = "ENTER" })
      end
      table.insert(rows, { lbl = tr("sfClear"), val = tr("btnDel") })
      drawMenuPage(titleStr, rows, cBg, cPx)
    elseif tx.sub == "GV" then
      local apiTag = GV.canWrite() and "" or " [RO]"
      local fIdx = tx.gvFmIdx or 0
      local isActFm = (fIdx == (tx.etxFmIdx or 0))
      local fmNm = etxGetFlightModeName(fIdx)
      local fmDisp = string.format("FM%d%s%s", fIdx, isActFm and "*" or "", (#fmNm > 0) and (" " .. string.sub(fmNm, 1, 7)) or "")
      local rows = {
        { lbl = tr("exit"),    val = "" },
        { lbl = tr("gvFmSel"), val = fmDisp }
      }
      for g = 1, GV.MAX do
        local gNm = GV.getName(g)
        local nmPart = (#gNm > 0) and (" " .. gNm) or ""
        local actPart = ""
        if not isActFm then
          local actEff = GV.getEffective(g, tx.etxFmIdx or 0)
          actPart = string.format(" [%s:%+d]", tr("gvActShort"), actEff)
        end
        table.insert(rows, {
          lbl = string.format("GV%d%s%s", g, nmPart, actPart),
          val = GV.formatCell(g, fIdx)
        })
      end
      drawMenuPage(tr("tGvars") .. apiTag, rows, cBg, cPx)
    elseif tx.sub == "GV_DETAIL" then
      local g = tx.selGv
      local gNm = GV.getName(g)
      local actEff = GV.getEffective(g, tx.etxFmIdx or 0)
      local apiTag = GV.canWrite() and "" or " RO"
      local stepVal = GV.STEPS[tx.gvStepIdx] or 5
      local titleStr = string.format("GV%d%s%s [FM%d:%+d]", g, (#gNm > 0) and (":" .. gNm) or "", apiTag, tx.etxFmIdx or 0, actEff)
      local rows = {
        { lbl = tr("exit"),   val = "" },
        { lbl = tr("gvSel"),  val = "GV" .. tostring(g) .. ((#gNm > 0) and (" " .. gNm) or "") },
        { lbl = tr("gvStep"), val = "+/-" .. tostring(stepVal) }
      }
      for f = 0, FM_MAX_COUNT - 1 do
        local isAct = (f == (tx.etxFmIdx or 0))
        local star = isAct and "*" or " "
        local fNm = etxGetFlightModeName(f)
        local nmPart = (#fNm > 0) and (" " .. string.sub(fNm, 1, 8)) or ""
        table.insert(rows, {
          lbl = string.format("FM%d%s%s", f, star, nmPart),
          val = GV.formatCell(g, f)
        })
      end
      table.insert(rows, { lbl = tr("gvCopyAll"), val = "ENTER" })
      drawMenuPage(titleStr, rows, cBg, cPx)
    elseif tx.sub == "FS" then
      local mIdx = tx.fsModIdx or 0
      local modTbl, hasMod = FS.getModule(mIdx)
      local mType = FS.getModuleTypeLabel(modTbl)
      local mTag = (mIdx == 0 and tr("fsModInt") or tr("fsModExt")) .. " (" .. mType .. ")"
      local curMode = FS.getMode(mIdx)
      local chStart = (modTbl.channelsStart or 0) + 1
      local chCnt = modTbl.channelsCount or 16
      local rangeStr = (hasMod and (modTbl.Type or modTbl.type or 0) ~= 0)
        and string.format("CH%d..%d (%d)", chStart, math.min(32, chStart + chCnt - 1), chCnt)
        or tr("off")
      local thrCh = SF.detectThrottleChIdx() + 1
      local apiTag = FS.hasNativeChannels() and " [ETX]" or (FS.canWriteModule() and " [ETX+SD]" or " [SD]")
      local rows = {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("fsModSel"),   val = mTag },
        { lbl = tr("fsMode"),     val = L10N.get(L10N.fsModes, curMode) or tostring(curMode) },
        { lbl = tr("fsRange"),    val = rangeStr },
        { lbl = tr("fsCapture"),  val = tr("btnSet") },
        { lbl = tr("fsSafeThr"),  val = "CH" .. tostring(thrCh) },
        { lbl = tr("fsResetAll"), val = (L10N.fsVal[tx.langIdx or 1] or L10N.fsVal[1]).hold }
      }
      for ch = 1, 16 do
        local o = etxGetOutput(ch)
        local nm = (o.name and #o.name > 0) and o.name or ("CH" .. ch)
        local fsVal = FS.getChannel(ch)
        local liveTag = string.format("[%+.0f%%]", out[ch] or 0)
        table.insert(rows, {
          lbl = string.format("CH%02d %-6s %s", ch, nm, liveTag),
          val = FS.formatValue(fsVal)
        })
      end
      drawMenuPage(tr("tFailsafe") .. apiTag, rows, cBg, cPx)
    elseif tx.sub == "DIGI" then
      local k = DIGI.selSlot
      local s = DIGI.slots[k]
      local vStr = DIGI.readDisplay(s)
      local rows = {
        { lbl = tr("exit"),   val = "" },
        { lbl = tr("dgKnob"), val = tr("dgKnobPref") .. tostring(k) .. " (S" .. tostring(k) .. ")" },
        { lbl = tr("dgMode"), val = (L10N.digiKind[s.kind] and L10N.digiKind[s.kind][tx.langIdx or 1]) or s.kind }
      }
      if s.kind ~= "NONE" then
        local tgtVal = "---"
        local fldVal = "---"
        if s.kind == "GV" then
          tgtVal = "GV" .. tostring(s.id)
          fldVal = "FM" .. tostring(tx.etxFmIdx or 0) .. " (" .. vStr .. ")"
        elseif s.kind == "GEBER" then
          local a = tx.axes[s.id] or tx.axes[1]
          tgtVal = axisName(a)
          fldVal = (L10N.get(L10N.digiGeber, s.fld) or "D/R") .. " (" .. vStr .. ")"
        elseif s.kind == "MIX" then
          tgtVal = string.format("CH%02d L%d", (s.id or 0) + 1, (s.sub or 0) + 1)
          fldVal = (L10N.get(L10N.digiMix, s.fld) or "W") .. " (" .. vStr .. ")"
        elseif s.kind == "SERVO" then
          tgtVal = string.format("CH%02d", s.id or 1)
          fldVal = (L10N.get(L10N.digiServo, s.fld) or "Sub") .. " (" .. vStr .. ")"
        end
        table.insert(rows, { lbl = tr("dgTarget"), val = tgtVal })
        table.insert(rows, { lbl = tr("dgField"),  val = fldVal })
        table.insert(rows, { lbl = tr("dgStep"),   val = "+/-" .. tostring(s.step or 1) })
        table.insert(rows, { lbl = tr("dgClear"),  val = tr("btnDel") })
      end
      drawMenuPage(tr("tDigi"), rows, cBg, cPx)
    elseif tx.sub == "SENDER" then
      local hdRowVal  = tostring(tx.hdMenuRows) .. tr("sdRowsUnit") .. (GFX.isHD and "" or " (HD)")
      local hdSensVal = tostring(tx.hdSensPerPage) .. tr("sdSensUnit") .. (GFX.isHD and "" or " (HD)")
      local hdFntVal  = (tx.hdFontCompact and tr("hdFontComp") or tr("hdFontStd")) .. (GFX.isHD and "" or " (HD)")
      drawMenuPage(tr("tSender"), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("sdKontr"),   val = tostring(tx.contrast) },
        { lbl = tr("sdTrimG"),   val = tr("sdTrimPref") .. tx.trimGrafik },
        { lbl = tr("sdHdRows"),  val = hdRowVal },
        { lbl = tr("sdHdSens"),  val = hdSensVal },
        { lbl = tr("sdHdFont"),  val = hdFntVal },
        { lbl = tr("sdStart"),   val = onOff(tx.showStart) },
        { lbl = tr("sdSafety"),  val = onOff(tx.safetyBoot) },
        { lbl = tr("sdPinEn"),   val = onOff(PRO.pinEn) },
        { lbl = tr("sdPinSet"),  val = PRO.pinEn and "****" or PRO.getPinString() },
        { lbl = tr("sdChkCfg"),  val = PRO.chkSummaryTag() },
        { lbl = tr("sdSaveNow"), val = "ENTER" },
        { lbl = tr("sdReset"),   val = "!" }
      }, cBg, cPx)
    elseif tx.sub == "SAFETY_CFG" then
      local function fmtChkSw(i)
        local sid = PRO.CHK.sw[i] or 0
        if sid == 0 then return "---" end
        return etxGetSwitchLabel(sid) .. (etxIsSwitchActive(sid) and " [OK]" or " [!]")
      end
      drawMenuPage(tr("tChkCfg"), {
        { lbl = tr("exit"),        val = "" },
        { lbl = tr("sdSafety"),    val = onOff(tx.safetyBoot) },
        { lbl = tr("chkThrMode"),  val = L10N.get(L10N.chkThrModes, PRO.CHK.thrMode) or tr("off") },
        { lbl = tr("chkAutoPass"), val = onOff(PRO.CHK.autoPass) },
        { lbl = tr("chkSwSlot") .. "1 (AUF=!)", val = fmtChkSw(1) },
        { lbl = tr("chkSwSlot") .. "2 (AUF=!)", val = fmtChkSw(2) },
        { lbl = tr("chkSwSlot") .. "3 (AUF=!)", val = fmtChkSw(3) },
        { lbl = tr("chkSwSlot") .. "4 (AUF=!)", val = fmtChkSw(4) },
        { lbl = tr("chkCapture"),  val = tr("btnSet") },
        { lbl = tr("chkTestNow"),  val = "ENTER" },
        { lbl = tr("chkClear"),    val = tr("btnDel") }
      }, cBg, cPx, function()
        PRO.drawChkPanel(cBg, cPx)
      end)
    elseif tx.sub == "MAPA" then
      local filt = PRO.mapFilteredList()
      local fLbl = L10N.get(L10N.mapFilters, PRO.MAP.filterIdx) or "ALL"
      local rows = {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("mpFilter"), val = fLbl .. " (" .. tostring(#filt) .. ")" }
      }
      if #filt == 0 then
        rows[#rows + 1] = { lbl = tr("mpEmpty"), val = "---" }
      else
        for _, it in ipairs(filt) do
          local lStr = PRO.mapLiveState(it)
          rows[#rows + 1] = {
            lbl = string.format("%-4s [%d]", it.name, #it.binds),
            val = lStr
          }
        end
      end
      drawMenuPage(tr("tMap"), rows, cBg, cPx, function()
        PRO.drawMapPanel(cBg, cPx, filt)
      end)
    elseif tx.sub == "TRAINER" then
      local swId = PRO.TRN.swId or 0
      local swDisp = (swId ~= 0) and (etxGetSwitchLabel(swId) .. (etxIsSwitchActive(swId) and (" [" .. tr("on") .. "]") or "")) or "---"
      local map = PRO.TRN.MAPS[PRO.TRN.mapIdx] or PRO.TRN.MAPS[1]
      local ovrPct = PRO.TRN.OVRS[PRO.TRN.ovrIdx] or 0
      drawMenuPage(tr("tTrainer"), {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("trSw"),     val = swDisp },
        { lbl = tr("trMap"),    val = map.name },
        { lbl = tr("trAil"),    val = onOff(PRO.TRN.en[1]) },
        { lbl = tr("trEle"),    val = onOff(PRO.TRN.en[2]) },
        { lbl = tr("trRud"),    val = onOff(PRO.TRN.en[3]) },
        { lbl = tr("trThr"),    val = onOff(PRO.TRN.en[4]) },
        { lbl = tr("trWeight"), val = tostring(PRO.TRN.weight) .. "%" },
        { lbl = tr("trOvr"),    val = (ovrPct > 0) and (tostring(ovrPct) .. "%") or tr("off") },
        { lbl = tr("trApply"),  val = "ETX" },
        { lbl = tr("trClear"),  val = tr("btnDel") }
      }, cBg, cPx, function()
        PRO.drawTrainerPanel(cBg, cPx)
      end)
    elseif tx.sub == "BENUTZER" then
      local expVal = (#PRO.bkpStatus > 0) and PRO.bkpStatus or "BKP"
      local impVal = (PRO.bkpCount > 0) and (tostring(PRO.bkpCount) .. "/" .. tostring(#PRO.BKP_FILES)) or tr("bnNoBkp")
      drawMenuPage(tr("tBenutzer"), {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("bnLang"),   val = LANGS[tx.langIdx] },
        { lbl = tr("bnSdStat"), val = "SD: " .. (tx.langSkipped and tr("sdSkip") or (tx.sdLoaded and tr("btnOk") or tr("sdNew"))) },
        { lbl = tr("bnExport"), val = expVal },
        { lbl = tr("bnImport"), val = impVal },
        { lbl = tr("bnReset"),  val = "!" }
      }, cBg, cPx)
    end

  -- 2. HAUPTMENU STEUERFUNKTIONEN (LIVE EDGETX INPUTS: MULTI-LINE D/R, EXPO, SW, FM0..8 + MSW!)
  elseif tx.menu == "GEBER" then
    if tx.sub == "ROOT" then
      local rows = { { lbl = tr("exit"), val = "" } }
      for _, a in ipairs(tx.axes) do
        local inpIdx = etxFindInputForStick(a.src)
        local tag = "---"
        if inpIdx then
          local cnt = PRO.inpGetCount(inpIdx)
          local _, inp = PRO.inpGetActiveLine(inpIdx)
          if inp then
            local wStr = GV.formatWeight(inp.weight, false)
            local eRaw = (inp.curveType == 1) and (inp.curveValue or 0) or 0
            local eStr = GV.formatParam(eRaw, 0, false, true)
            local cntTag = (cnt > 1) and (tostring(cnt) .. "L ") or ""
            tag = cntTag .. "W:" .. wStr .. " E:" .. eStr
          end
        end
        table.insert(rows, { lbl = axisName(a) .. " ....", val = tag })
      end
      table.insert(rows, { lbl = tr("gGasSetup"), val = GAS.summaryTag() })
      table.insert(rows, { lbl = tr("gSeqMenu"),  val = SEQ.summaryTag() })
      table.insert(rows, { lbl = tr("gMposMenu"), val = MPOS.summaryTag() })
      table.insert(rows, { lbl = tr("gMswMenu"),    val = PRO.mswSummaryTag() })
      table.insert(rows, { lbl = tr("gDrvLimMenu"), val = PRO.drvLimSummary() })
      table.insert(rows, { lbl = tr("gTrimMenu"),   val = PRO.trmSummaryTag() })
      table.insert(rows, { lbl = tr("mxGvarsEd"),   val = GV.countNonZero(tx.etxFmIdx) .. "/9" })
      drawMenuPage(tr("mGeber"), rows, cBg, cPx)
    elseif tx.sub == "DETAIL" then
      local a = tx.axes[tx.selAxis]
      local inpIdx = etxFindInputForStick(a.src)
      local rawNorm = (getValue(a.src) or 0) / 1024.0
      local cnt = inpIdx and PRO.inpGetCount(inpIdx) or 0
      local ln, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
      tx.selInpLine = ln
      if not inp then
        drawMenuPage(axisName(a), {
          { lbl = tr("exit"), val = "" },
          { lbl = tr("gNoInp"), val = a.src }
        }, cBg, cPx)
      else
        local actLn = PRO.inpGetActiveLine(inpIdx)
        local isAct = (ln == actLn)
        local drRaw   = inp.weight or 100
        local expoRaw = (inp.curveType == 1) and (inp.curveValue or 0) or 0
        local offRaw  = inp.offset or 0
        local drEff   = GV.resolveParam(drRaw, 100, false, -125, 125)
        local expoEff = GV.resolveParam(expoRaw, 0, true, -100, 100)
        local offEff  = GV.resolveParam(offRaw, 0, false, -100, 100)
        local swId    = inp.switch or 0
        local swDisp  = (swId ~= 0) and (etxGetSwitchLabel(swId) .. (etxIsSwitchActive(swId) and (" [" .. tr("on") .. "]") or "")) or "---"
        local fmDisp  = etxFormatFmMask(inp.flightModes or 0, true)
        local lnVal   = string.format("L%d/%d%s", ln + 1, cnt, isAct and " *" or "")
        drawMenuPage(string.format("%s [I%d L%d/%d%s]", axisName(a), inpIdx + 1, ln + 1, cnt, isAct and "*" or ""), {
          { lbl = tr("exit"),     val = "" },
          { lbl = tr("gLineSel"), val = lnVal },
          { lbl = tr("gLive"),    val = string.format("%+d%%", math.floor(rawNorm * 100)) },
          { lbl = tr("gDr"),      val = GV.formatWeight(drRaw, true) },
          { lbl = tr("gExpo"),    val = GV.formatParam(expoRaw, 0, true, true) },
          { lbl = tr("gOffs"),    val = GV.formatParam(offRaw, 0, true, false) },
          { lbl = tr("gSw"),      val = swDisp },
          { lbl = tr("gFm"),      val = fmDisp },
          { lbl = tr("gAddLine"), val = (cnt < 6) and "+1" or "MAX" },
          { lbl = tr("gMoveUp"),  val = (ln > 0) and ("L" .. (ln + 1) .. "->L" .. ln) or tr("mxTopLbl") },
          { lbl = tr("gDelLine"), val = (cnt > 1) and tr("btnDel") or "---" }
        }, cBg, cPx, function()
          local pts = {}
          for i = 0, 8 do
            local x = -1.0 + (i / 4.0)
            local e = expoEff / 100.0
            local y = x * (1 - math.abs(e)) + (x * x * x) * e
            pts[#pts + 1] = y * (drEff / 100.0) * 100 + offEff
          end
          drawCurveDiagram(pts, rawNorm, cPx)
          local tag = isAct and ("L" .. (ln + 1) .. " AKT") or ("L" .. (ln + 1) .. " STBY")
          if isAct then
            lcd.drawFilledRectangle(LCD_X + 281, LCD_Y + 28, 60, 14, cPx)
            lcd.drawText(LCD_X + 311, LCD_Y + 29, tag, cBg + F_TINY + A_CENTER)
          else
            lcd.drawText(LCD_X + 284, LCD_Y + 29, tag, cPx + F_TINY)
          end
        end)
      end
    elseif tx.sub == "MSW" then
      local fi = math.max(1, math.min(PRO.MSW.count, PRO.MSW.selCfg or 1))
      PRO.MSW.selCfg = fi
      local it = PRO.MSW.items[fi]
      local swDisp = ((it.swId or 0) ~= 0) and (etxGetSwitchLabel(it.swId) .. (etxIsSwitchActive(it.swId) and "*" or "")) or "---"
      local grDisp = ((it.grp or 0) > 0) and ("G" .. tostring(it.grp)) or "---"
      drawMenuPage(tr("tMsw"), {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("mswOpenPan"), val = "INFO 10" },
        { lbl = tr("mswCount"),   val = tostring(PRO.MSW.count) .. " Fkt" },
        { lbl = tr("mswOutMode"), val = L10N.get(L10N.mswModes, PRO.MSW.outMode) or "DIR" },
        { lbl = tr("mswCodCh"),   val = "CH" .. tostring(PRO.MSW.codedCh) },
        { lbl = tr("mswPulse"),   val = string.format("%.1fs", PRO.MSW.pulse10 / 10.0) },
        { lbl = tr("mswSelFn"),   val = string.format("F%02d %s", fi, it.name) },
        { lbl = tr("mswFnName"),  val = it.name },
        { lbl = tr("mswFnType"),  val = (it.mode == 1) and "MOM" or "LATCH" },
        { lbl = tr("mswFnCh"),    val = (it.ch == 0) and tr("off") or ("CH" .. tostring(it.ch)) },
        { lbl = tr("mswFnSw"),    val = swDisp },
        { lbl = tr("mswFnGrp"),   val = grDisp },
        { lbl = tr("mswFnSlow"),  val = string.format("%.1fs", (it.slow10 or 0) / 10.0) },
        { lbl = tr("mswFnTest"),  val = onOff(it.state) },
        { lbl = tr("mswAllOff"),  val = tostring(PRO.mswCountActive()) .. " ON" },
        { lbl = tr("mswClrEtx"),  val = tr("btnDel") },
        { lbl = tr("mswScOpen"),  val = "INFO 11" },
        { lbl = tr("mswScSel"),   val = string.format("S%d %s", PRO.MSW.selScene, PRO.MSW.scenes[PRO.MSW.selScene].name) },
        { lbl = tr("mswScName"),  val = PRO.MSW.scenes[PRO.MSW.selScene].name },
        { lbl = tr("mswScStep"),  val = string.format("%.1fs", (PRO.MSW.scenes[PRO.MSW.selScene].step10 or 0) / 10.0) },
        { lbl = tr("mswScSw"),    val = ((PRO.MSW.scenes[PRO.MSW.selScene].swId or 0) ~= 0) and etxGetSwitchLabel(PRO.MSW.scenes[PRO.MSW.selScene].swId) or "---" },
        { lbl = tr("mswScCap"),   val = tostring(PRO.mswCountMaskBits(PRO.MSW.scenes[PRO.MSW.selScene].mask)) .. " fkt" },
        { lbl = tr("mswScRun"),   val = "ENTER" },
        { lbl = tr("mswSigTgt"),  val = string.format("F%02d %s", PRO.MSW.sig.targetIdx, PRO.MSW.items[PRO.MSW.sig.targetIdx].name) },
        { lbl = tr("mswSigDot"),  val = string.format("%.1fs", (PRO.MSW.sig.dot10 or 2) / 10.0) }
      }, cBg, cPx, function()
        PRO.drawMswConfigPanel(cBg, cPx)
      end)
    elseif tx.sub == "DRV_LIM" then
      local l = PRO.DRV.lim
      local swDisp = ((l.cruSwId or 0) ~= 0) and (etxGetSwitchLabel(l.cruSwId) .. (etxIsSwitchActive(l.cruSwId) and "*" or "")) or "---"
      drawMenuPage(tr("tDrvLim"), {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("dlEnable"), val = onOff(l.en) },
        { lbl = tr("dlCh"),     val = "CH" .. tostring(l.ch) },
        { lbl = tr("dlPot"),    val = PRO.DRV.POT_LABELS[(l.potIdx or 0) + 1] or "---" },
        { lbl = tr("dlPct"),    val = tostring(l.limPct) .. "%" },
        { lbl = tr("dlCruSw"),  val = swDisp },
        { lbl = tr("dlCruTog"), val = l.cruOn and string.format("%d%%", l.cruVal) or tr("off") },
        { lbl = tr("dlApply"),  val = "ETX" },
        { lbl = tr("dlClear"),  val = tr("btnDel") }
      }, cBg, cPx, function()
        PRO.drawDrvLimPanel(cBg, cPx, out)
      end)
    elseif tx.sub == "GAS" then
      local ch = GAS.chIdx + 1
      local o = etxGetOutput(ch)
      local nm = (o.name and #o.name > 0) and (" " .. o.name) or ""
      local swId, isCut, cutVal = GAS.getNotAusInfo()
      local swDisp = (swId ~= 0) and (etxGetSwitchLabel(swId) .. (isCut and (" " .. tr("gsCutTag")) or "")) or "---"
      local modeDisp = GAS.cntrMode and tr("gsModeCntr") or tr("gsModeAir")
      local su = GAS.getHochlauf()
      local cvNum = GAS.getGasCurveNum()
      local cvDisp = (cvNum >= 1) and ("CV" .. tostring(cvNum) .. " (9P)") or tr("gsNewCv")
      drawMenuPage(tr("tGasSetup"), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("gsCh"),      val = "CH" .. tostring(ch) .. nm },
        { lbl = tr("gsSw"),      val = swDisp },
        { lbl = tr("gsMode"),    val = modeDisp },
        { lbl = tr("gsSlowUp"),  val = string.format("%.1fs", su / 10.0) },
        { lbl = tr("gsCurve9p"), val = cvDisp }
      }, cBg, cPx, function()
        local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
        lcd.drawRectangle(gx, gy, gw, gh, cPx)
        if isCut then
          local bl = (getTime() % 60 < 35)
          if bl then lcd.drawFilledRectangle(gx + 3, gy + 3, gw - 6, 22, cPx) end
          lcd.drawText(gx + math.floor(gw / 2), gy + 7, tr("gsAlarmOn"), (bl and cBg or cPx) + GFX.fTinyB + A_CENTER)
        else
          lcd.drawFilledRectangle(gx + 3, gy + 3, gw - 6, 18, cPx)
          lcd.drawText(gx + math.floor(gw / 2), gy + 5, (swId ~= 0) and tr("gsAlarmFree") or tr("gsAlarmOff"), cBg + GFX.fTinyB + A_CENTER)
        end
        local liveOut = out[ch] or 0
        lcd.drawText(gx + math.floor(gw / 2), gy + 30, string.format("CH%02d: %+d%%", ch, liveOut), cPx + GFX.fSmlB + A_CENTER)
        local bx, by, bw, bh = gx + 10, gy + 58, gw - 20, 16
        lcd.drawRectangle(bx, by, bw, bh, cPx)
        local fillPct = math.max(0, math.min(100, (liveOut + 100) / 2.0))
        lcd.drawFilledRectangle(bx + 2, by + 2, math.floor((fillPct / 100.0) * (bw - 4)), bh - 4, cPx)
        lcd.drawText(bx, gy + 82, string.format("%s %+d%%", tr("gsCutLbl"), cutVal), cPx + GFX.fTinyB)
        lcd.drawText(bx, gy + 98, string.format("%s %.1fs", tr("gsSlowLbl"), su / 10.0), cPx + GFX.fTinyB)
        lcd.drawText(bx, gy + 115, GAS.cntrMode and tr("gsFootCntr") or tr("gsFootAir"), cPx + F_TINY)
      end)
    elseif tx.sub == "SEQ" then
      local rows = SEQ.getRowList()
      drawMenuPage(tr("tSeq"), rows, cBg, cPx, function()
        SEQ.drawTimeline(cBg, cPx, out)
      end)
    elseif tx.sub == "MPOS" then
      local rows = MPOS.getRowList()
      drawMenuPage(tr("tMpos"), rows, cBg, cPx, function()
        MPOS.drawGraph(cBg, cPx, out)
      end)
    elseif tx.sub == "TRIM" then
      local f = PRO.TRM.fmIdx or (tx.etxFmIdx or 0)
      local isActFm = (f == (tx.etxFmIdx or 0))
      local fNm = etxGetFlightModeName(f)
      local fmDisp = string.format("FM%d%s%s", f, isActFm and "*" or "", (#fNm > 0) and (" " .. string.sub(fNm, 1, 6)) or "")
      drawMenuPage(tr("tTrim"), {
        { lbl = tr("exit"),        val = "" },
        { lbl = tr("trmFm"),       val = fmDisp },
        { lbl = tr("trmStep"),     val = L10N.get(L10N.trmSteps, PRO.TRM.stepIdx) or "2" },
        { lbl = tr("trmAil"),      val = PRO.trmFormatAxisVal(1) },
        { lbl = tr("trmEle"),      val = PRO.trmFormatAxisVal(2) },
        { lbl = tr("trmRud"),      val = PRO.trmFormatAxisVal(3) },
        { lbl = tr("trmThr"),      val = PRO.trmFormatAxisVal(4) },
        { lbl = tr("trmToSubAll"), val = "ENTER" },
        { lbl = tr("trmZeroAll"),  val = tr("btnDel") }
      }, cBg, cPx, function()
        PRO.drawTrimPanel(cBg, cPx)
      end)
    end

  -- 3. HAUPTMENU MIXER (LIVE EDGETX MIXES: SOURCE, SWITCH, FLIGHT MODES, MPX, WEIGHT, OFFSET, DIFF/EXPO, SLOW, DELAY!)
  elseif tx.menu == "MIXER" then
    if tx.sub == "ROOT" then
      tx.mixList = etxListAllMixes()
      if tx.mixMoveMode and (tx.cursor < 2 or tx.cursor > (#tx.mixList + 1)) then
        tx.mixMoveMode = false
      end
      local rows = { { lbl = tr("exit"), val = "" } }
      for idx, e in ipairs(tx.mixList) do
        local mName = (e.mix.name and #e.mix.name > 0) and e.mix.name or ("L" .. (e.line + 1))
        local sLbl = etxGetSourceLabel(e.mix.source)
        local swTag = ""
        if e.mix.switch and e.mix.switch ~= 0 then
          local actMark = etxIsSwitchActive(e.mix.switch) and "*" or ""
          swTag = " " .. etxGetSwitchLabel(e.mix.switch) .. actMark
        end
        local fmTag = etxFormatFmRootTag(e.mix.flightModes)
        local cvTag = etxFormatMixCurveRootTag(e.mix)
        local wDisp = GV.formatWeight(e.mix.weight, false)
        if tx.mixMoveMode and tx.cursor == (idx + 1) then
          wDisp = "^v " .. wDisp
        end
        table.insert(rows, {
          lbl = string.format("CH%02d %-6s [%s]%s%s%s", e.ch, mName, sLbl, swTag, fmTag, cvTag),
          val = wDisp
        })
      end
      table.insert(rows, { lbl = tr("mxAdd"), val = "CH" .. tx.addMix.ch })
      table.insert(rows, { lbl = tr("mxCurveEd"), val = "CV" .. tx.selCurve })
      table.insert(rows, { lbl = tr("mxGvarsEd"), val = GV.countNonZero(tx.etxFmIdx) .. "/9" })
      table.insert(rows, { lbl = tr("mxAssist"),  val = PRO.mxaSummary() })
      table.insert(rows, { lbl = tr("mxCpgMenu"), val = "FM0..3" })
      drawMenuPage(tx.mixMoveMode and tr("mMixerMove") or tr("mMixer"), rows, cBg, cPx)
    elseif tx.sub == "CPG" then
      local f = PRO.CPG.fmIdx or 0
      local isP = (PRO.CPG.editIdx == 2)
      local cvNum = PRO.cpgCurveNum(isP, f)
      local pts = PRO.cpgRead5P(cvNum)
      local fNm = etxGetFlightModeName(f)
      local fmDisp = string.format("FM%d%s", f, (#fNm > 0) and (" " .. string.sub(fNm, 1, 6)) or "")
      drawMenuPage(tr("tCpg"), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("cpgFm"),     val = fmDisp },
        { lbl = tr("cpgPreset"), val = L10N.get(L10N.cpgPresets, PRO.CPG.preset) or "NORMAL" },
        { lbl = tr("cpgEdit"),   val = L10N.get(L10N.cpgCurves, PRO.CPG.editIdx) or "GAZ" },
        { lbl = "P1 (CV" .. cvNum .. ")", val = string.format("%+d%%", pts[1] or -100) },
        { lbl = "P2 (CV" .. cvNum .. ")", val = string.format("%+d%%", pts[2] or -50) },
        { lbl = "P3 (CV" .. cvNum .. ")", val = string.format("%+d%%", pts[3] or 0) },
        { lbl = "P4 (CV" .. cvNum .. ")", val = string.format("%+d%%", pts[4] or 50) },
        { lbl = "P5 (CV" .. cvNum .. ")", val = string.format("%+d%%", pts[5] or 100) },
        { lbl = tr("cpgGasCh"),  val = "CH" .. tostring(PRO.CPG.gasCh) },
        { lbl = tr("cpgPitCh"),  val = "CH" .. tostring(PRO.CPG.pitCh) },
        { lbl = tr("cpgApply"),  val = "ETX" }
      }, cBg, cPx, function()
        PRO.drawCpgPanel(cBg, cPx)
      end)
    elseif tx.sub == "ASSIST" then
      local rows = PRO.mxaGetRowList()
      drawMenuPage(tr("tMxAssist"), rows, cBg, cPx, function()
        PRO.drawMxaPanel(cBg, cPx, out)
      end)
    elseif tx.sub == "ADD" then
      local chO = etxGetOutput(tx.addMix.ch)
      local chNm = (chO.name and #chO.name > 0) and (" " .. chO.name) or ""
      local srcObj = MIX_SOURCES[tx.addMix.srcIdx]
      local srcLbl = srcObj and srcObj.label or "---"
      local swObj  = MIX_SWITCHES[tx.addMix.swIdx] or MIX_SWITCHES[1]
      local nmVal  = (tx.addMix.name and #tx.addMix.name > 0) and tx.addMix.name or "---"
      drawMenuPage(tr("mMixerAdd"), {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("mxTargetCh"), val = "CH" .. tx.addMix.ch .. chNm },
        { lbl = tr("mxSource"),   val = srcLbl },
        { lbl = tr("mxName"),     val = nmVal },
        { lbl = tr("mxWeight"),   val = GV.formatWeight(tx.addMix.weight, true) },
        { lbl = tr("mxMpx"),      val = L10N.get(L10N.mixMpx, tx.addMix.mpx) or "Add" },
        { lbl = tr("mxSwitch"),   val = (swObj and swObj.id ~= 0) and (swObj.label .. (etxIsSwitchActive(swObj.id) and (" [" .. tr("on") .. "]") or "")) or "---" },
        { lbl = tr("mxFModes"),   val = etxFormatFmMask(tx.addMix.fmMask, true) },
        { lbl = tr("mxCreate"),   val = "ENTER" }
      }, cBg, cPx)
    elseif tx.sub == "DETAIL" and tx.selMixEntry then
      local e = tx.selMixEntry
      local okm, mx = pcall(model.getMix, e.chIdx, e.line)
      if not okm or not mx then
        tx.sub = "ROOT"; tx.cursor = 1; return
      end
      local cTag = etxFormatMixCurve(mx)
      local sLbl = etxGetSourceLabel(mx.source)
      local swLbl = etxGetSwitchLabel(mx.switch)
      local mpxLbl = L10N.get(L10N.mixMpx, mx.multiplex or 0) or "Add"
      local mxNm = (mx.name and #mx.name > 0) and mx.name or "---"
      local isCustomCv = ((mx.curveType or 0) == 3 and math.abs(math.floor(mx.curveValue or 0)) >= 1)
      local edCvNum = isCustomCv and math.abs(math.floor(mx.curveValue or 1)) or tx.selCurve
      local edCvLbl = isCustomCv and tr("mxEditThisCv") or tr("mxCurveEd")
      local chCnt = MIXOP.channelCount(e.chIdx)
      local upVal = (e.line > 0) and string.format("L%d->L%d", e.line + 1, e.line) or ((e.chIdx > 0) and string.format("->CH%02d", e.ch - 1) or tr("mxTopLbl"))
      local dnVal = (e.line < chCnt - 1) and string.format("L%d->L%d", e.line + 1, e.line + 2) or ((e.chIdx < 15) and string.format("->CH%02d", e.ch + 1) or tr("mxEndLbl"))
      drawMenuPage(string.format("CH%02d L%d/%d [%s]", e.ch, e.line + 1, math.max(1, chCnt), sLbl), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("mxName"),    val = mxNm },
        { lbl = tr("mxSource"),  val = sLbl },
        { lbl = tr("mxWeight"),  val = GV.formatWeight(mx.weight, true) },
        { lbl = tr("mxOffset"),  val = GV.formatParam(mx.offset, 0, true, false) },
        { lbl = tr("mxMpx"),     val = mpxLbl },
        { lbl = tr("mxSwitch"),  val = (mx.switch and mx.switch ~= 0) and (swLbl .. (etxIsSwitchActive(mx.switch) and (" [" .. tr("on") .. "]") or "")) or "---" },
        { lbl = tr("mxFModes"),  val = etxFormatFmMask(mx.flightModes, true) },
        { lbl = tr("mxCurve"),   val = cTag },
        { lbl = edCvLbl,         val = "CV" .. tostring(edCvNum) },
        { lbl = tr("mxSlowUp"),  val = string.format("%.1fs", (mx.slowUp or 0) / 10.0) },
        { lbl = tr("mxSlowDn"),  val = string.format("%.1fs", (mx.slowDown or 0) / 10.0) },
        { lbl = tr("mxDelUp"),   val = string.format("%.1fs", (mx.delayUp or 0) / 10.0) },
        { lbl = tr("mxDelDn"),   val = string.format("%.1fs", (mx.delayDown or 0) / 10.0) },
        { lbl = tr("mxMoveUp"),  val = upVal },
        { lbl = tr("mxMoveDn"),  val = dnVal },
        { lbl = tr("mxDupLine"), val = tr("btnCopy") },
        { lbl = tr("mxDelLine"), val = tr("btnDel") }
      }, cBg, cPx)
    elseif tx.sub == "FM" then
      local curMask = 0
      if tx.fmReturnSub == "ADD" then
        curMask = tx.addMix.fmMask or 0
      elseif tx.fmReturnSub == "ASSIST" then
        curMask = PRO.mxaCur().fmMask or 0
      elseif tx.fmReturnSub == "GEBER_INP" then
        local a = tx.axes[tx.selAxis]
        local inpIdx = a and etxFindInputForStick(a.src) or nil
        local _, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
        curMask = (inp and inp.flightModes) or 0
      elseif tx.selMixEntry then
        local okm, mx = pcall(model.getMix, tx.selMixEntry.chIdx, tx.selMixEntry.line)
        if not okm or not mx then
          tx.sub = "ROOT"; tx.cursor = 1; return
        end
        curMask = mx.flightModes or 0
      end
      local rows = {
        { lbl = tr("exit"),    val = "" },
        { lbl = tr("mxFmAll"), val = ((curMask % 512) == 0) and tr("on") or "ENTER" }
      }
      for fm = 0, FM_MAX_COUNT - 1 do
        local isActFm = (fm == (tx.etxFmIdx or 0))
        local star = isActFm and "*" or " "
        local fmNm = etxGetFlightModeName(fm)
        local nmPart = (#fmNm > 0) and (" " .. fmNm) or ""
        local en = etxFmMaskIsActive(curMask, fm)
        table.insert(rows, {
          lbl = string.format("FM%d%s%s", fm, star, nmPart),
          val = en and tr("on") or tr("off")
        })
      end
      table.insert(rows, { lbl = tr("mxFmInv"), val = "ENTER" })
      drawMenuPage(tr("mxFmTitle"), rows, cBg, cPx)
    elseif tx.sub == "CURVE_ED" then
      local cvNum = tx.selCurve
      local yArr, cvNm, isSm = etxReadCurveData(cvNum)
      local nPts = #yArr
      local nmDisp = (#cvNm > 0) and cvNm or "---"
      local rows = {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("cvSelect"), val = "CV" .. cvNum .. ((#cvNm > 0) and (" " .. cvNm) or "") },
        { lbl = tr("cvName"),   val = nmDisp },
        { lbl = tr("cvPts"),    val = tostring(nPts) .. "P" },
        { lbl = tr("cvSmooth"), val = onOff(isSm) },
        { lbl = tr("cvPreset"), val = L10N.get(L10N.cvPresets, tx.cvPresetIdx) or "Linear" }
      }
      for p = 1, nPts do
        local xPct = math.floor(-100 + ((p - 1) / (nPts - 1)) * 200 + 0.5)
        table.insert(rows, {
          lbl = string.format("P%d (%+d%%)", p, xPct),
          val = string.format("%+d%%", yArr[p])
        })
      end
      local titleStr = string.format("CV%d (%dP)%s", cvNum, nPts, isSm and " [S]" or "")
      if #cvNm > 0 then titleStr = string.format("CV%d:%s (%dP)%s", cvNum, cvNm, nPts, isSm and " [S]" or "") end
      local actPt = (tx.cursor >= 7) and (tx.cursor - 6) or nil
      local stickNorm = nil
      if tx.cvLiveSrcId then
        local rawS = getValue(tx.cvLiveSrcId)
        if type(rawS) == "number" then stickNorm = rawS / 1024.0 end
      end
      drawMenuPage(titleStr, rows, cBg, cPx, function()
        drawCurveDiagram(yArr, stickNorm, cPx, nil, nil, false, 0, actPt)
      end)
    end

  -- 4. HAUPTMENU SERVO (LIVE EDGETX OUTPUTS + CURVES 2P/3P/5P/9P + TESTLAUF + CLAMP!)
  elseif tx.menu == "SERVO" then
    if tx.sub == "ROOT" then
      drawMenuPage(tr("mServo"), {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("svAbgl"),     val = "CH" .. tx.selServo },
        { lbl = tr("svZuord"),    val = "2/3/5/9P" },
        { lbl = tr("svTestlauf"), val = SRVOPS.testActive and tr("btnRun") or tr("off") },
        { lbl = tr("svMonG"),     val = tx.servoShowUs and "us ->" or "% ->" },
        { lbl = tr("svMonN"),     val = tx.servoShowUs and "us ->" or "% ->" },
        { lbl = tr("svFailsafe"), val = FS.summaryTag() },
        { lbl = tr("svDrvBal"),   val = PRO.drvBalSummary() }
      }, cBg, cPx)
    elseif tx.sub == "DRV_BAL" then
      local b = PRO.DRV.bal
      drawMenuPage(tr("tDrvBal"), {
        { lbl = tr("exit"),    val = "" },
        { lbl = tr("dbChL"),   val = "CH" .. tostring(b.chL) },
        { lbl = tr("dbChR"),   val = "CH" .. tostring(b.chR) },
        { lbl = tr("dbFwd"),   val = string.format("%+d%%", b.fwdBias) },
        { lbl = tr("dbRev"),   val = string.format("%+d%%", b.revBias) },
        { lbl = tr("dbDeadL"), val = tostring(b.deadL) .. "%" },
        { lbl = tr("dbDeadR"), val = tostring(b.deadR) .. "%" },
        { lbl = tr("dbBind"),  val = onOff(b.bindOut) },
        { lbl = tr("dbApply"), val = "ETX" },
        { lbl = tr("dbClear"), val = tr("btnDel") }
      }, cBg, cPx, function()
        PRO.drawDrvBalPanel(cBg, cPx, out)
      end)
    elseif tx.sub == "ZUORD" then
      local rows = { { lbl = tr("exit"), val = "" } }
      for ch = 1, 16 do
        local cvNum, ptsCount, _, o = etxGetChannelCurveInfo(ch)
        local nm = (o.name and #o.name > 0) and o.name or ("CH" .. ch)
        local cvLbl = (cvNum >= 1) and string.format("%dP (CV%d)", ptsCount, cvNum) or tr("svLin2p")
        table.insert(rows, { lbl = string.format("%2d  %s", ch, nm), val = cvLbl })
      end
      drawMenuPage(tr("tSvZuord"), rows, cBg, cPx)
    elseif tx.sub == "ABGLEICH" then
      local ch = tx.selServo
      local cvNum, ptsCount, cvY, o = etxGetChannelCurveInfo(ch)
      local nm = (o.name and #o.name > 0) and o.name or ("CH" .. ch)
      local isRev = (o.revert == 1)
      local subPct = (o.offset or 0) / 10.0
      local minPct = math.floor((o.min or -1000) / 10.0 + 0.5)
      local maxPct = math.floor((o.max or 1000) / 10.0 + 0.5)
      local rawNm = (o.name and #o.name > 0) and o.name or "---"
      local rows = {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("svCh"),     val = "CH" .. ch .. " " .. nm },
        { lbl = tr("svName"),   val = rawNm },
        { lbl = tr("svRevTrm"), val = (isRev and "REV " or "NOR ") .. string.format("%+.1f%%", subPct) },
        { lbl = tr("svMin"),    val = minPct .. "%" },
        { lbl = tr("svMax"),    val = maxPct .. "%" },
        { lbl = tr("svSym"),    val = (o.symetrical == 1) and tr("on") or tr("off") },
        { lbl = tr("svPpm"),    val = tostring(1500 + (o.ppmCenter or 0)) },
        { lbl = tr("svPts"),    val = (cvNum >= 1) and (ptsCount .. "P CV" .. cvNum) or tr("svLin2p") }
      }
      if cvY then
        for p = 1, #cvY do
          table.insert(rows, { lbl = "C" .. p .. " (CV" .. cvNum .. ")", val = math.floor(cvY[p]) .. "%" })
        end
      end
      local holdTag = SRVOPS.clampActive and string.format(" [%s %+d%%]", tr("svHoldHint"), SRVOPS.clampVal) or ""
      local actPt = (cvY and tx.cursor >= 10) and (tx.cursor - 9) or nil
      local cursorNorm = SRVOPS.clampActive and (SRVOPS.clampVal / 100.0) or ((out[ch] or 0) / 100.0)
      drawMenuPage(tr("tSvAbgl") .. ch .. ":" .. nm .. holdTag, rows, cBg, cPx, function()
        drawCurveDiagram(cvY, cursorNorm, cPx, minPct, maxPct, isRev, subPct, actPt)
        if SRVOPS.clampActive then
          lcd.drawFilledRectangle(LCD_X + 281, LCD_Y + 28, 66, 15, cPx)
          lcd.drawText(LCD_X + 314, LCD_Y + 29, tr("svHoldHint") .. string.format(" %+d", SRVOPS.clampVal), cBg + GFX.fTinyB + A_CENTER)
        end
      end)
    elseif tx.sub == "TESTLAUF" then
      local ch = SRVOPS.testChIdx + 1
      local o = etxGetOutput(ch)
      local nm = (o.name and #o.name > 0) and o.name or ("CH" .. ch)
      local chDisp = SRVOPS.testActive and ("CH" .. ch .. " " .. nm) or ("-- CH" .. ch .. " " .. nm .. " --")
      local liveOut = out[ch] or 0
      drawMenuPage(tr("tSvTest"), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("svTstCh"),   val = chDisp },
        { lbl = tr("svTstTime"), val = string.format("%.1fs", SRVOPS.testTime10 / 10.0) },
        { lbl = tr("svTstAmp"),  val = "+/-" .. tostring(SRVOPS.testAmp) .. "%" },
        { lbl = tr("svTstRun"),  val = SRVOPS.testActive and tr("btnRun") or tr("btnStop") },
        { lbl = tr("svTstLive"), val = tx.servoShowUs and string.format("%dus", PRO.chToUs(ch, o)) or string.format("%+d%%", liveOut) }
      }, cBg, cPx, function()
        local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
        lcd.drawRectangle(gx, gy, gw, gh, cPx)
        lcd.drawText(gx + math.floor(gw / 2), gy + 8, "CH" .. ch .. " " .. nm, cPx + GFX.fTinyB + A_CENTER)
        if SRVOPS.testActive then
          lcd.drawFilledRectangle(gx + 34, gy + 28, 100, 18, cPx)
          lcd.drawText(gx + math.floor(gw / 2), gy + 30, tr("btnRun") .. " " .. string.format("%.1fs", SRVOPS.testTime10 / 10.0), cBg + GFX.fTinyB + A_CENTER)
        else
          lcd.drawRectangle(gx + 34, gy + 28, 100, 18, cPx)
          lcd.drawText(gx + math.floor(gw / 2), gy + 30, tr("btnStop"), cPx + GFX.fTinyB + A_CENTER)
        end
        -- Poziomy pasek ruchu serwa (-100% .. +100%)
        local bx, by, bw, bh = gx + 12, gy + 64, gw - 24, 18
        lcd.drawRectangle(bx, by, bw, bh, cPx)
        local mid = bx + math.floor(bw / 2)
        lcd.drawLine(mid, by - 4, mid, by + bh + 3, SOLID, cPx)
        local cl = math.max(-100, math.min(100, liveOut))
        local fw = math.floor((math.abs(cl) / 100.0) * (bw / 2 - 2))
        if cl >= 0 then lcd.drawFilledRectangle(mid, by + 2, fw, bh - 4, cPx)
        else lcd.drawFilledRectangle(mid - fw, by + 2, fw, bh - 4, cPx) end
        local tstDisp = tx.servoShowUs and string.format("%+d%% (%dus)", liveOut, PRO.chToUs(ch, o)) or string.format("%+d%%", liveOut)
        lcd.drawText(gx + math.floor(gw / 2), gy + 90, tstDisp, cPx + (tx.servoShowUs and GFX.fTinyB or GFX.fSmlB) + A_CENTER)
        lcd.drawText(gx + math.floor(gw / 2), gy + 116, tr("svTstHint"), cPx + F_TINY + A_CENTER)
      end)
    end

  -- 5. HAUPTMENU TIMER (LIVE EDGETX TIMERS T1..T3 + WECKER + BETRIEBSZEIT + BLACK BOX)
  elseif tx.menu == "TIMER" then
    if tx.sub == "RACE" then
      local r = PRO.RACE
      local swDisp = ((r.swId or 0) ~= 0) and (etxGetSwitchLabel(r.swId) .. (etxIsSwitchActive(r.swId) and "*" or "")) or "---"
      drawMenuPage(tr("tRace"), {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("rcPreset"),  val = L10N.get(L10N.racePresets, r.presetIdx) or "NS" },
        { lbl = tr("rcPrep"),    val = PRO.raceFmt(r.prepSec) },
        { lbl = tr("rcRun"),     val = PRO.raceFmt(r.runSec) },
        { lbl = tr("rcSw"),      val = swDisp },
        { lbl = tr("rcAutoLog"), val = onOff(r.autoLog) },
        { lbl = tr("rcAction"),  val = PRO.raceStateLabel() },
        { lbl = tr("rcReset"),   val = tr("btnDel") }
      }, cBg, cPx, function()
        PRO.drawRacePanel(cBg, cPx)
      end)
    elseif tx.sub == "GPS_SCALE" then
      local g = PRO.OPS.gps
      local uStr = (g.dispUnit == 2) and "kt" or "km/h"
      drawMenuPage(tr("tGpsScale"), {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("gpOpen"),   val = "INFO 12" },
        { lbl = tr("gpScale"),  val = "1:" .. tostring(PRO.opsGpsScale()) },
        { lbl = tr("gpLaw"),    val = L10N.get(L10N.gpsLaws, g.law) or "Froude" },
        { lbl = tr("gpSrcU"),   val = (g.srcUnit == 2) and "kt" or "km/h" },
        { lbl = tr("gpDispU"),  val = uStr },
        { lbl = tr("gpTarget"), val = string.format("%d %s", g.targetV, uStr) },
        { lbl = tr("gpRstMax"), val = string.format("%.1f %s", g.vmaxDisp, uStr) }
      }, cBg, cPx, function()
        PRO.drawGpsPanel(cBg, cPx)
      end)
    elseif tx.sub == "LOG" then
      local rows = {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("lgAutoSave"), val = onOff(PRO.LOG.autoSave) },
        { lbl = tr("lgSaveNow"),  val = tr("btnSet") },
        { lbl = tr("lgClearAll"), val = tostring(#PRO.LOG.entries) .. "/" .. tostring(PRO.LOG.MAX) }
      }
      if #PRO.LOG.entries == 0 then
        rows[#rows + 1] = { lbl = tr("lgEmpty"), val = "---" }
      else
        for i, e in ipairs(PRO.LOG.entries) do
          rows[#rows + 1] = {
            lbl = string.format("#%02d %s", i, string.sub(e.dt or "", 1, 11)),
            val = PRO.logFmtDur(e.dur)
          }
        end
      end
      drawMenuPage(tr("tLog"), rows, cBg, cPx, function()
        PRO.drawLogPanel(cBg, cPx)
      end)
    else
      local t = tx.timers[tx.selTimer]
      drawMenuPage(tr("tTimer") .. t.name, {
        { lbl = tr("exit"),      val = "" },
        { lbl = tr("tmSel"),     val = "T" .. tx.selTimer .. " " .. t.name },
        { lbl = tr("tmVal"),     val = fmtTime(t.val) },
        { lbl = tr("tmStart"),   val = fmtTime(t.start) },
        { lbl = tr("tmMode"),    val = L10N.get(L10N.tmModes, t.mode) or tostring(t.mode) },
        { lbl = tr("tmBeep"),    val = L10N.get(L10N.tmBeeps, t.beep) or tostring(t.beep) },
        { lbl = tr("tmPers"),    val = L10N.get(L10N.tmPers, t.pers) or tostring(t.pers) },
        { lbl = tr("wkEnable"),  val = onOff(PRO.wkEn) .. (PRO.wkEn and string.format(" %02d:%02d", PRO.wkHour, PRO.wkMin) or "") },
        { lbl = tr("wkHour"),    val = string.format("%02d", PRO.wkHour) },
        { lbl = tr("wkMin"),     val = string.format("%02d", PRO.wkMin) },
        { lbl = tr("stModelTm"), val = PRO.fmtDurFull(PRO.modelSec) },
        { lbl = tr("stRadioTm"), val = PRO.fmtDurShort(PRO.radioSec) },
        { lbl = tr("tmRaceMenu"),val = PRO.raceSummaryTag() },
        { lbl = tr("tmLogMenu"), val = PRO.logSummaryTag() },
        { lbl = tr("tmGpsMenu"), val = PRO.opsGpsSummary() },
        { lbl = tr("tmGraphGo"), val = "INFO 9" }
      }, cBg, cPx)
    end

  -- 6. HAUPTMENU SPEICHER (LIVE EDGETX NAME + TEMPLATE GENERATOR)
  elseif tx.menu == "SPEICHER" then
    if tx.sub == "ROOT" then
      drawMenuPage(tr("mSpeicher"), {
        { lbl = tr("exit"),       val = "" },
        { lbl = tr("spCurName"),  val = tx.etxModelName },
        { lbl = tr("spRename"),   val = "ENTER" },
        { lbl = tr("spTplApply"), val = tostring(#tx.templates) .. tr("tplShort") },
        { lbl = tr("spModelTm"),  val = PRO.fmtDurFull(PRO.modelSec) },
        { lbl = tr("spChkMenu"),  val = PRO.chkSummaryTag() },
        { lbl = tr("spMapMenu"),  val = PRO.mapSummaryTag() },
        { lbl = tr("spAudMenu"),  val = PRO.audSummaryTag() },
        { lbl = tr("spOpsMenu"),  val = PRO.opsSummaryTag() },
        { lbl = tr("spSaveSd"),   val = "PTX16" }
      }, cBg, cPx)
    elseif tx.sub == "OPS_META" then
      local m = PRO.OPS.meta
      local rows = {
        { lbl = tr("exit"),     val = "" },
        { lbl = tr("opOpen"),   val = "INFO 13" },
        { lbl = tr("opTpl"),    val = L10N.get(L10N.opsTpls, PRO.OPS.chk.tplIdx) or "NS" },
        { lbl = tr("opPack"),   val = string.sub(m.pack or "", 1, 13) },
        { lbl = tr("opBal"),    val = string.sub(m.ballast or "", 1, 13) },
        { lbl = tr("opProp"),   val = string.sub(m.prop or "", 1, 13) },
        { lbl = tr("opMoto"),   val = PRO.fmtDurShort(m.motoSec or 0) },
        { lbl = tr("opSrv"),    val = string.format("%.1fh", (m.srvSec or 0) / 3600.0) },
        { lbl = tr("opSrvLim"), val = tostring(m.srvLimH or 10) .. " h" }
      }
      for i = 1, 6 do
        rows[#rows + 1] = { lbl = tr("opItemPref") .. tostring(i), val = string.sub(PRO.OPS.chk.items[i] or "", 1, 14) }
      end
      drawMenuPage(tr("tOpsMeta"), rows, cBg, cPx, function()
        PRO.drawOpsPanel(cBg, cPx)
      end)
    elseif tx.sub == "VORLAGEN" then
      local rows = { { lbl = tr("exit"), val = "" } }
      for _, tpl in ipairs(tx.templates) do
        local disp = (L10N.tplNames[tpl] and L10N.tplNames[tpl][tx.langIdx or 1]) or tpl
        table.insert(rows, { lbl = tr("spTplPref") .. disp, val = "ETX" })
      end
      drawMenuPage(tr("tSpTpl"), rows, cBg, cPx)
    end
  end
end

-- ============================================================================
-- EKRANY SPECJALNE: SELECT LANGUAGE, EDYTOR NAZWY EDGETX, POTWIERDZENIA
-- ============================================================================
local LANG_SELECT_ITEMS = {
  { label = "skip / spater / pomin", idx = 0 },
  { label = "Polski",                idx = 3 },
  { label = "English",               idx = 2 },
  { label = "Deutsch",               idx = 1 }
}

local function drawLangSelectScreen(cBg, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 8, "SELECT LANGUAGE", cPx + GFX.fSmlB + A_CENTER)
  lcd.drawLine(LCD_X + 24, LCD_Y + 32, LCD_X + LCD_W - 24, LCD_Y + 32, SOLID, cPx)
  for i = 1, #LANG_SELECT_ITEMS do
    local ry = LCD_Y + 38 + (i - 1) * 24
    local sel = (i == tx.langCursor)
    if sel then lcd.drawFilledRectangle(LCD_X + 64, ry - 1, LCD_W - 128, 20, cPx) end
    lcd.drawText(LCD_CX, ry + 1, LANG_SELECT_ITEMS[i].label, (sel and cBg or cPx) + GFX.fTinyB + A_CENTER)
  end
  lcd.drawLine(LCD_X + 24, LCD_Y + 139, LCD_X + LCD_W - 24, LCD_Y + 139, DOTTED, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 144, "ENTER        -        +", cPx + GFX.fTinyB + A_CENTER)
end

local function confirmLangSelection()
  local item = LANG_SELECT_ITEMS[tx.langCursor]
  if not item then return end
  tx.firstBootLang = false
  if item.idx == 0 then
    tx.langIdx = 2; tx.langSkipped = true; beepKey()
  else
    tx.langIdx = item.idx; tx.langSkipped = false; saveSystemConfig(); beepSave()
  end
  if tx.safetyBoot then PRO.openSafetyScreen(nil, nil, 1) else tx.screen = "INFO" end
end

local function drawRenameScreen(cBg, cPx)
  local titleStr = tr("renTitle")
  if tx.renameMode == "SERVO" then
    titleStr = tr("renChTitle") .. tostring(tx.renameTarget)
  elseif tx.renameMode == "MIX" and tx.selMixEntry then
    titleStr = tr("renMxTitle") .. tostring(tx.selMixEntry.ch) .. " L" .. tostring(tx.selMixEntry.line + 1)
  elseif tx.renameMode == "MIX_ADD" then
    titleStr = tr("renMxTitle") .. tostring(tx.addMix.ch)
  elseif tx.renameMode == "CURVE" then
    titleStr = tr("renCvTitle") .. tostring(tx.renameTarget)
  elseif tx.renameMode == "FM" then
    titleStr = tr("renFmTitle") .. tostring(tx.renameTarget)
  elseif tx.renameMode == "SF_TRACK" then
    titleStr = tr("renSfTitle") .. string.format("%02d", tx.renameTarget)
  elseif tx.renameMode == "FM_VOICE" then
    titleStr = tr("renFmvTitle") .. tostring(tx.renameTarget)
  elseif tx.renameMode == "MSW" then
    titleStr = tr("renMswTitle") .. string.format("%02d", tx.renameTarget)
  elseif tx.renameMode == "MSW_SC" then
    titleStr = tr("renScTitle") .. tostring(tx.renameTarget)
  elseif tx.renameMode == "OPS_PACK" then
    titleStr = tr("renOpPack")
  elseif tx.renameMode == "OPS_BAL" then
    titleStr = tr("renOpBal")
  elseif tx.renameMode == "OPS_PROP" then
    titleStr = tr("renOpProp")
  elseif tx.renameMode == "OPS_CHK" then
    titleStr = tr("renOpChk") .. tostring(tx.renameTarget)
  end
  lcd.drawText(LCD_CX, LCD_Y + 6, titleStr, cPx + GFX.fTinyB + A_CENTER)
  lcd.drawLine(LCD_X + 14, LCD_Y + 22, LCD_X + LCD_W - 14, LCD_Y + 22, SOLID, cPx)

  local maxLen = tx.renameMaxLen or 15
  local cellW = (maxLen <= 6) and 38 or ((maxLen <= 10) and 36 or ((maxLen <= 15) and 26 or 23))
  local startX = LCD_CX - math.floor((maxLen * cellW) / 2)
  local boxY = LCD_Y + 46
  for i = 1, maxLen do
    local cx = startX + (i - 1) * cellW
    local isCur = (i == tx.renamePos)
    if isCur then
      lcd.drawFilledRectangle(cx, boxY, cellW - 2, 26, cPx)
      lcd.drawText(cx + math.floor((cellW - 2) / 2), boxY + 4, tx.renameChars[i] or " ", cBg + GFX.fSmlB + A_CENTER)
    else
      lcd.drawRectangle(cx, boxY, cellW - 2, 26, cPx)
      lcd.drawText(cx + math.floor((cellW - 2) / 2), boxY + 4, tx.renameChars[i] or " ", cPx + GFX.fSmlB + A_CENTER)
    end
  end

  lcd.drawFilledRectangle(LCD_CX - 145, LCD_Y + 94, 140, 26, cPx)
  lcd.drawText(LCD_CX - 75, LCD_Y + 100, tr("renSaveBtn"), cBg + GFX.fTinyB + A_CENTER)

  lcd.drawRectangle(LCD_CX + 15, LCD_Y + 94, 100, 26, cPx)
  lcd.drawText(LCD_CX + 65, LCD_Y + 100, tr("btnCancel"), cPx + GFX.fTinyB + A_CENTER)

  lcd.drawLine(LCD_X + 14, LCD_Y + 136, LCD_X + LCD_W - 14, LCD_Y + 136, DOTTED, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 143, tr("renHint"), cPx + GFX.fTinyB + A_CENTER)
end

local function drawConfirmBox(cBg, cPx, title, line1, line2)
  lcd.drawFilledRectangle(LCD_CX - 145, LCD_Y + 16, 290, 26, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 18, title, cBg + GFX.fSmlB + A_CENTER)
  lcd.drawText(LCD_CX, LCD_Y + 64, line1, cPx + GFX.fTinyB + A_CENTER)
  lcd.drawLine(LCD_X + 20, LCD_Y + 114, LCD_X + LCD_W - 20, LCD_Y + 114, DOTTED, cPx)
  lcd.drawText(LCD_CX, LCD_Y + 124, line2, cPx + GFX.fTinyB + A_CENTER)
end

local function drawDigiOverlays(cBg, cPx)
  -- 0. Baner powiadomienia o zmianie fazy lotu (FM0..8 Voice Alert)
  if tx.screen == "INFO" and PRO.FMV.bannerTick > 0 and (getTime() - PRO.FMV.bannerTick < 150) then
    local bx, by, bw, bh = LCD_CX - 120, LCD_Y + 46, 240, 48
    local fmNm = etxGetFlightModeName(PRO.FMV.bannerFm)
    local dispNm = (#fmNm > 0) and ("FM" .. PRO.FMV.bannerFm .. " " .. fmNm) or ("FM" .. PRO.FMV.bannerFm)
    lcd.drawFilledRectangle(bx - 2, by - 2, bw + 4, bh + 4, cPx)
    lcd.drawFilledRectangle(bx, by, bw, bh, cBg)
    lcd.drawFilledRectangle(bx, by, bw, 17, cPx)
    lcd.drawText(LCD_CX, by + 1, "FLIGHT MODE [" .. PRO.FMV.bannerTag .. "]", cBg + GFX.fTinyB + A_CENTER)
    lcd.drawText(LCD_CX, by + 22, dispNm, cPx + GFX.fSmlB + A_CENTER)
  end

  -- 1. Powiekszony podglad wartosci Digi-Einsteller na ekranie INFO (jak w PROFI TX!)
  if tx.screen == "INFO" and DIGI.popupTick > 0 and (getTime() - DIGI.popupTick < 160) then
    local bx, by, bw, bh = LCD_CX - 134, LCD_Y + 38, 268, 82
    lcd.drawFilledRectangle(bx - 2, by - 2, bw + 4, bh + 4, cPx)
    lcd.drawFilledRectangle(bx, by, bw, bh, cBg)
    lcd.drawFilledRectangle(bx, by, bw, 19, cPx)
    lcd.drawText(LCD_CX, by + 2, string.format("%s%d (S%d)  %s", tr("dgKnobPref"), DIGI.popupSlot, DIGI.popupSlot, DIGI.popupTitle), cBg + GFX.fTinyB + A_CENTER)
    lcd.drawText(LCD_CX, by + 25, DIGI.popupValStr, cPx + GFX.fMidB + A_CENTER)
    -- Pasek postepu -100..+100
    local px, py, pw = bx + 16, by + 62, bw - 32
    lcd.drawRectangle(px, py, pw, 10, cPx)
    local mid = px + math.floor(pw / 2)
    lcd.drawLine(mid, py - 2, mid, py + 11, SOLID, cPx)
    local n = math.max(-100, math.min(100, DIGI.popupNorm or 0))
    local fillW = math.floor((math.abs(n) / 100.0) * (pw / 2 - 2))
    if n >= 0 then lcd.drawFilledRectangle(mid, py + 2, fillW, 6, cPx)
    else lcd.drawFilledRectangle(mid - fillW, py + 2, fillW, 6, cPx) end
  end

  -- 2. Okno przypisywania pokretla S1/S2 (Aufschalten w trakcie edycji w menu)
  if tx.screen == "MENU" and DIGI.arming and DIGI.armTarget then
    local bx, by, bw, bh = LCD_CX - 156, LCD_Y + 42, 312, 78
    lcd.drawFilledRectangle(bx - 2, by - 2, bw + 4, bh + 4, cPx)
    lcd.drawFilledRectangle(bx, by, bw, bh, cBg)
    lcd.drawFilledRectangle(bx, by, bw, 19, cPx)
    lcd.drawText(LCD_CX, by + 2, tr("dgArmTitle"), cBg + GFX.fTinyB + A_CENTER)
    lcd.drawText(LCD_CX, by + 27, DIGI.armTarget.label or "---", cPx + GFX.fSmlB + A_CENTER)
    lcd.drawLine(bx + 10, by + 54, bx + bw - 10, by + 54, DOTTED, cPx)
    lcd.drawText(LCD_CX, by + 58, tr("dgArmHint"), cPx + GFX.fTinyB + A_CENTER)
  end
end

-- ============================================================================
-- 2-RZEDOWA KLAWIATURA PROFI TX 16
-- ============================================================================
local function drawKeyboardBar()
  local isModal = (tx.screen == "LANG_SELECT" or tx.screen == "RENAME" or tx.screen == "CONFIRM_RESET" or tx.screen == "CONFIRM_TPL" or tx.screen == "CONFIRM_IMP" or tx.screen == "PIN_LOCK" or tx.screen == "SAFETY")
  local dimTxt = lcd.RGB(95, 100, 108)
  local row1 = {
    { id = "SETUP",    lbl = tr("kSetup") },
    { id = "GEBER",    lbl = tr("kGeber") },
    { id = "MIXER",    lbl = tr("kMixer") },
    { id = "SERVO",    lbl = tr("kServo") },
    { id = "TIMER",    lbl = tr("kTimer") },
    { id = "SPEICHER", lbl = tr("kSpeich") }
  }
  local w1, y1 = 76, 213
  for i, k in ipairs(row1) do
    local x1 = 6 + (i - 1) * 78
    local act = (not isModal) and (tx.menu == k.id)
    lcd.drawFilledRectangle(x1, y1, w1, 26, act and C_KEY_ACT or C_KEY_BG)
    lcd.drawRectangle(x1, y1, w1, 26, C_BEZEL)
    local tc = isModal and dimTxt or (act and C_GLOSS or C_KEY_TXT)
    lcd.drawText(x1 + math.floor(w1 / 2), y1 + 6, k.lbl, tc + GFX.fTinyB + A_CENTER)
  end

  local isLangSel = (tx.screen == "LANG_SELECT")
  local isRen = (tx.screen == "RENAME")
  local isConf = (tx.screen == "CONFIRM_RESET" or tx.screen == "CONFIRM_TPL" or tx.screen == "CONFIRM_IMP")
  local isMixMove = (not isModal) and (tx.menu == "MIXER" and tx.sub == "ROOT" and tx.mixMoveMode)
  local isAufAct  = (not isModal) and (tx.digiUnlocked or isMixMove or SRVOPS.clampActive or DIGI.arming)
  local isSafetyFail = (tx.screen == "SAFETY") and (not PRO.chkEval())
  local isRevAct  = ((not isModal) and (SRVOPS.testActive or (tx.screen == "INFO" and (tx.infoIdx == 7 or tx.infoIdx == 8) and tx.servoShowUs))) or isSafetyFail
  local row2 = {
    { id = "AUFSCH", lbl = (isRen or tx.screen == "PIN_LOCK") and tr("kCurBack") or tr("kAufsch"), w = 84,  act = isAufAct, enabled = (not isLangSel) and (not isConf) },
    { id = "REVCLR", lbl = tr("kRevClr"),                       w = 84,  act = isRevAct, enabled = not isLangSel },
    { id = "ENTER",  lbl = tr("kEnter"),                        w = 128, act = (not isModal) and (tx.editing or isMixMove), enabled = true },
    { id = "MINUS",  lbl = "-",                                 w = 80,  act = false, enabled = not isConf },
    { id = "PLUS",   lbl = "+",                                 w = 80,  act = false, enabled = not isConf }
  }
  local x2, y2 = 6, 242
  for _, k in ipairs(row2) do
    lcd.drawFilledRectangle(x2, y2, k.w, 26, k.act and C_KEY_ACT or C_KEY_BG)
    lcd.drawRectangle(x2, y2, k.w, 26, C_BEZEL)
    local tc = (not k.enabled) and dimTxt or (k.act and C_GLOSS or C_KEY_TXT)
    lcd.drawText(x2 + math.floor(k.w / 2), y2 + 6, k.lbl, tc + GFX.fTinyB + A_CENTER)
    x2 = x2 + k.w + 3
  end
end

-- ============================================================================
-- LOGIKA EDYCJI PARAMETROW (ZAPIS NA ZYWO DO EDGETX)
-- ============================================================================
local function stepValue(dir)
  -- 1. SETUP
  if tx.menu == "SETUP" then
    if tx.sub == "PHASEN" and tx.cursor == 3 then
      tx.activeGroup = ((tx.activeGroup - 1 + dir) % 3) + 1; markDirtySys()
    elseif tx.sub == "PHASEN_DETAIL" then
      local fmIdx = tx.selFm
      if tx.cursor == 2 then
        tx.selFm = (tx.selFm + dir) % FM_MAX_COUNT
      else
        local fm = etxGetFlightMode(fmIdx)
        if tx.cursor == 4 and fmIdx > 0 and #MIX_SWITCHES > 0 then
          local si = etxFindSwitchIndex(fm.switch)
          fm.switch = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
          etxSetFlightMode(fmIdx, fm)
        elseif tx.cursor == 5 then
          fm.fadeIn = math.max(0, math.min(250, (fm.fadeIn or 0) + dir))
          etxSetFlightMode(fmIdx, fm)
        elseif tx.cursor == 6 then
          fm.fadeOut = math.max(0, math.min(250, (fm.fadeOut or 0) + dir))
          etxSetFlightMode(fmIdx, fm)
        elseif tx.cursor == 7 then
          local fmv = PRO.fmvGet(fmIdx)
          fmv.mode = ((fmv.mode or 0) + dir) % 4
          if fmv.mode > 0 then PRO.FMV.en = true end
          PRO.fmvMarkDirty()
        end
      end
    elseif tx.sub == "SENSORIK" then
      if tx.cursor == 2 then tx.alarmCfg.akkuMinV = math.max(0.0, math.min(12.0, tx.alarmCfg.akkuMinV + dir * 0.1)); markDirtySys() end
      if tx.cursor == 3 then tx.alarmCfg.tempMaxC = math.max(0, math.min(150, tx.alarmCfg.tempMaxC + dir * 5)); markDirtySys() end
      if tx.cursor == 4 then tx.alarmCfg.tankMinP = math.max(0, math.min(90, tx.alarmCfg.tankMinP + dir * 5)); markDirtySys() end
      if tx.cursor == 5 then tx.alarmCfg.ecuMinLqi = math.max(0, math.min(95, tx.alarmCfg.ecuMinLqi + dir * 5)); markDirtySys() end
      if tx.cursor == 6 then tx.alarmCfg.warnMaxA = math.max(0, math.min(200, tx.alarmCfg.warnMaxA + dir * 5)); markDirtySys() end
    elseif tx.sub == "BAT_MAH" then
      if tx.cursor == 2 then PRO.BAT.en = not PRO.BAT.en; PRO.extMarkDirty()
      elseif tx.cursor == 3 then PRO.BAT.chem = ((PRO.BAT.chem - 1 + dir) % 4) + 1; PRO.BAT.detCells = 0; PRO.BAT.autoDetSec = 0; PRO.extMarkDirty()
      elseif tx.cursor == 4 then PRO.BAT.cells = ((PRO.BAT.cells or 0) + dir) % 13; if PRO.BAT.cells == 1 then PRO.BAT.cells = (dir > 0) and 2 or 0 end; PRO.extMarkDirty()
      elseif tx.cursor == 5 then PRO.BAT.sagSec = math.max(0, math.min(10, (PRO.BAT.sagSec or 3) + dir)); PRO.extMarkDirty()
      elseif tx.cursor == 6 then PRO.BAT.capMah = math.max(500, math.min(20000, PRO.BAT.capMah + dir * 100)); PRO.extMarkDirty()
      elseif tx.cursor == 7 then PRO.BAT.warnPct = math.max(50, math.min(95, PRO.BAT.warnPct + dir * 5)); PRO.extMarkDirty()
      elseif tx.cursor == 8 then PRO.BAT.srcMode = ((PRO.BAT.srcMode - 1 + dir) % 3) + 1; PRO.extMarkDirty() end
    elseif tx.sub == "VARIO" then
      if tx.cursor == 2 then PRO.varioEn = not PRO.varioEn; PRO.markVarioDirty()
      elseif tx.cursor == 3 and #MIX_SWITCHES > 0 then
        local si = etxFindSwitchIndex(PRO.varioSwId)
        PRO.varioSwId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
        PRO.markVarioDirty()
      elseif tx.cursor == 4 then PRO.varioSink10 = math.max(-20, math.min(0, PRO.varioSink10 + dir)); PRO.markVarioDirty()
      elseif tx.cursor == 5 then PRO.varioDead10 = math.max(0, math.min(10, PRO.varioDead10 + dir)); PRO.markVarioDirty()
      elseif tx.cursor == 6 then PRO.varioTone = not PRO.varioTone; PRO.markVarioDirty()
      elseif tx.cursor == 7 then
        local ri = 1
        for i, rv in ipairs(PRO.RASTERS) do if rv == PRO.varioRaster then ri = i; break end end
        PRO.varioRaster = PRO.RASTERS[((ri - 1 + dir) % #PRO.RASTERS) + 1]
        PRO.varioLastStep = nil; PRO.markVarioDirty()
      end
    elseif tx.sub == "MAGIC_DETAIL" then
      local idx = tx.selMagic
      local ls = etxGetLogicalSwitch(idx)
      local meta, fIdx = etxGetLsFuncMeta(ls.func)
      if tx.cursor == 2 and #LS_FUNCS > 0 then
        local nxtIdx = ((fIdx - 1 + dir) % #LS_FUNCS) + 1
        local nxtMeta = LS_FUNCS[nxtIdx]
        ls.func = nxtMeta.id
        if nxtMeta.kind == "none" then
          ls.v1 = 0; ls.v2 = 0; ls["and"] = 0; ls.delay = 0; ls.duration = 0
        elseif nxtMeta.kind ~= meta.kind then
          if nxtMeta.kind == "sw_sw" then
            ls.v1 = (MIX_SWITCHES[2] and MIX_SWITCHES[2].id) or 0
            ls.v2 = 0
          elseif nxtMeta.kind == "src_val" then
            local dObj = LS_SOURCES[1]
            ls.v1 = dObj and dObj.id or 0
            ls.v2 = dObj and dObj.defV2 or 0
          elseif nxtMeta.kind == "src_src" then
            ls.v1 = (LS_SOURCES[1] and LS_SOURCES[1].id) or 0
            ls.v2 = (LS_SOURCES[2] and LS_SOURCES[2].id) or ls.v1
          elseif nxtMeta.kind == "timer" then
            ls.v1 = 10; ls.v2 = 10
          end
        end
        etxSetLogicalSwitch(idx, ls)
      elseif meta.kind ~= "none" then
        if tx.cursor == 3 then
          if meta.kind == "sw_sw" and #MIX_SWITCHES > 0 then
            local si = etxFindSwitchIndex(ls.v1)
            ls.v1 = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
          elseif (meta.kind == "src_val" or meta.kind == "src_src") and #LS_SOURCES > 0 then
            local oldObj, ci = etxFindLsSourceObj(ls.v1)
            local ni = (ci == 0) and ((dir >= 0) and 1 or #LS_SOURCES) or (((ci - 1 + dir) % #LS_SOURCES) + 1)
            local newObj = LS_SOURCES[ni]
            ls.v1 = newObj.id
            -- Przy zmianie typu zrodla lub jednostki telemetrii ustaw sensowny prog poczatkowy V2
            if meta.kind == "src_val" then
              local changedType = (not oldObj) or (oldObj.isTelem ~= newObj.isTelem) or (newObj.isTelem and oldObj.unit ~= newObj.unit)
              if changedType then
                ls.v2 = newObj.defV2 or 0
              else
                ls.v2 = math.max(newObj.minV, math.min(newObj.maxV, math.floor(ls.v2 or 0)))
              end
            end
          elseif meta.kind == "timer" then
            ls.v1 = math.max(1, math.min(250, (ls.v1 or 10) + dir * 5))
          else
            ls.v1 = (ls.v1 or 0) + dir
          end
          etxSetLogicalSwitch(idx, ls)
        elseif tx.cursor == 4 then
          if meta.kind == "sw_sw" and #MIX_SWITCHES > 0 then
            local si = etxFindSwitchIndex(ls.v2)
            ls.v2 = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
          elseif meta.kind == "src_val" then
            local srcObj = etxFindLsSourceObj(ls.v1)
            local stp  = (srcObj and srcObj.step) or 5
            local minV = (srcObj and srcObj.minV) or -100
            local maxV = (srcObj and srcObj.maxV) or 100
            ls.v2 = math.max(minV, math.min(maxV, math.floor(ls.v2 or 0) + dir * stp))
          elseif meta.kind == "src_src" and #LS_SOURCES > 0 then
            local _, ci = etxFindLsSourceObj(ls.v2)
            local ni = (ci == 0) and ((dir >= 0) and 1 or #LS_SOURCES) or (((ci - 1 + dir) % #LS_SOURCES) + 1)
            ls.v2 = LS_SOURCES[ni].id
          elseif meta.kind == "timer" then
            ls.v2 = math.max(1, math.min(250, (ls.v2 or 10) + dir * 5))
          else
            ls.v2 = (ls.v2 or 0) + dir
          end
          etxSetLogicalSwitch(idx, ls)
        elseif tx.cursor == 5 and #MIX_SWITCHES > 0 then
          local si = etxFindSwitchIndex(ls["and"])
          ls["and"] = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
          etxSetLogicalSwitch(idx, ls)
        elseif tx.cursor == 6 then
          ls.duration = math.max(0, math.min(250, (ls.duration or 0) + dir * 2))
          etxSetLogicalSwitch(idx, ls)
        elseif tx.cursor == 7 then
          ls.delay = math.max(0, math.min(250, (ls.delay or 0) + dir * 2))
          etxSetLogicalSwitch(idx, ls)
        end
      end
    elseif tx.sub == "SF_DETAIL" then
      local idx = tx.selSf
      local cf = SF.get(idx)
      local meta, fIdx = SF.getFuncMeta(cf.func)
      if tx.cursor == 2 and #SF.SWITCHES > 0 then
        local si = SF.findSwitchIndex(cf.switch)
        local nxtSw = SF.SWITCHES[((si - 1 + dir) % #SF.SWITCHES) + 1].id
        local wasEmpty = ((cf.switch or 0) == 0)
        cf.switch = nxtSw
        if wasEmpty and nxtSw ~= 0 and meta.kind == "override" and (cf.active or 0) == 0 and (cf.value or 0) == 0 then
          SF.initDefaultsForKind(cf, "override")
        end
        SF.set(idx, cf)
      elseif tx.cursor == 3 and #SF.FUNCS > 0 then
        local nxtIdx = (fIdx == 0) and 1 or (((fIdx - 1 + dir) % #SF.FUNCS) + 1)
        local nxtMeta = SF.FUNCS[nxtIdx]
        cf.func = nxtMeta.id
        if nxtMeta.kind ~= meta.kind then
          SF.initDefaultsForKind(cf, nxtMeta.kind)
        end
        SF.set(idx, cf)
      elseif meta.kind == "override" then
        if tx.cursor == 4 then
          cf.param = ((math.floor(cf.param or 0) + dir) % 16)
          SF.set(idx, cf)
        elseif tx.cursor == 5 then
          cf.value = math.max(-100, math.min(100, math.floor(cf.value or 0) + dir * 5))
          SF.set(idx, cf)
        elseif tx.cursor == 6 then
          cf.active = ((cf.active or 0) == 0) and 1 or 0
          SF.set(idx, cf)
        end
      elseif meta.kind == "track" then
        if tx.cursor == 5 then
          cf.active = SF.stepRepeat(cf.active, dir)
          SF.set(idx, cf)
        end
      elseif meta.kind == "value" then
        if tx.cursor == 4 and #SF.VAL_SOURCES > 0 then
          local _, ci = SF.findValSource(cf.value)
          local ni = (ci == 0) and ((dir >= 0) and 1 or #SF.VAL_SOURCES) or (((ci - 1 + dir) % #SF.VAL_SOURCES) + 1)
          cf.value = SF.VAL_SOURCES[ni].id
          SF.set(idx, cf)
        elseif tx.cursor == 5 then
          cf.active = SF.stepRepeat(cf.active, dir)
          SF.set(idx, cf)
        end
      elseif meta.kind == "sound" then
        if tx.cursor == 4 then
          cf.value = ((math.floor(cf.value or 0) + dir) % 16)
          SF.set(idx, cf)
        elseif tx.cursor == 5 then
          cf.active = SF.stepRepeat(cf.active, dir)
          SF.set(idx, cf)
        end
      elseif meta.kind == "reset" then
        if tx.cursor == 4 then
          cf.value = ((math.floor(cf.value or 0) + dir) % 5)
          SF.set(idx, cf)
        elseif tx.cursor == 5 then
          cf.active = ((cf.active or 0) == 0) and 1 or 0
          SF.set(idx, cf)
        end
      elseif meta.kind == "haptic" then
        if tx.cursor == 4 then
          cf.value = ((math.floor(cf.value or 0) + dir) % 4)
          SF.set(idx, cf)
        elseif tx.cursor == 5 then
          cf.active = SF.stepRepeat(cf.active, dir)
          SF.set(idx, cf)
        end
      end
    elseif tx.sub == "GV" then
      if tx.cursor == 2 then
        tx.gvFmIdx = ((tx.gvFmIdx or 0) + dir) % FM_MAX_COUNT
      end
    elseif tx.sub == "GV_DETAIL" then
      if tx.cursor == 2 then
        tx.selGv = ((tx.selGv - 1 + dir) % GV.MAX) + 1
      elseif tx.cursor == 3 then
        tx.gvStepIdx = ((tx.gvStepIdx - 1 + dir) % #GV.STEPS) + 1
      elseif tx.cursor >= 4 and tx.cursor <= 12 then
        local f = tx.cursor - 4
        local stp = GV.STEPS[tx.gvStepIdx] or 5
        local eff = GV.getEffective(tx.selGv, f)
        local newVal = math.max(-1024, math.min(1024, eff + dir * stp))
        GV.set(tx.selGv, f, newVal)
      end
    elseif tx.sub == "FS" then
      if tx.cursor == 2 then
        tx.fsModIdx = ((tx.fsModIdx or 0) + dir) % 2
      elseif tx.cursor == 3 then
        local mIdx = tx.fsModIdx or 0
        local nxtMode = (FS.getMode(mIdx) + dir) % 5
        FS.setMode(mIdx, nxtMode)
      elseif tx.cursor >= 8 and tx.cursor <= 23 then
        local ch = tx.cursor - 7
        local curV = FS.getChannel(ch)
        FS.setChannel(ch, FS.stepChannel(curV, dir))
      end
    elseif tx.sub == "DIGI" then
      local s = DIGI.slots[DIGI.selSlot]
      if tx.cursor == 2 then
        DIGI.selSlot = (DIGI.selSlot == 1) and 2 or 1
      elseif tx.cursor == 3 then
        local ki = 1
        for i, kn in ipairs(DIGI.KINDS) do if kn == s.kind then ki = i; break end end
        local nKind = DIGI.KINDS[((ki - 1 + dir) % #DIGI.KINDS) + 1]
        s.kind = nKind; s.fld = 1
        if nKind == "GV" then s.id = 1; s.sub = 0; s.step = 1
        elseif nKind == "GEBER" then s.id = 1; s.sub = 0; s.step = 2
        elseif nKind == "MIX" then
          local ml = etxListAllMixes()
          if ml[1] then s.id = ml[1].chIdx; s.sub = ml[1].line else s.id = 0; s.sub = 0 end
          s.step = 2
        elseif nKind == "SERVO" then s.id = 1; s.sub = 0; s.step = 1
        else s.id = 1; s.sub = 0; s.step = 1 end
        DIGI.markDirty()
      elseif s.kind ~= "NONE" then
        if tx.cursor == 4 then
          if s.kind == "GV" then
            s.id = ((s.id - 1 + dir) % GV.MAX) + 1
          elseif s.kind == "GEBER" then
            s.id = ((s.id - 1 + dir) % #tx.axes) + 1
          elseif s.kind == "MIX" then
            local ml = etxListAllMixes()
            if #ml > 0 then
              local ci = MIXOP.findListIndex(ml, s.id, s.sub)
              local ni = (ci == 0) and 1 or (((ci - 1 + dir) % #ml) + 1)
              s.id = ml[ni].chIdx; s.sub = ml[ni].line
            end
          elseif s.kind == "SERVO" then
            s.id = ((s.id - 1 + dir) % 16) + 1
          end
          DIGI.markDirty()
        elseif tx.cursor == 5 then
          if s.kind == "GEBER" then
            s.fld = ((s.fld - 1 + dir) % 3) + 1
          elseif s.kind == "MIX" then
            s.fld = ((s.fld - 1 + dir) % 2) + 1
          elseif s.kind == "SERVO" then
            s.fld = ((s.fld - 1 + dir) % 3) + 1
          end
          DIGI.markDirty()
        elseif tx.cursor == 6 then
          local si = 1
          for i, sv in ipairs(DIGI.STEPS) do if sv == s.step then si = i; break end end
          s.step = DIGI.STEPS[((si - 1 + dir) % #DIGI.STEPS) + 1]
          DIGI.markDirty()
        end
      end
    elseif tx.sub == "SENDER" then
      if tx.cursor == 2 then tx.contrast = math.max(-8, math.min(8, tx.contrast + dir)); markDirtySys() end
      if tx.cursor == 3 then tx.trimGrafik = (tx.trimGrafik + dir) % 6; markDirtySys() end
      if tx.cursor == 4 then tx.hdMenuRows = (tx.hdMenuRows == 8) and 6 or 8; markDirtySys() end
      if tx.cursor == 5 then tx.hdSensPerPage = (tx.hdSensPerPage == 6) and 4 or 6; markDirtySys() end
      if tx.cursor == 6 then
        tx.hdFontCompact = not tx.hdFontCompact
        GFX.compact = tx.hdFontCompact
        GFX.setViewport(GFX.ox, GFX.oy, GFX.w, GFX.h)
        markDirtySys()
      end
      if tx.cursor == 7 then tx.showStart = not tx.showStart; markDirtySys() end
      if tx.cursor == 8 then tx.safetyBoot = not tx.safetyBoot; markDirtySys() end
      if tx.cursor == 9 then PRO.pinEn = not PRO.pinEn; markDirtySys() end
    elseif tx.sub == "SAFETY_CFG" then
      if tx.cursor == 2 then tx.safetyBoot = not tx.safetyBoot; markDirtySys()
      elseif tx.cursor == 3 then PRO.CHK.thrMode = ((PRO.CHK.thrMode or 0) + dir) % 3; PRO.chkMarkDirty()
      elseif tx.cursor == 4 then PRO.CHK.autoPass = not PRO.CHK.autoPass; PRO.chkMarkDirty()
      elseif tx.cursor >= 5 and tx.cursor <= 8 and #MIX_SWITCHES > 0 then
        local sl = tx.cursor - 4
        local si = etxFindSwitchIndex(PRO.CHK.sw[sl])
        PRO.CHK.sw[sl] = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
        PRO.chkMarkDirty()
      end
    elseif tx.sub == "MAPA" and tx.cursor == 2 then
      PRO.MAP.filterIdx = ((PRO.MAP.filterIdx - 1 + dir) % 4) + 1
    elseif tx.sub == "TRAINER" then
      if tx.cursor == 2 and #MIX_SWITCHES > 0 then
        local si = etxFindSwitchIndex(PRO.TRN.swId)
        PRO.TRN.swId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
        PRO.trnMarkDirty()
      elseif tx.cursor == 3 then
        PRO.TRN.mapIdx = ((PRO.TRN.mapIdx - 1 + dir) % #PRO.TRN.MAPS) + 1
        PRO.trnMarkDirty()
      elseif tx.cursor >= 4 and tx.cursor <= 7 then
        local ax = tx.cursor - 3
        PRO.TRN.en[ax] = not PRO.TRN.en[ax]
        PRO.trnMarkDirty()
      elseif tx.cursor == 8 then
        PRO.TRN.weight = math.max(30, math.min(100, PRO.TRN.weight + dir * 5))
        PRO.trnMarkDirty()
      elseif tx.cursor == 9 then
        PRO.TRN.ovrIdx = ((PRO.TRN.ovrIdx - 1 + dir) % #PRO.TRN.OVRS) + 1
        PRO.trnMarkDirty()
      end
    elseif tx.sub == "BENUTZER" and tx.cursor == 2 then
      tx.langIdx = ((tx.langIdx - 1 + dir) % #LANGS) + 1
      tx.langSkipped = false; markDirtySys()
    end

  -- 2. GEBER (REAL EDGETX INPUTS: MULTI-LINE D/R, EXPO, OFFSET, SW, FM0..8 + MSW)
  elseif tx.menu == "GEBER" and tx.sub == "DETAIL" then
    local a = tx.axes[tx.selAxis]
    local inpIdx = etxFindInputForStick(a.src)
    local cnt = inpIdx and PRO.inpGetCount(inpIdx) or 0
    local ln, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
    if inpIdx and inp then
      if tx.cursor == 2 and cnt > 1 then
        tx.selInpLine = ((ln + dir) % cnt)
      elseif tx.cursor == 4 then
        inp.weight = GV.stepParam(inp.weight, dir, 100, 5, 10, 100, false)
        etxSaveInput(inpIdx, inp, ln)
      elseif tx.cursor == 5 then
        local curExp = (inp.curveType == 1) and (inp.curveValue or 0) or 0
        inp.curveType = 1
        inp.curveValue = GV.stepParam(curExp, dir, 0, 5, -100, 100, true)
        etxSaveInput(inpIdx, inp, ln)
      elseif tx.cursor == 6 then
        inp.offset = GV.stepParam(inp.offset, dir, 0, 2, -100, 100, false)
        etxSaveInput(inpIdx, inp, ln)
      elseif tx.cursor == 7 and #MIX_SWITCHES > 0 then
        local si = etxFindSwitchIndex(inp.switch)
        inp.switch = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
        etxSaveInput(inpIdx, inp, ln)
      end
    end
  elseif tx.menu == "GEBER" and tx.sub == "MSW" then
    local fi = math.max(1, math.min(PRO.MSW.count, PRO.MSW.selCfg or 1))
    local it = PRO.MSW.items[fi]
    if tx.cursor == 3 then
      PRO.MSW.count = (PRO.MSW.count == 8) and 16 or 8
      if PRO.MSW.selCfg > PRO.MSW.count then PRO.MSW.selCfg = PRO.MSW.count end
      PRO.mswMarkDirty()
    elseif tx.cursor == 4 then
      PRO.MSW.outMode = ((PRO.MSW.outMode - 1 + dir) % 3) + 1
      PRO.mswSyncAllOutputs(); PRO.mswMarkDirty()
    elseif tx.cursor == 5 then
      PRO.MSW.codedCh = ((PRO.MSW.codedCh - 1 + dir) % 16) + 1
      PRO.mswSyncAllOutputs(); PRO.mswMarkDirty()
    elseif tx.cursor == 6 then
      PRO.MSW.pulse10 = math.max(3, math.min(50, PRO.MSW.pulse10 + dir))
      PRO.mswMarkDirty()
    elseif tx.cursor == 7 then
      PRO.MSW.selCfg = ((fi - 1 + dir) % PRO.MSW.count) + 1
    elseif tx.cursor == 9 and it then
      it.mode = (it.mode == 1) and 0 or 1
      it.momEnd = 0
      PRO.mswMarkDirty()
    elseif tx.cursor == 10 and it then
      it.ch = (it.ch + dir) % 17
      PRO.mswSyncChannel(fi); PRO.mswMarkDirty()
    elseif tx.cursor == 11 and it and #MIX_SWITCHES > 0 then
      local si = etxFindSwitchIndex(it.swId)
      it.swId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
      it.swPrev = (it.swId ~= 0) and etxIsSwitchActive(it.swId) or false
      PRO.mswMarkDirty()
    elseif tx.cursor == 12 and it then
      it.grp = ((it.grp or 0) + dir) % 5
      PRO.mswMarkDirty()
    elseif tx.cursor == 13 and it then
      it.slow10 = math.max(0, math.min(60, (it.slow10 or 0) + dir * 2))
      PRO.mswSyncChannel(fi); PRO.mswMarkDirty()
    elseif tx.cursor == 18 then
      PRO.MSW.selScene = ((PRO.MSW.selScene - 1 + dir) % 6) + 1
    elseif tx.cursor == 20 then
      local sc = PRO.MSW.scenes[PRO.MSW.selScene]
      sc.step10 = math.max(0, math.min(20, (sc.step10 or 0) + dir)); PRO.mswMarkDirty()
    elseif tx.cursor == 21 and #MIX_SWITCHES > 0 then
      local sc = PRO.MSW.scenes[PRO.MSW.selScene]
      local si = etxFindSwitchIndex(sc.swId)
      sc.swId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
      sc.swPrev = (sc.swId ~= 0) and etxIsSwitchActive(sc.swId) or false
      PRO.mswMarkDirty()
    elseif tx.cursor == 24 then
      PRO.MSW.sig.targetIdx = ((PRO.MSW.sig.targetIdx - 1 + dir) % PRO.MSW.count) + 1; PRO.mswMarkDirty()
    elseif tx.cursor == 25 then
      PRO.MSW.sig.dot10 = math.max(1, math.min(5, (PRO.MSW.sig.dot10 or 2) + dir)); PRO.mswMarkDirty()
    end
  elseif tx.menu == "GEBER" and tx.sub == "DRV_LIM" then
    local l = PRO.DRV.lim
    if tx.cursor == 2 then l.en = not l.en; PRO.drvMarkDirty()
    elseif tx.cursor == 3 then l.ch = ((l.ch - 1 + dir) % 16) + 1; PRO.drvMarkDirty()
    elseif tx.cursor == 4 then l.potIdx = ((l.potIdx or 0) + dir) % 5; PRO.drvMarkDirty()
    elseif tx.cursor == 5 then
      l.limPct = math.max(30, math.min(100, l.limPct + dir * 5))
      GV.set(8, 0, l.limPct); l.lastGvSent = l.limPct; PRO.drvMarkDirty()
    elseif tx.cursor == 6 and #MIX_SWITCHES > 0 then
      local si = etxFindSwitchIndex(l.cruSwId)
      l.cruSwId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
      l.cruSwPrev = (l.cruSwId ~= 0) and etxIsSwitchActive(l.cruSwId) or false
      PRO.drvMarkDirty()
    end
  elseif tx.menu == "GEBER" and tx.sub == "GAS" then
    if tx.cursor == 2 then
      GAS.chIdx = (GAS.chIdx + dir) % 16
      local _, cf = GAS.findOverrideSlot(GAS.chIdx)
      if cf then GAS.cntrMode = (math.abs(math.floor(cf.value or -100)) < 25) end
    elseif tx.cursor == 3 and #MIX_SWITCHES > 0 then
      local curSw = GAS.getNotAusInfo()
      local si = etxFindSwitchIndex(curSw)
      local nxtSw = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
      GAS.setNotAus(nxtSw, GAS.cntrMode)
    elseif tx.cursor == 4 then
      GAS.cntrMode = not GAS.cntrMode
      local curSw = GAS.getNotAusInfo()
      if curSw ~= 0 then GAS.setNotAus(curSw, GAS.cntrMode) end
    elseif tx.cursor == 5 then
      GAS.setHochlauf(GAS.getHochlauf() + dir * 2)
    end
  elseif tx.menu == "GEBER" and tx.sub == "SEQ" then
    local rows = SEQ.getRowList()
    local r = rows[tx.cursor]
    if r then
      local k = r.key
      if k == "type" then SEQ.typeIdx = ((SEQ.typeIdx - 1 + dir) % #SEQ.TYPES) + 1; SEQ.markDirty()
      elseif k == "sw" and #MIX_SWITCHES > 0 then
        local si = etxFindSwitchIndex(SEQ.swId)
        SEQ.swId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
        SEQ.markDirty()
      elseif k == "mainCh" then SEQ.mainCh = ((SEQ.mainCh - 1 + dir) % 16) + 1; SEQ.markDirty()
      elseif k == "doorCh" then SEQ.doorCh = (SEQ.doorCh + dir) % 17; SEQ.markDirty()
      elseif k == "doorClose" then SEQ.doorClose = not SEQ.doorClose; SEQ.markDirty()
      elseif k == "thrCh" then SEQ.thrCh = ((SEQ.thrCh - 1 + dir) % 16) + 1; SEQ.markDirty()
      elseif k == "extDel" then SEQ.extDelay = math.max(0, math.min(120, SEQ.extDelay + dir * 5)); SEQ.markDirty()
      elseif k == "extRun" then SEQ.extRun = math.max(0, math.min(120, SEQ.extRun + dir * 5)); SEQ.markDirty()
      elseif k == "retDel" then SEQ.retDelay = math.max(0, math.min(120, SEQ.retDelay + dir * 5)); SEQ.markDirty()
      elseif k == "retRun" then SEQ.retRun = math.max(0, math.min(120, SEQ.retRun + dir * 5)); SEQ.markDirty()
      elseif k == "doorRun" then SEQ.doorRun = math.max(0, math.min(120, SEQ.doorRun + dir * 5)); SEQ.markDirty()
      elseif k == "motSpin" then SEQ.motSpin = math.max(0, math.min(120, SEQ.motSpin + dir * 5)); SEQ.markDirty()
      elseif k == "motFree" then SEQ.motFree = math.max(0, math.min(120, SEQ.motFree + dir * 5)); SEQ.markDirty()
      end
    end
  elseif tx.menu == "GEBER" and tx.sub == "MPOS" then
    local rows = MPOS.getRowList()
    local r = rows[tx.cursor]
    if r then
      local k = r.key
      if k == "ch" then MPOS.ch = ((MPOS.ch - 1 + dir) % 16) + 1; MPOS.markDirty()
      elseif k == "mode" then
        MPOS.modeIdx = ((MPOS.modeIdx - 1 + dir) % #MPOS.MODES) + 1
        MPOS.clampCount(); MPOS.markDirty()
      elseif k == "sw1" then MPOS.sw1Idx = ((MPOS.sw1Idx - 1 + dir) % #MPOS.SW_NAMES) + 1; MPOS.markDirty()
      elseif k == "sw2" then MPOS.sw2Idx = ((MPOS.sw2Idx - 1 + dir) % #MPOS.SW_NAMES) + 1; MPOS.markDirty()
      elseif k == "cv" then MPOS.cvNum = ((MPOS.cvNum - 1 + dir) % MIX_CV_MAX) + 1; MPOS.markDirty()
      elseif k == "count" then
        if MPOS.modeIdx == 1 then MPOS.count = (MPOS.count == 2) and 3 or 2
        elseif MPOS.modeIdx == 3 then MPOS.count = ((MPOS.count - 4 + dir) % 6) + 4 end
        MPOS.markDirty()
      elseif k == "slow" then MPOS.slow10 = math.max(0, math.min(120, MPOS.slow10 + dir * 5)); MPOS.markDirty()
      elseif k == "pos" and r.idx then
        MPOS.pos[r.idx] = math.max(-100, math.min(100, (MPOS.pos[r.idx] or 0) + dir * 5))
        MPOS.markDirty()
      end
    end
  elseif tx.menu == "GEBER" and tx.sub == "TRIM" then
    if tx.cursor == 2 then
      PRO.TRM.fmIdx = ((PRO.TRM.fmIdx or 0) + dir) % FM_MAX_COUNT
    elseif tx.cursor == 3 then
      PRO.TRM.stepIdx = ((PRO.TRM.stepIdx - 1 + dir) % 4) + 1
      markDirtySys()
    elseif tx.cursor >= 4 and tx.cursor <= 7 then
      PRO.trmStepAxis(tx.cursor - 3, dir)
    end

  -- 3. MIXER (REAL EDGETX MIXES: ADD & DETAIL WITH NAME / SOURCE / SWITCH / MPX)
  elseif tx.menu == "MIXER" and tx.sub == "ASSIST" then
    local rows = PRO.mxaGetRowList()
    local r = rows[tx.cursor]
    if r then
      local m = PRO.MXA
      local c = PRO.mxaCur()
      local k = r.key
      if k == "type" then PRO.mxaSetType(((m.typeIdx - 1 + dir) % #m.TYPES) + 1)
      elseif k == "src" then c.srcIdx = ((c.srcIdx - 1 + dir) % #m.BF_SRCS) + 1; PRO.mxaMarkDirty()
      elseif k == "chA" or k == "dfChA" then c.chA = ((c.chA - 1 + dir) % 16) + 1; PRO.mxaMarkDirty()
      elseif k == "chB" or k == "dfChB" then c.chB = ((c.chB - 1 + dir) % 16) + 1; PRO.mxaMarkDirty()
      elseif k == "chC" then c.chC = ((c.chC - 1 + dir) % 16) + 1; PRO.mxaMarkDirty()
      elseif k == "chD" then c.chD = ((c.chD - 1 + dir) % 16) + 1; PRO.mxaMarkDirty()
      elseif k == "chComp" then c.chComp = (c.chComp + dir) % 17; PRO.mxaMarkDirty()
      elseif k == "w1" then c.w1 = math.max(-100, math.min(100, c.w1 + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "w2" then c.w2 = math.max(-100, math.min(100, c.w2 + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "compW" then c.compW = math.max(-50, math.min(50, c.compW + dir * 2)); PRO.mxaMarkDirty()
      elseif k == "dfW" then c.w1 = GV.stepWeight(c.w1, dir); PRO.mxaMarkDirty()
      elseif k == "dfDiff" then c.w2 = GV.stepParam(c.w2, dir, 0, 5, -100, 100, true); PRO.mxaMarkDirty()
      elseif k == "dfPol" then c.mir = not c.mir; PRO.mxaMarkDirty()
      elseif k == "clMode" then c.mode = ((c.mode or 1) == 1) and 2 or 1; PRO.mxaMarkDirty()
      elseif k == "clCopyOut" then c.copyOut = not c.copyOut; PRO.mxaMarkDirty()
      elseif k == "ztAxis" then c.steerIdx = ((c.steerIdx or 1) == 1) and 2 or 1; PRO.mxaMarkDirty()
      elseif k == "ztW1" then c.w1 = math.max(20, math.min(100, c.w1 + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "ztW2" then c.w2 = math.max(10, math.min(100, c.w2 + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "ztRevB" then c.revB = not c.revB; PRO.mxaMarkDirty()
      elseif k == "swSrc" then c.srcIdx = (((c.srcIdx or 1) - 1 + dir) % #m.SW_SRCS) + 1; PRO.mxaMarkDirty()
      elseif k == "swTrim" then c.trimIdx = (((c.trimIdx or 1) - 1 + dir) % #m.SW_TRIMS) + 1; PRO.mxaMarkDirty()
      elseif k == "swW1" then c.w1 = math.max(50, math.min(100, c.w1 + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "swW2" then c.w2 = math.max(0, math.min(50, c.w2 + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "swMode" then c.sailMode = (((c.sailMode or 1) - 1 + dir) % 3) + 1; PRO.mxaMarkDirty()
      elseif k == "swP1" then c.cPos = c.cPos or {-85,-25,35,90}; c.cPos[1] = math.max(-100, math.min(100, c.cPos[1] + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "swP2" then c.cPos = c.cPos or {-85,-25,35,90}; c.cPos[2] = math.max(-100, math.min(100, c.cPos[2] + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "swP3" then c.cPos = c.cPos or {-85,-25,35,90}; c.cPos[3] = math.max(-100, math.min(100, c.cPos[3] + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "swP4" then c.cPos = c.cPos or {-85,-25,35,90}; c.cPos[4] = math.max(-100, math.min(100, c.cPos[4] + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "swJib" then PRO.sailStepJib(dir * 2)
      elseif k == "swGust" then c.gustW = math.max(0, math.min(40, (c.gustW or 0) + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "swGRet" then c.gustRet10 = math.max(0, math.min(30, (c.gustRet10 or 15) + dir * 2)); PRO.mxaMarkDirty()
      elseif k == "btAxis" then c.steerIdx = (((c.steerIdx or 1) - 1 + dir) % #m.BT_AXES) + 1; PRO.mxaMarkDirty()
      elseif k == "btCut" then c.thrCut = math.max(0, math.min(60, (c.thrCut or 20) + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "trSrcA" then c.srcA = (((c.srcA or 1) - 1 + dir) % #m.TR_SRCS) + 1; PRO.mxaMarkDirty()
      elseif k == "trSrcB" then c.srcB = (((c.srcB or 7) - 1 + dir) % #m.TR_SRCS) + 1; PRO.mxaMarkDirty()
      elseif k == "trW2" then c.w2 = math.max(20, math.min(100, c.w2 + dir * 5)); PRO.mxaMarkDirty()
      elseif k == "trSlow" then c.slow10 = math.max(0, math.min(60, (c.slow10 or 15) + dir * 2)); PRO.mxaMarkDirty()
      elseif (k == "sw" or k == "dfSw") and #MIX_SWITCHES > 0 then
        local si = etxFindSwitchIndex(c.swId)
        c.swId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
        PRO.mxaMarkDirty()
      end
    end
  elseif tx.menu == "MIXER" and tx.sub == "CPG" then
    local f = PRO.CPG.fmIdx or 0
    local isP = (PRO.CPG.editIdx == 2)
    local cvNum = PRO.cpgCurveNum(isP, f)
    if tx.cursor == 2 then PRO.CPG.fmIdx = (f + dir) % 4
    elseif tx.cursor == 3 then PRO.cpgApplyPreset(((PRO.CPG.preset - 1 + dir) % 4) + 1)
    elseif tx.cursor == 4 then PRO.CPG.editIdx = (PRO.CPG.editIdx == 1) and 2 or 1
    elseif tx.cursor >= 5 and tx.cursor <= 9 then
      local pts = PRO.cpgRead5P(cvNum)
      local pi = tx.cursor - 4
      pts[pi] = math.max(-100, math.min(100, (pts[pi] or 0) + dir * 5))
      etxSaveFullCurve(cvNum, pts, (isP and "P" or "G") .. f, true)
    elseif tx.cursor == 10 then PRO.CPG.gasCh = ((PRO.CPG.gasCh - 1 + dir) % 16) + 1; PRO.extMarkDirty()
    elseif tx.cursor == 11 then PRO.CPG.pitCh = ((PRO.CPG.pitCh - 1 + dir) % 16) + 1; PRO.extMarkDirty() end
  elseif tx.menu == "MIXER" and tx.sub == "ADD" then
    if tx.cursor == 2 then
      tx.addMix.ch = ((tx.addMix.ch - 1 + dir) % 16) + 1
    elseif tx.cursor == 3 and #MIX_SOURCES > 0 then
      tx.addMix.srcIdx = ((tx.addMix.srcIdx - 1 + dir) % #MIX_SOURCES) + 1
      if not tx.addMix.customName then
        tx.addMix.name = MIX_SOURCES[tx.addMix.srcIdx].label
      end
    elseif tx.cursor == 5 then
      tx.addMix.weight = GV.stepWeight(tx.addMix.weight, dir)
    elseif tx.cursor == 6 then
      tx.addMix.mpx = (tx.addMix.mpx + dir) % 3
    elseif tx.cursor == 7 and #MIX_SWITCHES > 0 then
      tx.addMix.swIdx = ((tx.addMix.swIdx - 1 + dir) % #MIX_SWITCHES) + 1
    end
  elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.selMixEntry then
    local e = tx.selMixEntry
    local okm, mx = pcall(model.getMix, e.chIdx, e.line)
    if okm and mx then
      if tx.cursor == 3 and #MIX_SOURCES > 0 then
        local curIdx = etxFindSourceIndex(mx.source)
        local nxtIdx
        if curIdx == 0 then
          nxtIdx = (dir >= 0) and 1 or #MIX_SOURCES
        else
          nxtIdx = ((curIdx - 1 + dir) % #MIX_SOURCES) + 1
        end
        mx.source = MIX_SOURCES[nxtIdx].id
      elseif tx.cursor == 4 then mx.weight = GV.stepWeight(mx.weight, dir)
      elseif tx.cursor == 5 then mx.offset = GV.stepParam(mx.offset, dir, 0, 2, -100, 100, false)
      elseif tx.cursor == 6 then mx.multiplex = ((mx.multiplex or 0) + dir) % 3
      elseif tx.cursor == 7 and #MIX_SWITCHES > 0 then
        local swI = etxFindSwitchIndex(mx.switch)
        local nxtSw = ((swI - 1 + dir) % #MIX_SWITCHES) + 1
        mx.switch = MIX_SWITCHES[nxtSw].id
      elseif tx.cursor == 9 then
        local cType = mx.curveType or 0
        local cVal  = math.floor(mx.curveValue or 0)
        if cType == 3 then
          local neg = (cVal < 0)
          local absV = math.abs(cVal)
          if absV < 1 or absV > MIX_CV_MAX then
            absV = (dir >= 0) and 1 or MIX_CV_MAX
          else
            absV = ((absV - 1 + dir) % MIX_CV_MAX) + 1
          end
          mx.curveValue = neg and -absV or absV
        elseif cType == 2 then
          if cVal < 1 or cVal > 6 then cVal = 1 end
          mx.curveValue = ((cVal - 1 + dir) % 6) + 1
        else
          mx.curveValue = GV.stepParam(cVal, dir, 0, 5, -100, 100, true)
        end
      elseif tx.cursor == 11 then mx.slowUp = math.max(0, math.min(120, (mx.slowUp or 0) + dir * 2))
      elseif tx.cursor == 12 then mx.slowDown = math.max(0, math.min(120, (mx.slowDown or 0) + dir * 2))
      elseif tx.cursor == 13 then mx.delayUp = math.max(0, math.min(120, (mx.delayUp or 0) + dir * 2))
      elseif tx.cursor == 14 then mx.delayDown = math.max(0, math.min(120, (mx.delayDown or 0) + dir * 2)) end
      etxSaveMix(e.chIdx, e.line, mx)
    end
  elseif tx.menu == "MIXER" and tx.sub == "CURVE_ED" then
    local cvNum = tx.selCurve
    local yArr, cvNm, isSm = etxReadCurveData(cvNum)
    if tx.cursor == 2 then
      tx.selCurve = ((tx.selCurve - 1 + dir) % MIX_CV_MAX) + 1
    elseif tx.cursor == 4 then
      local seq = { 2, 3, 5, 9 }
      local idx = 1
      for k, v in ipairs(seq) do if v == #yArr then idx = k end end
      local nxt = seq[((idx - 1 + dir) % #seq) + 1]
      local newY = resampleCurve(yArr, nxt)
      etxSaveFullCurve(cvNum, newY, cvNm, isSm)
    elseif tx.cursor == 5 then
      etxSaveFullCurve(cvNum, yArr, cvNm, not isSm)
    elseif tx.cursor == 6 then
      tx.cvPresetIdx = ((tx.cvPresetIdx - 1 + dir) % 5) + 1
      local newY = etxBuildPresetCurveY(tx.cvPresetIdx, #yArr)
      etxSaveFullCurve(cvNum, newY, cvNm, isSm)
    elseif tx.cursor >= 7 then
      local p = tx.cursor - 6
      if yArr[p] ~= nil then
        yArr[p] = math.max(-100, math.min(100, yArr[p] + dir * 2))
        etxSaveFullCurve(cvNum, yArr, cvNm, isSm)
      end
    end

  -- 4. SERVO (REAL EDGETX OUTPUTS & CURVES 2/3/5/9P!)
  elseif tx.menu == "SERVO" and tx.sub == "ZUORD" then
    local ch = tx.cursor - 1
    if ch >= 1 and ch <= 16 then
      local _, ptsCount = etxGetChannelCurveInfo(ch)
      local seq = { 2, 3, 5, 9 }
      local idx = 1
      for k, v in ipairs(seq) do if v == ptsCount then idx = k end end
      local nxt = seq[((idx - 1 + dir) % #seq) + 1]
      etxSetChannelCurvePoints(ch, nxt)
    end
  elseif tx.menu == "SERVO" and tx.sub == "ABGLEICH" then
    local ch = tx.selServo
    local cvNum, ptsCount, cvY, o = etxGetChannelCurveInfo(ch)
    if tx.cursor == 2 then
      SRVOPS.stopClamp()
      tx.selServo = ((tx.selServo - 1 + dir) % 16) + 1
    elseif tx.cursor == 4 then
      -- Real EdgeTX Subtrim (offset w jednostkach 0.1% -> krok 0.5% = 5)
      o.offset = math.max(-1000, math.min(1000, (o.offset or 0) + dir * 5))
      etxSetOutput(ch, o)
    elseif tx.cursor == 5 then
      -- Real EdgeTX Limit Min (P1: -150%..-10%)
      o.min = math.max(-1500, math.min(-100, (o.min or -1000) + dir * 10))
      etxSetOutput(ch, o)
    elseif tx.cursor == 6 then
      -- Real EdgeTX Limit Max (P9: +10%..+150%)
      o.max = math.max(100, math.min(1500, (o.max or 1000) + dir * 10))
      etxSetOutput(ch, o)
    elseif tx.cursor == 7 then
      o.symetrical = (o.symetrical == 1) and 0 or 1
      etxSetOutput(ch, o)
    elseif tx.cursor == 8 then
      o.ppmCenter = math.max(-500, math.min(500, (o.ppmCenter or 0) + dir * 5))
      etxSetOutput(ch, o)
    elseif tx.cursor == 9 then
      local seq = { 2, 3, 5, 9 }
      local idx = 1
      for k, v in ipairs(seq) do if v == ptsCount then idx = k end end
      local nxt = seq[((idx - 1 + dir) % #seq) + 1]
      etxSetChannelCurvePoints(ch, nxt)
    elseif tx.cursor >= 10 and cvNum >= 1 and cvY then
      -- Real EdgeTX Curve Point C1..C9!
      local p = tx.cursor - 9
      if cvY[p] ~= nil then
        cvY[p] = math.max(-100, math.min(100, math.floor(cvY[p]) + dir * 2))
        etxSetCurve(cvNum, cvY, ch)
      end
    end
  elseif tx.menu == "SERVO" and tx.sub == "DRV_BAL" then
    local b = PRO.DRV.bal
    if tx.cursor == 2 then b.chL = ((b.chL - 1 + dir) % 16) + 1; PRO.drvMarkDirty()
    elseif tx.cursor == 3 then b.chR = ((b.chR - 1 + dir) % 16) + 1; PRO.drvMarkDirty()
    elseif tx.cursor == 4 then b.fwdBias = math.max(-25, math.min(25, b.fwdBias + dir)); PRO.drvMarkDirty()
    elseif tx.cursor == 5 then b.revBias = math.max(-35, math.min(35, b.revBias + dir)); PRO.drvMarkDirty()
    elseif tx.cursor == 6 then b.deadL = math.max(0, math.min(15, b.deadL + dir)); PRO.drvMarkDirty()
    elseif tx.cursor == 7 then b.deadR = math.max(0, math.min(15, b.deadR + dir)); PRO.drvMarkDirty()
    elseif tx.cursor == 8 then b.bindOut = not b.bindOut; PRO.drvMarkDirty() end
  elseif tx.menu == "SERVO" and tx.sub == "TESTLAUF" then
    if tx.cursor == 2 then
      -- Bezpieczenstwo PROFI TX: zmiana kanalu ZAWSZE zatrzymuje Testlauf!
      SRVOPS.stopTest()
      SRVOPS.testChIdx = (SRVOPS.testChIdx + dir) % 16
    elseif tx.cursor == 3 then
      SRVOPS.testTime10 = math.max(4, math.min(60, SRVOPS.testTime10 + dir * 2))
    elseif tx.cursor == 4 then
      SRVOPS.testAmp = math.max(20, math.min(100, SRVOPS.testAmp + dir * 10))
    end

  -- 5. TIMER (REAL EDGETX TIMERS + WECKER + BLACK BOX)
  elseif tx.menu == "TIMER" and tx.sub == "RACE" then
    local r = PRO.RACE
    if tx.cursor == 2 then PRO.raceApplyPreset(((r.presetIdx - 1 + dir) % 5) + 1)
    elseif tx.cursor == 3 then r.presetIdx = 5; r.prepSec = math.max(0, math.min(300, r.prepSec + dir * 5)); PRO.raceReset(); PRO.extMarkDirty()
    elseif tx.cursor == 4 then r.presetIdx = 5; r.runSec = math.max(30, math.min(1800, r.runSec + dir * 15)); PRO.raceReset(); PRO.extMarkDirty()
    elseif tx.cursor == 5 and #MIX_SWITCHES > 0 then
      local si = etxFindSwitchIndex(r.swId)
      r.swId = MIX_SWITCHES[((si - 1 + dir) % #MIX_SWITCHES) + 1].id
      r.swPrev = (r.swId ~= 0) and etxIsSwitchActive(r.swId) or false
      PRO.extMarkDirty()
    elseif tx.cursor == 6 then r.autoLog = not r.autoLog; PRO.extMarkDirty() end
  elseif tx.menu == "TIMER" and tx.sub == "GPS_SCALE" then
    local g = PRO.OPS.gps
    if tx.cursor == 3 then g.scaleIdx = ((g.scaleIdx - 1 + dir) % #PRO.OPS.SCALES) + 1; PRO.opsMarkDirty()
    elseif tx.cursor == 4 then g.law = (g.law == 1) and 2 or 1; PRO.opsMarkDirty()
    elseif tx.cursor == 5 then g.srcUnit = (g.srcUnit == 1) and 2 or 1; PRO.opsMarkDirty()
    elseif tx.cursor == 6 then g.dispUnit = (g.dispUnit == 1) and 2 or 1; PRO.opsMarkDirty()
    elseif tx.cursor == 7 then g.targetV = math.max(2, math.min(500, g.targetV + dir * 2)); PRO.opsMarkDirty() end
  elseif tx.menu == "SPEICHER" and tx.sub == "OPS_META" then
    if tx.cursor == 3 then PRO.opsApplyChkTemplate(((PRO.OPS.chk.tplIdx - 1 + dir) % #PRO.OPS.CHK_TEMPLATES) + 1)
    elseif tx.cursor == 9 then PRO.OPS.meta.srvLimH = math.max(1, math.min(100, (PRO.OPS.meta.srvLimH or 10) + dir)); PRO.opsMarkDirty() end
  elseif tx.menu == "TIMER" and tx.sub == "LOG" then
    if tx.cursor == 2 then
      PRO.LOG.autoSave = not PRO.LOG.autoSave; markDirtySys()
    end
  elseif tx.menu == "TIMER" then
    if tx.cursor == 2 then
      tx.selTimer = ((tx.selTimer - 1 + dir) % 3) + 1
    elseif tx.cursor == 8 then
      PRO.wkEn = not PRO.wkEn; PRO.wkRinging = false; markDirtySys()
    elseif tx.cursor == 9 then
      PRO.wkHour = (PRO.wkHour + dir) % 24; PRO.wkLastTrigMin = -1; markDirtySys()
    elseif tx.cursor == 10 then
      PRO.wkMin = (PRO.wkMin + dir) % 60; PRO.wkLastTrigMin = -1; markDirtySys()
    elseif tx.cursor >= 4 and tx.cursor <= 7 and model and model.getTimer and model.setTimer then
      local ok, mt = pcall(model.getTimer, tx.selTimer - 1)
      if ok and mt then
        if tx.cursor == 4 then mt.start = math.max(0, (mt.start or 0) + dir * 15)
        elseif tx.cursor == 5 then mt.mode = ((mt.mode or 0) + dir) % 6
        elseif tx.cursor == 6 then mt.countdownBeep = ((mt.countdownBeep or 0) + dir) % 4
        elseif tx.cursor == 7 then mt.persistent = ((mt.persistent or 0) + dir) % 3 end
        if pcall(model.setTimer, tx.selTimer - 1, mt) then tx.etxSyncTick = getTime() end
      end
    end
  end
end

-- ============================================================================
-- OBSLUGA PRZYCISKOW
-- ============================================================================
local function handleButton(cmd)
  if tx.screen == "LANG_SELECT" then
    if cmd == "PLUS" then beepDial(); tx.langCursor = (tx.langCursor % #LANG_SELECT_ITEMS) + 1
    elseif cmd == "MINUS" then beepDial(); tx.langCursor = (tx.langCursor == 1) and #LANG_SELECT_ITEMS or (tx.langCursor - 1)
    elseif cmd == "ENTER" then confirmLangSelection() end
    return
  end

  if tx.screen == "RENAME" then
    local maxLen = tx.renameMaxLen or 15
    if cmd == "PLUS" then beepDial(); stepRenameChar(1)
    elseif cmd == "MINUS" then beepDial(); stepRenameChar(-1)
    elseif cmd == "AUFSCH" then beepKey(); tx.renamePos = (tx.renamePos > 1) and (tx.renamePos - 1) or maxLen
    elseif cmd == "REVCLR" then beepKey(); tx.renameChars[tx.renamePos] = " "
    elseif cmd == "ENTER" then
      beepKey()
      if tx.renamePos < maxLen then tx.renamePos = tx.renamePos + 1 else commitRename() end
    end
    return
  end

  if tx.screen == "CONFIRM_RESET" then
    if cmd == "REVCLR" then performFactoryReset()
    elseif cmd == "ENTER" then beepKey(); tx.screen = "MENU" end
    return
  end

  if tx.screen == "CONFIRM_TPL" then
    if cmd == "REVCLR" then
      if etxApplyProfiTemplate(tx.tplTarget) then beepSave() end
      if tx.safetyBoot then PRO.openSafetyScreen(nil, nil, 1) else tx.screen = "INFO" end
      tx.menu = "NONE"; tx.sub = "ROOT"; tx.cursor = 1
    elseif cmd == "ENTER" then
      beepKey(); tx.screen = "MENU"
    end
    return
  end

  if tx.screen == "CONFIRM_IMP" then
    if cmd == "REVCLR" then
      local okImp = PRO.importFullProfile()
      if okImp then beepSave() else playTone(300, 150, 0) end
      tx.screen = "MENU"
    elseif cmd == "ENTER" then
      beepKey(); tx.screen = "MENU"
    end
    return
  end

  if tx.screen == "PIN_LOCK" then
    if cmd == "PLUS" then
      beepDial(); PRO.pinInput[PRO.pinPos] = ((PRO.pinInput[PRO.pinPos] or 0) + 1) % 10
    elseif cmd == "MINUS" then
      beepDial(); PRO.pinInput[PRO.pinPos] = ((PRO.pinInput[PRO.pinPos] or 0) - 1) % 10
    elseif cmd == "AUFSCH" then
      beepKey(); PRO.pinPos = (PRO.pinPos > 1) and (PRO.pinPos - 1) or 4
    elseif cmd == "REVCLR" then
      beepKey(); PRO.pinInput[PRO.pinPos] = 0
    elseif cmd == "ENTER" then
      if PRO.pinPos < 4 then
        beepKey(); PRO.pinPos = PRO.pinPos + 1
      else
        if PRO.pinMode == "SET" then
          for i = 1, 4 do PRO.pinCode[i] = PRO.pinInput[i] or 0 end
          saveSystemConfig(); beepSave()
          tx.screen = "MENU"; tx.menu = "SETUP"; tx.sub = "SENDER"; tx.cursor = 10
        else
          local okPin = true
          for i = 1, 4 do if (PRO.pinInput[i] or 0) ~= (PRO.pinCode[i] or 0) then okPin = false; break end end
          if okPin then
            beepSave()
            if tx.safetyBoot then PRO.openSafetyScreen(nil, nil, 1) else tx.screen = "INFO" end
          else
            playTone(300, 180, 0)
            PRO.pinErrTick = getTime()
            PRO.pinInput = { 0, 0, 0, 0 }; PRO.pinPos = 1
          end
        end
      end
    end
    return
  end

  if tx.screen == "SAFETY" then
    if cmd == "REVCLR" then
      beepKey()
      PRO.leaveSafetyScreen()
    elseif cmd == "ENTER" then
      local allOk = PRO.chkEval()
      if allOk then
        beepSave()
        PRO.leaveSafetyScreen()
      else
        playTone(320, 140, 0)
        if tx.sounds.vibAlarm and playHaptic then playHaptic(25, 0) end
      end
    end
    return
  end

  if tx.screen == "MENU" and DIGI.arming and DIGI.armTarget then
    if cmd == "MINUS" then
      DIGI.assignSlot(1, DIGI.armTarget); beepSave()
    elseif cmd == "PLUS" then
      DIGI.assignSlot(2, DIGI.armTarget); beepSave()
    else
      DIGI.arming = false; DIGI.armTarget = nil; beepKey()
    end
    return
  end

  if cmd == "PLUS" then
    beepDial()
    if tx.screen == "INFO" then
      local maxInfo = (PRO.sailHasActive and PRO.sailHasActive()) and 14 or 13
      tx.infoIdx = (tx.infoIdx % maxInfo) + 1
      if tx.infoIdx == 5 and GFX.isHD and tx.hdSensPerPage == 6 then tx.infoIdx = 6 end
    elseif tx.screen == "MENU" then
      if tx.menu == "MIXER" and tx.sub == "ROOT" and tx.mixMoveMode then
        local e = tx.mixList[tx.cursor - 1]
        if e then
          local okMv, nCh, nLn = MIXOP.move(e.chIdx, e.line, 1)
          if okMv then
            tx.mixList = etxListAllMixes()
            local ni = MIXOP.findListIndex(tx.mixList, nCh, nLn)
            if ni > 0 then tx.cursor = ni + 1 end
          end
        end
      elseif tx.editing then stepValue(1)
      else tx.cursor = tx.cursor + 1 end
    end

  elseif cmd == "MINUS" then
    beepDial()
    if tx.screen == "INFO" then
      local maxInfo = (PRO.sailHasActive and PRO.sailHasActive()) and 14 or 13
      tx.infoIdx = (tx.infoIdx == 1) and maxInfo or (tx.infoIdx - 1)
      if tx.infoIdx == 5 and GFX.isHD and tx.hdSensPerPage == 6 then tx.infoIdx = 4 end
    elseif tx.screen == "MENU" then
      if tx.menu == "MIXER" and tx.sub == "ROOT" and tx.mixMoveMode then
        local e = tx.mixList[tx.cursor - 1]
        if e then
          local okMv, nCh, nLn = MIXOP.move(e.chIdx, e.line, -1)
          if okMv then
            tx.mixList = etxListAllMixes()
            local ni = MIXOP.findListIndex(tx.mixList, nCh, nLn)
            if ni > 0 then tx.cursor = ni + 1 end
          end
        end
      elseif tx.editing then stepValue(-1)
      else tx.cursor = math.max(1, tx.cursor - 1) end
    end

  elseif cmd == "AUFSCH" then
    beepKey()
    if tx.screen == "INFO" and tx.infoIdx == 9 then
      PRO.grpNextChan(1)
    elseif tx.screen == "INFO" and tx.infoIdx == 10 then
      PRO.MSW.selTile = (PRO.MSW.selTile % PRO.MSW.count) + 1
      PRO.MSW.bank = (PRO.MSW.selTile > 8) and 2 or 1
    elseif tx.screen == "INFO" and tx.infoIdx == 11 then
      PRO.mswCaptureScene(PRO.MSW.selScene)
    elseif tx.screen == "INFO" and tx.infoIdx == 12 then
      PRO.OPS.gps.dispUnit = (PRO.OPS.gps.dispUnit == 1) and 2 or 1; PRO.opsMarkDirty()
    elseif tx.screen == "INFO" and tx.infoIdx == 13 then
      tx.screen = "MENU"; tx.menu = "SPEICHER"; tx.sub = "OPS_META"; tx.cursor = 3; tx.editing = false
    elseif tx.screen == "INFO" and tx.infoIdx == 14 then
      PRO.sailToggleGust()
    elseif tx.screen == "INFO" then
      tx.digiUnlocked = not tx.digiUnlocked
      if tx.digiUnlocked then DIGI.syncLastRaw() end
    elseif tx.screen == "MENU" and tx.menu == "SERVO" and tx.sub == "ABGLEICH" then
      if SRVOPS.toggleClamp() then beepSave() end
    elseif tx.screen == "MENU" and tx.editing and DIGI.tryStartArmFromMenu() then
      -- Otworzono okno przypisania pokretla S1/S2 (Aufschalten)
    elseif tx.menu == "MIXER" and tx.sub == "ROOT" then
      if tx.mixMoveMode then
        tx.mixMoveMode = false
      elseif tx.mixList[tx.cursor - 1] then
        tx.mixMoveMode = true
        tx.editing = false
      end
    elseif tx.menu == "MIXER" and tx.sub == "ADD" then
      if tx.cursor == 5 then
        tx.addMix.weight = GV.toggleWeightMode(tx.addMix.weight)
      elseif tx.cursor == 7 then
        -- Odwrocenie polaryzacji wybranego przelacznika (np. L01 <-> !L01)
        local swObj = MIX_SWITCHES[tx.addMix.swIdx]
        if swObj and swObj.id ~= 0 then
          local invIdx = etxFindSwitchIndex(-swObj.id)
          if invIdx and invIdx > 1 then tx.addMix.swIdx = invIdx end
        end
      elseif tx.cursor == 8 then
        -- Szybkie ustawienie: TYLKO aktualnie aktywna faza lotu EdgeTX!
        tx.addMix.fmMask = etxFmMaskOnly(tx.etxFmIdx or 0)
      end
    elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.selMixEntry then
      local e = tx.selMixEntry
      local okm, mx = pcall(model.getMix, e.chIdx, e.line)
      if okm and mx then
        if tx.cursor == 4 then
          mx.weight = GV.toggleWeightMode(mx.weight)
          etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 5 then
          mx.offset = GV.toggleParamMode(mx.offset, 0, -100, 100, nil, false)
          etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 7 and mx.switch and mx.switch ~= 0 then
          mx.switch = -mx.switch
          etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 8 then
          mx.flightModes = etxFmMaskOnly(tx.etxFmIdx or 0)
          etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 9 then
          local cType = mx.curveType or 0
          local cVal  = math.floor(mx.curveValue or 0)
          if cType == 3 and cVal ~= 0 then
            mx.curveValue = -cVal
            etxSaveMix(e.chIdx, e.line, mx)
          elseif cType == 0 or cType == 1 then
            mx.curveValue = GV.cycleCurveGvMode(cVal)
            etxSaveMix(e.chIdx, e.line, mx)
          end
        end
      end
    elseif tx.menu == "MIXER" and tx.sub == "FM" then
      if tx.cursor >= 3 and tx.cursor <= 11 then
        local onlyMask = etxFmMaskOnly(tx.cursor - 3)
        if tx.fmReturnSub == "ADD" then
          tx.addMix.fmMask = onlyMask
        elseif tx.fmReturnSub == "ASSIST" then
          PRO.mxaCur().fmMask = onlyMask
          PRO.mxaMarkDirty()
        elseif tx.fmReturnSub == "GEBER_INP" then
          local a = tx.axes[tx.selAxis]
          local inpIdx = a and etxFindInputForStick(a.src) or nil
          local ln, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
          if inpIdx and inp then
            inp.flightModes = onlyMask
            etxSaveInput(inpIdx, inp, ln)
          end
        elseif tx.selMixEntry then
          local e = tx.selMixEntry
          local okm, mx = pcall(model.getMix, e.chIdx, e.line)
          if okm and mx then
            mx.flightModes = onlyMask
            etxSaveMix(e.chIdx, e.line, mx)
          end
        end
      end
    elseif tx.menu == "MIXER" and tx.sub == "CURVE_ED" then
      local cvNum = tx.selCurve
      local yArr, cvNm, isSm = etxReadCurveData(cvNum)
      if tx.cursor >= 7 then
        local p = tx.cursor - 6
        if yArr[p] ~= nil then
          yArr[p] = -yArr[p]
          etxSaveFullCurve(cvNum, yArr, cvNm, isSm)
        end
      elseif tx.cursor == 6 then
        -- Odwroc cala krzywa w pionie (Y -> -Y)
        for i = 1, #yArr do yArr[i] = -yArr[i] end
        etxSaveFullCurve(cvNum, yArr, cvNm, isSm)
      end
    elseif tx.menu == "SETUP" and tx.sub == "PHASEN_DETAIL" then
      local fmIdx = tx.selFm
      local fm = etxGetFlightMode(fmIdx)
      if tx.cursor == 4 and fmIdx > 0 and fm.switch and fm.switch ~= 0 then
        fm.switch = -fm.switch
        etxSetFlightMode(fmIdx, fm)
      elseif tx.cursor == 5 then
        -- Kopiuj Fade In -> Fade Out
        fm.fadeOut = fm.fadeIn or 0
        etxSetFlightMode(fmIdx, fm)
      elseif tx.cursor == 6 then
        -- Kopiuj Fade Out -> Fade In
        fm.fadeIn = fm.fadeOut or 0
        etxSetFlightMode(fmIdx, fm)
      elseif tx.cursor == 8 then
        local fmv = PRO.fmvGet(fmIdx)
        local cur = string.lower(fmv.track or "")
        local pIdx = 0
        for i, p in ipairs(PRO.FMV.PRESETS) do if p == cur then pIdx = i; break end end
        fmv.track = PRO.FMV.PRESETS[(pIdx % #PRO.FMV.PRESETS) + 1]
        PRO.fmvMarkDirty()
      end
    elseif tx.menu == "SETUP" and tx.sub == "SF_DETAIL" then
      local idx = tx.selSf
      local cf = SF.get(idx)
      local meta = SF.getFuncMeta(cf.func)
      if tx.cursor == 2 and cf.switch and cf.switch ~= 0 then
        cf.switch = -cf.switch
        SF.set(idx, cf)
      elseif meta.kind == "override" and tx.cursor == 5 then
        cf.value = -(math.floor(cf.value or 0))
        SF.set(idx, cf)
      elseif meta.kind == "track" and tx.cursor == 4 then
        -- Cykl popularnych plikow dzwiekowych EdgeTX
        local cur = string.lower(cf.name or "")
        local pIdx = 0
        for i, p in ipairs(SF.TRACK_PRESETS) do if p == cur then pIdx = i; break end end
        cf.name = SF.TRACK_PRESETS[(pIdx % #SF.TRACK_PRESETS) + 1]
        SF.set(idx, cf)
      elseif meta.kind == "value" and tx.cursor == 4 and #SF.VAL_SOURCES > 0 then
        local curObj = SF.findValSource(cf.value)
        local targetIdx = 1
        if curObj and curObj.isTelem then
          for i, s in ipairs(SF.VAL_SOURCES) do if not s.isTelem then targetIdx = i; break end end
        else
          targetIdx = (SF.VAL_TELEM_FIRST > 0) and SF.VAL_TELEM_FIRST or 1
        end
        if SF.VAL_SOURCES[targetIdx] then
          cf.value = SF.VAL_SOURCES[targetIdx].id
          SF.set(idx, cf)
        end
      end
    elseif tx.menu == "SETUP" and tx.sub == "GV" then
      if tx.cursor == 2 then
        tx.gvFmIdx = tx.etxFmIdx or 0
      elseif tx.cursor >= 3 and tx.cursor <= 11 then
        local g = tx.cursor - 2
        local f = tx.gvFmIdx or 0
        local eff = GV.getEffective(g, f)
        GV.set(g, f, -eff)
      end
    elseif tx.menu == "SETUP" and tx.sub == "GV_DETAIL" then
      if tx.cursor >= 4 and tx.cursor <= 12 then
        local f = tx.cursor - 4
        local eff = GV.getEffective(tx.selGv, f)
        GV.set(tx.selGv, f, -eff)
      end
    elseif tx.menu == "GEBER" and tx.sub == "DETAIL" then
      local a = tx.axes[tx.selAxis]
      local inpIdx = etxFindInputForStick(a.src)
      local ln, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
      if inpIdx and inp then
        if tx.cursor == 2 then
          tx.selInpLine = PRO.inpGetActiveLine(inpIdx)
        elseif tx.cursor == 4 then
          inp.weight = GV.toggleParamMode(inp.weight, 100, 10, 100, 100, false)
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 5 then
          local curExp = (inp.curveType == 1) and (inp.curveValue or 0) or 0
          inp.curveType = 1
          inp.curveValue = GV.cycleCurveGvMode(curExp)
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 6 then
          inp.offset = GV.toggleParamMode(inp.offset, 0, -100, 100, nil, false)
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 7 and inp.switch and inp.switch ~= 0 then
          inp.switch = -inp.switch
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 8 then
          inp.flightModes = etxFmMaskOnly(tx.etxFmIdx or 0)
          etxSaveInput(inpIdx, inp, ln)
        end
      end
    elseif tx.menu == "GEBER" and tx.sub == "GAS" then
      if tx.cursor == 3 then
        local curSw = GAS.getNotAusInfo()
        if curSw ~= 0 then GAS.setNotAus(-curSw, GAS.cntrMode) end
      end
    elseif tx.menu == "GEBER" and tx.sub == "SEQ" then
      local rows = SEQ.getRowList()
      local r = rows[tx.cursor]
      if r and r.key == "sw" and SEQ.swId ~= 0 then
        SEQ.swId = -SEQ.swId; SEQ.markDirty()
      end
    elseif tx.menu == "GEBER" and tx.sub == "MPOS" then
      local rows = MPOS.getRowList()
      local r = rows[tx.cursor]
      if r and r.key == "count" then
        MPOS.distributeEven(); beepSave()
      elseif r and r.key == "pos" and r.idx then
        MPOS.pos[r.idx] = -(MPOS.pos[r.idx] or 0); MPOS.markDirty()
      end
    elseif tx.menu == "GEBER" and tx.sub == "TRIM" then
      if tx.cursor == 2 then
        PRO.TRM.fmIdx = tx.etxFmIdx or 0
      elseif tx.cursor >= 4 and tx.cursor <= 7 then
        if PRO.trmTransferToSubtrim(tx.cursor - 3) then beepSave() end
      end
    elseif tx.menu == "SETUP" and tx.sub == "VARIO" then
      if tx.cursor == 3 and PRO.varioSwId ~= 0 then
        PRO.varioSwId = -PRO.varioSwId; PRO.markVarioDirty()
      end
    elseif tx.menu == "SETUP" and tx.sub == "TRAINER" then
      if tx.cursor == 2 and PRO.TRN.swId ~= 0 then
        PRO.TRN.swId = -PRO.TRN.swId; PRO.trnMarkDirty()
      end
    elseif tx.menu == "SETUP" and tx.sub == "SAFETY_CFG" then
      if tx.cursor >= 5 and tx.cursor <= 8 then
        local sl = tx.cursor - 4
        if (PRO.CHK.sw[sl] or 0) ~= 0 then
          PRO.CHK.sw[sl] = -PRO.CHK.sw[sl]; PRO.chkMarkDirty()
        end
      end
    elseif tx.menu == "SETUP" and tx.sub == "MAPA" then
      probeMixSourcesAndSwitches()
      PRO.mapBuild()
      beepSave()
    elseif tx.menu == "SETUP" and tx.sub == "AUDIT" then
      PRO.audRun(); beepSave()
    elseif tx.menu == "GEBER" and tx.sub == "MSW" then
      local it = PRO.MSW.items[PRO.MSW.selCfg or 1]
      if tx.cursor == 11 and it and (it.swId or 0) ~= 0 then
        it.swId = -it.swId; it.swPrev = etxIsSwitchActive(it.swId); PRO.mswMarkDirty()
      elseif tx.cursor == 21 then
        local sc = PRO.MSW.scenes[PRO.MSW.selScene]
        if sc and (sc.swId or 0) ~= 0 then sc.swId = -sc.swId; sc.swPrev = etxIsSwitchActive(sc.swId); PRO.mswMarkDirty() end
      end
    elseif tx.menu == "GEBER" and tx.sub == "DRV_LIM" then
      if tx.cursor == 6 and (PRO.DRV.lim.cruSwId or 0) ~= 0 then
        PRO.DRV.lim.cruSwId = -PRO.DRV.lim.cruSwId; PRO.drvMarkDirty()
      end
    elseif tx.menu == "MIXER" and tx.sub == "CPG" then
      PRO.CPG.editIdx = (PRO.CPG.editIdx == 1) and 2 or 1
    elseif tx.menu == "TIMER" and tx.sub == "RACE" then
      if tx.cursor == 5 and (PRO.RACE.swId or 0) ~= 0 then
        PRO.RACE.swId = -PRO.RACE.swId; PRO.RACE.swPrev = etxIsSwitchActive(PRO.RACE.swId); PRO.extMarkDirty()
      end
    elseif tx.menu == "MIXER" and tx.sub == "ASSIST" then
      local rows = PRO.mxaGetRowList()
      local r = rows[tx.cursor]
      if r then
        local c = PRO.mxaCur()
        if (r.key == "sw" or r.key == "dfSw") and (c.swId or 0) ~= 0 then
          c.swId = -c.swId; PRO.mxaMarkDirty()
        elseif r.key == "w1" then c.w1 = -c.w1; PRO.mxaMarkDirty()
        elseif r.key == "w2" then c.w2 = -c.w2; PRO.mxaMarkDirty()
        elseif r.key == "compW" then c.compW = -c.compW; PRO.mxaMarkDirty()
        elseif r.key == "dfW" then c.w1 = GV.toggleWeightMode(c.w1); PRO.mxaMarkDirty()
        elseif r.key == "dfDiff" then c.w2 = GV.cycleCurveGvMode(c.w2); PRO.mxaMarkDirty()
        elseif r.key == "fm" then c.fmMask = etxFmMaskOnly(tx.etxFmIdx or 0); PRO.mxaMarkDirty() end
      end
    elseif tx.menu == "SETUP" and tx.sub == "FS" then
      if tx.cursor >= 8 and tx.cursor <= 23 then
        local ch = tx.cursor - 7
        FS.setChannel(ch, FS.cycleSpecial(FS.getChannel(ch)))
      end
    elseif tx.menu == "SETUP" and tx.sub == "MAGIC_DETAIL" then
      local idx = tx.selMagic
      local ls = etxGetLogicalSwitch(idx)
      local meta = etxGetLsFuncMeta(ls.func)
      if tx.cursor == 3 and meta.kind == "sw_sw" and ls.v1 and ls.v1 ~= 0 then
        ls.v1 = -ls.v1; etxSetLogicalSwitch(idx, ls)
      elseif tx.cursor == 3 and (meta.kind == "src_val" or meta.kind == "src_src") and LS_TELEM_FIRST > 0 then
        -- Szybki skok miedzy sensorami telemetrii (RxBt/RSSI/Curr...) a drazkami (AIL...)
        local curObj = etxFindLsSourceObj(ls.v1)
        local targetIdx = (curObj and curObj.isTelem) and 1 or LS_TELEM_FIRST
        local newObj = LS_SOURCES[targetIdx]
        if newObj then
          ls.v1 = newObj.id
          if meta.kind == "src_val" then ls.v2 = newObj.defV2 or 0 end
          etxSetLogicalSwitch(idx, ls)
        end
      elseif tx.cursor == 4 and meta.kind == "sw_sw" and ls.v2 and ls.v2 ~= 0 then
        ls.v2 = -ls.v2; etxSetLogicalSwitch(idx, ls)
      elseif tx.cursor == 4 and meta.kind == "src_src" and LS_TELEM_FIRST > 0 then
        local curObj = etxFindLsSourceObj(ls.v2)
        local targetIdx = (curObj and curObj.isTelem) and 1 or LS_TELEM_FIRST
        if LS_SOURCES[targetIdx] then
          ls.v2 = LS_SOURCES[targetIdx].id
          etxSetLogicalSwitch(idx, ls)
        end
      elseif tx.cursor == 5 and ls["and"] and ls["and"] ~= 0 then
        ls["and"] = -ls["and"]; etxSetLogicalSwitch(idx, ls)
      end
    end

  elseif cmd == "REVCLR" then
    beepKey()
    if tx.screen == "INFO" and tx.infoIdx == 1 and tx.digiUnlocked then
      if DIGI.lastActSlot == 1 or DIGI.lastActSlot == 2 then
        DIGI.clearSlot(DIGI.lastActSlot)
        DIGI.popupTick = 0
      else
        DIGI.clearSlot(1); DIGI.clearSlot(2)
      end
      saveDigiConfig()
    elseif tx.screen == "INFO" and tx.infoIdx == 2 then
      if model and model.resetTimer then pcall(model.resetTimer, 0); pcall(model.resetTimer, 1); pcall(model.resetTimer, 2) end
    elseif tx.screen == "INFO" and (tx.infoIdx >= 3 and tx.infoIdx <= 5) then
      for _, s in ipairs(tx.sensors) do s.minV = s.present and s.val or nil; s.maxV = s.present and s.val or nil end
    elseif tx.screen == "INFO" and (tx.infoIdx == 7 or tx.infoIdx == 8) then
      tx.servoShowUs = not tx.servoShowUs; markDirtySys()
    elseif tx.screen == "INFO" and tx.infoIdx == 9 then
      PRO.grpResetChannel(PRO.GRP.selIdx); beepSave()
    elseif tx.screen == "INFO" and tx.infoIdx == 10 then
      PRO.mswAllOff(); beepSave()
    elseif tx.screen == "INFO" and tx.infoIdx == 11 then
      PRO.mswAllOff(); beepSave()
    elseif tx.screen == "INFO" and tx.infoIdx == 12 then
      PRO.opsResetVmax(); beepSave()
    elseif tx.screen == "INFO" and tx.infoIdx == 13 then
      PRO.opsResetChecklist(); beepSave()
    elseif tx.screen == "INFO" and tx.infoIdx == 14 then
      PRO.MXA.cfg[10].jibOff = 0; PRO.sailStepJib(0); beepSave()
    elseif tx.menu == "SERVO" and tx.sub == "ROOT" and (tx.cursor == 5 or tx.cursor == 6) then
      tx.servoShowUs = not tx.servoShowUs; markDirtySys()
    elseif tx.menu == "SERVO" and tx.sub == "ZUORD" and tx.cursor >= 2 and tx.cursor <= 17 then
      -- Szybka edycja 6-znakowej nazwy kanalu bezposrednio z listy Zuordnung (REV/CLR)
      openRenameEditor("SERVO", tx.cursor - 1, "SERVO", "ZUORD")
    elseif tx.menu == "SERVO" and tx.sub == "ABGLEICH" then
      if tx.cursor == 3 then
        local o = etxGetOutput(tx.selServo)
        o.name = ""
        etxSetOutput(tx.selServo, o)
      elseif tx.cursor == 4 then
        -- Prawdziwy rewers kanalu w EdgeTX!
        local o = etxGetOutput(tx.selServo)
        o.revert = (o.revert == 1) and 0 or 1
        etxSetOutput(tx.selServo, o)
      end
    elseif tx.menu == "SERVO" and tx.sub == "TESTLAUF" then
      if SRVOPS.toggleTest() then beepSave() end
    elseif tx.menu == "SETUP" and tx.sub == "DIGI" then
      if tx.cursor == 3 or tx.cursor == 7 then
        DIGI.clearSlot(DIGI.selSlot)
        saveDigiConfig()
        tx.editing = false
        tx.cursor = 3
      end
    elseif tx.menu == "MIXER" and tx.sub == "ADD" then
      if tx.cursor == 4 then
        local srcObj = MIX_SOURCES[tx.addMix.srcIdx]
        tx.addMix.name = srcObj and srcObj.label or ""
        tx.addMix.customName = false
      elseif tx.cursor == 5 then tx.addMix.weight = GV.invertWeight(tx.addMix.weight)
      elseif tx.cursor == 7 then tx.addMix.swIdx = 1
      elseif tx.cursor == 8 then tx.addMix.fmMask = 0 end
    elseif tx.menu == "MIXER" and tx.sub == "ROOT" and tx.mixMoveMode then
      tx.mixMoveMode = false
    elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.selMixEntry then
      local e = tx.selMixEntry
      local okm, mx = pcall(model.getMix, e.chIdx, e.line)
      if tx.cursor == 18 then
        etxDeleteMix(e.chIdx, e.line)
        tx.sub = "ROOT"; tx.cursor = 1; tx.editing = false
      elseif okm and mx then
        if tx.cursor == 2 then mx.name = ""; etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 4 then mx.weight = GV.invertWeight(mx.weight); etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 5 then
          if GV.decodeParam(mx.offset, 0, false) then
            mx.offset = GV.invertParam(mx.offset, 0, false)
          else
            mx.offset = 0
          end
          etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 7 then mx.switch = 0; etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 8 then mx.flightModes = 0; etxSaveMix(e.chIdx, e.line, mx)
        elseif tx.cursor == 9 then
          local cType = mx.curveType or 0
          if cType == 0 then
            mx.curveType = 1
            if not GV.decodeParam(mx.curveValue, 0, true) then
              mx.curveValue = math.max(-100, math.min(100, math.floor(mx.curveValue or 0)))
            end
          elseif cType == 1 or cType == 2 then
            mx.curveType = 3
            mx.curveValue = 1
          else
            mx.curveType = 0
            mx.curveValue = 0
          end
          etxSaveMix(e.chIdx, e.line, mx)
        end
      end
    elseif tx.menu == "MIXER" and tx.sub == "FM" then
      -- Reset wszystkich faz na WL (0)
      if tx.fmReturnSub == "ADD" then
        tx.addMix.fmMask = 0
      elseif tx.fmReturnSub == "ASSIST" then
        PRO.mxaCur().fmMask = 0
        PRO.mxaMarkDirty()
      elseif tx.fmReturnSub == "GEBER_INP" then
        local a = tx.axes[tx.selAxis]
        local inpIdx = a and etxFindInputForStick(a.src) or nil
        local ln, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
        if inpIdx and inp then
          inp.flightModes = 0
          etxSaveInput(inpIdx, inp, ln)
        end
      elseif tx.selMixEntry then
        local e = tx.selMixEntry
        local okm, mx = pcall(model.getMix, e.chIdx, e.line)
        if okm and mx then
          mx.flightModes = 0
          etxSaveMix(e.chIdx, e.line, mx)
        end
      end
    elseif tx.menu == "MIXER" and tx.sub == "CURVE_ED" then
      local cvNum = tx.selCurve
      local yArr, cvNm, isSm = etxReadCurveData(cvNum)
      if tx.cursor == 3 then
        etxSaveFullCurve(cvNum, yArr, "", isSm)
      elseif tx.cursor == 6 then
        tx.cvPresetIdx = 1
        local linY = etxBuildPresetCurveY(1, #yArr)
        etxSaveFullCurve(cvNum, linY, cvNm, isSm)
      elseif tx.cursor >= 7 then
        local p = tx.cursor - 6
        local nPts = #yArr
        if yArr[p] ~= nil then
          yArr[p] = math.floor(-100 + ((p - 1) / (nPts - 1)) * 200 + 0.5)
          etxSaveFullCurve(cvNum, yArr, cvNm, isSm)
        end
      end
    elseif tx.menu == "SETUP" and tx.sub == "PHASEN" and tx.cursor >= 5 and tx.cursor <= 13 then
      -- Szybka edycja nazwy fazy FM0..FM8 bezposrednio z listy (REV/CLR)
      tx.selFm = tx.cursor - 5
      openRenameEditor("FM", tx.selFm, "SETUP", "PHASEN")
    elseif tx.menu == "SETUP" and tx.sub == "PHASEN_DETAIL" then
      local fmIdx = tx.selFm
      local fm = etxGetFlightMode(fmIdx)
      local fmv = PRO.fmvGet(fmIdx)
      if tx.cursor == 3 then
        fm.name = ""
        etxSetFlightMode(fmIdx, fm)
      elseif tx.cursor == 4 and fmIdx > 0 then
        fm.switch = 0
        etxSetFlightMode(fmIdx, fm)
      elseif tx.cursor == 5 then
        fm.fadeIn = 0
        etxSetFlightMode(fmIdx, fm)
      elseif tx.cursor == 6 then
        fm.fadeOut = 0
        etxSetFlightMode(fmIdx, fm)
      elseif tx.cursor == 7 then
        fmv.mode = 0; PRO.fmvMarkDirty()
      elseif tx.cursor == 8 then
        fmv.track = "fm" .. tostring(fmIdx); PRO.fmvMarkDirty()
      elseif tx.cursor == 10 then
        fm.name = ""
        if fmIdx > 0 then fm.switch = 0 end
        fm.fadeIn = 0
        fm.fadeOut = 0
        etxSetFlightMode(fmIdx, fm)
        fmv.mode = 0; fmv.track = "fm" .. tostring(fmIdx); PRO.fmvMarkDirty()
        tx.editing = false
      end
    elseif tx.menu == "SETUP" and tx.sub == "SF_DETAIL" then
      local idx = tx.selSf
      local cf = SF.get(idx)
      local meta = SF.getFuncMeta(cf.func)
      local clearRow = (meta.kind == "reset") and 6 or ((meta.kind == "other") and 4 or 7)
      if tx.cursor == clearRow then
        SF.clear(idx)
        tx.editing = false
        tx.cursor = 2
      elseif tx.cursor == 2 then
        cf.switch = 0
        SF.set(idx, cf)
      elseif meta.kind == "override" and tx.cursor == 5 then
        cf.value = -100
        SF.set(idx, cf)
      elseif meta.kind == "track" and tx.cursor == 4 then
        cf.name = ""
        SF.set(idx, cf)
      elseif (meta.kind == "track" or meta.kind == "value" or meta.kind == "sound" or meta.kind == "haptic") and tx.cursor == 5 then
        cf.active = 0
        SF.set(idx, cf)
      end
    elseif tx.menu == "SETUP" and tx.sub == "GV" then
      if tx.cursor == 2 then
        tx.gvFmIdx = 0
      elseif tx.cursor >= 3 and tx.cursor <= 11 then
        local g = tx.cursor - 2
        local f = tx.gvFmIdx or 0
        local raw = GV.getRaw(g, f)
        if f > 0 and raw == 0 then
          GV.set(g, f, GV.INH_FM0)
        else
          GV.set(g, f, 0)
        end
      end
    elseif tx.menu == "SETUP" and tx.sub == "GV_DETAIL" then
      if tx.cursor >= 4 and tx.cursor <= 12 then
        local f = tx.cursor - 4
        local raw = GV.getRaw(tx.selGv, f)
        if f > 0 and raw == 0 then
          GV.set(tx.selGv, f, GV.INH_FM0)
        else
          GV.set(tx.selGv, f, 0)
        end
      elseif tx.cursor == 13 then
        for f = 1, FM_MAX_COUNT - 1 do
          GV.set(tx.selGv, f, GV.INH_FM0)
        end
      end
    elseif tx.menu == "GEBER" and tx.sub == "DETAIL" then
      local a = tx.axes[tx.selAxis]
      local inpIdx = etxFindInputForStick(a.src)
      local ln, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
      if inpIdx and inp then
        if tx.cursor == 4 then
          if GV.decodeParam(inp.weight, 100, false) then
            inp.weight = GV.invertParam(inp.weight, 100, false)
          else
            inp.weight = 100
          end
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 5 then
          local curExp = (inp.curveType == 1) and (inp.curveValue or 0) or 0
          inp.curveType = 1
          if GV.decodeParam(curExp, 0, true) then
            inp.curveValue = GV.invertParam(curExp, 0, true)
          else
            inp.curveValue = 0
          end
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 6 then
          if GV.decodeParam(inp.offset, 0, false) then
            inp.offset = GV.invertParam(inp.offset, 0, false)
          else
            inp.offset = 0
          end
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 7 then
          inp.switch = 0
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 8 then
          inp.flightModes = 0
          etxSaveInput(inpIdx, inp, ln)
        elseif tx.cursor == 11 then
          local okDel, nxtLn = PRO.inpDeleteLine(inpIdx, ln)
          if okDel then tx.selInpLine = nxtLn; beepSave() end
        end
      end
    elseif tx.menu == "SETUP" and tx.sub == "MAPA" then
      PRO.AUD.retMenu = "SETUP"; PRO.AUD.retSub = "MAPA"; PRO.AUD.retCursor = tx.cursor
      PRO.audRun(); tx.sub = "AUDIT"; tx.cursor = 2; tx.editing = false; beepKey()
    elseif tx.menu == "SETUP" and tx.sub == "BAT_MAH" then
      if tx.cursor == 9 or tx.cursor == 10 then PRO.batResetUsed(); beepSave() end
    elseif tx.menu == "GEBER" and tx.sub == "MSW" then
      local fi = math.max(1, math.min(PRO.MSW.count, PRO.MSW.selCfg or 1))
      local it = PRO.MSW.items[fi]
      if tx.cursor == 8 and it then
        it.name = PRO.mswDefaultName(fi); PRO.mswMarkDirty(); beepSave()
      elseif tx.cursor == 10 and it then
        it.ch = 0; PRO.mswMarkDirty()
      elseif tx.cursor == 11 and it then
        it.swId = 0; it.swPrev = false; PRO.mswMarkDirty()
      elseif tx.cursor == 12 and it then
        it.grp = 0; PRO.mswMarkDirty()
      elseif tx.cursor == 13 and it then
        it.slow10 = 0; PRO.mswSyncChannel(fi); PRO.mswMarkDirty()
      elseif tx.cursor == 15 then
        PRO.mswAllOff(); beepSave()
      elseif tx.cursor == 16 then
        PRO.mswRemoveAllMixes(); beepSave()
      elseif tx.cursor == 21 then
        PRO.MSW.scenes[PRO.MSW.selScene].swId = 0; PRO.mswMarkDirty()
      end
    elseif tx.menu == "GEBER" and tx.sub == "DRV_LIM" then
      if tx.cursor == 6 then PRO.DRV.lim.cruSwId = 0; PRO.drvMarkDirty()
      elseif tx.cursor == 7 then PRO.drvDisengageCruise(true)
      elseif tx.cursor == 9 then PRO.drvRemoveLimMixes(); beepSave() end
    elseif tx.menu == "SERVO" and tx.sub == "DRV_BAL" then
      if tx.cursor == 4 then PRO.DRV.bal.fwdBias = 0; PRO.drvMarkDirty()
      elseif tx.cursor == 5 then PRO.DRV.bal.revBias = 0; PRO.drvMarkDirty()
      elseif tx.cursor == 10 then PRO.drvClearBal(); beepSave() end
    elseif tx.menu == "TIMER" and tx.sub == "GPS_SCALE" then
      if tx.cursor == 8 then PRO.opsResetVmax(); beepSave() end
    elseif tx.menu == "SPEICHER" and tx.sub == "OPS_META" then
      if tx.cursor == 7 then PRO.OPS.meta.motoSec = 0; PRO.opsMarkDirty(); beepSave()
      elseif tx.cursor == 8 then PRO.OPS.meta.srvSec = 0; PRO.opsMarkDirty(); beepSave() end
    elseif tx.menu == "GEBER" and tx.sub == "GAS" then
      if tx.cursor == 3 then GAS.setNotAus(0, GAS.cntrMode)
      elseif tx.cursor == 5 then GAS.setHochlauf(0) end
    elseif tx.menu == "GEBER" and tx.sub == "SEQ" then
      local rows = SEQ.getRowList()
      local r = rows[tx.cursor]
      if r then
        if r.key == "clear" then
          SEQ.removeFromEdgeTx(); beepSave()
        elseif r.key == "extDel" then SEQ.extDelay = 0; SEQ.markDirty()
        elseif r.key == "extRun" then SEQ.extRun = 0; SEQ.markDirty()
        elseif r.key == "retDel" then SEQ.retDelay = 0; SEQ.markDirty()
        elseif r.key == "retRun" then SEQ.retRun = 0; SEQ.markDirty()
        elseif r.key == "doorRun" then SEQ.doorRun = 0; SEQ.markDirty()
        elseif r.key == "motSpin" then SEQ.motSpin = 0; SEQ.markDirty()
        elseif r.key == "motFree" then SEQ.motFree = 0; SEQ.markDirty()
        end
      end
    elseif tx.menu == "GEBER" and tx.sub == "MPOS" then
      local rows = MPOS.getRowList()
      local r = rows[tx.cursor]
      if r then
        if r.key == "clear" then MPOS.removeFromEdgeTx(); beepSave()
        elseif r.key == "slow" then MPOS.slow10 = 0; MPOS.markDirty()
        elseif r.key == "pos" and r.idx then MPOS.pos[r.idx] = 0; MPOS.markDirty() end
      end
    elseif tx.menu == "GEBER" and tx.sub == "TRIM" then
      if tx.cursor >= 4 and tx.cursor <= 7 then
        if PRO.trmZeroAxis(tx.cursor - 3) then beepSave() end
      elseif tx.cursor == 9 then
        for i = 1, 4 do PRO.trmZeroAxis(i) end
        beepSave()
      end
    elseif tx.menu == "SETUP" and tx.sub == "FS" then
      if tx.cursor == 3 then
        FS.setMode(tx.fsModIdx or 0, 1) -- Szybki powrot do Hold
      elseif tx.cursor == 7 then
        for ch = 1, 16 do FS.setChannel(ch, FS.HOLD, true) end
        tx.dirtyFs = true; tx.dirtyFsTick = getTime()
        saveFailsafeConfig()
        beepSave()
      elseif tx.cursor >= 8 and tx.cursor <= 23 then
        local ch = tx.cursor - 7
        local curV = FS.getChannel(ch)
        if curV == 0 then
          FS.setChannel(ch, -100)
        else
          FS.setChannel(ch, 0)
        end
      end
    elseif tx.menu == "SETUP" and tx.sub == "MAGIC_DETAIL" then
      local idx = tx.selMagic
      local ls = etxGetLogicalSwitch(idx)
      local meta = etxGetLsFuncMeta(ls.func)
      if tx.cursor == 2 or tx.cursor == 8 then
        ls.func = LS_FUNC_NONE or 0; ls.v1 = 0; ls.v2 = 0; ls["and"] = 0; ls.delay = 0; ls.duration = 0
        etxSetLogicalSwitch(idx, ls)
        tx.editing = false
        if tx.cursor == 8 then tx.cursor = 2 end
      elseif tx.cursor == 3 and meta.kind == "sw_sw" then
        ls.v1 = 0; etxSetLogicalSwitch(idx, ls)
      elseif tx.cursor == 4 and (meta.kind == "sw_sw" or meta.kind == "src_val") then
        ls.v2 = 0; etxSetLogicalSwitch(idx, ls)
      elseif tx.cursor == 5 then
        ls["and"] = 0; etxSetLogicalSwitch(idx, ls)
      elseif tx.cursor == 6 then
        ls.duration = 0; etxSetLogicalSwitch(idx, ls)
      elseif tx.cursor == 7 then
        ls.delay = 0; etxSetLogicalSwitch(idx, ls)
      end
    elseif tx.menu == "SETUP" and tx.sub == "VARIO" then
      if tx.cursor == 3 then PRO.varioSwId = 0; PRO.markVarioDirty()
      elseif tx.cursor == 4 then PRO.varioSink10 = 0; PRO.markVarioDirty()
      elseif tx.cursor == 5 then PRO.varioDead10 = 0; PRO.markVarioDirty()
      elseif tx.cursor == 8 then PRO.varioMaxAlt = 0; beepSave() end
    elseif tx.menu == "SETUP" and tx.sub == "TRAINER" then
      if tx.cursor == 2 then PRO.TRN.swId = 0; PRO.trnMarkDirty()
      elseif tx.cursor == 8 then PRO.TRN.weight = 100; PRO.trnMarkDirty()
      elseif tx.cursor == 11 then PRO.trnRemoveFromEdgeTx(); beepSave() end
    elseif tx.menu == "SETUP" and tx.sub == "SAFETY_CFG" then
      if tx.cursor == 3 then PRO.CHK.thrMode = 0; PRO.chkMarkDirty()
      elseif tx.cursor >= 5 and tx.cursor <= 8 then PRO.CHK.sw[tx.cursor - 4] = 0; PRO.chkMarkDirty()
      elseif tx.cursor == 11 then
        PRO.CHK.thrMode = 0
        for i = 1, 4 do PRO.CHK.sw[i] = 0 end
        PRO.chkSaveConfig(); beepSave()
      end
    elseif tx.menu == "MIXER" and tx.sub == "ASSIST" then
      local rows = PRO.mxaGetRowList()
      local r = rows[tx.cursor]
      if r then
        local c = PRO.mxaCur()
        if r.key == "sw" or r.key == "dfSw" then c.swId = 0; PRO.mxaMarkDirty()
        elseif r.key == "compW" then c.compW = 0; PRO.mxaMarkDirty()
        elseif r.key == "fm" then c.fmMask = 0; PRO.mxaMarkDirty()
        elseif r.key == "dfW" then c.w1 = GV.invertWeight(c.w1); PRO.mxaMarkDirty()
        elseif r.key == "dfDiff" then
          if GV.decodeParam(c.w2, 0, true) then
            c.w2 = GV.invertParam(c.w2, 0, true)
          else
            c.w2 = (c.w2 == 0) and 35 or 0
          end
          PRO.mxaMarkDirty()
        elseif r.key == "clear" then
          PRO.mxaRemoveLines(PRO.MXA.TAG_BY[PRO.MXA.typeIdx])
          beepSave()
        end
      end
    elseif tx.menu == "MIXER" and tx.sub == "CPG" then
      if tx.cursor == 3 then PRO.cpgApplyPreset(PRO.CPG.preset); beepSave()
      elseif tx.cursor >= 5 and tx.cursor <= 9 then
        local f = PRO.CPG.fmIdx or 0
        local isP = (PRO.CPG.editIdx == 2)
        local cvNum = PRO.cpgCurveNum(isP, f)
        local pts = PRO.cpgRead5P(cvNum)
        local pi = tx.cursor - 4
        pts[pi] = -100 + (pi - 1) * 50
        etxSaveFullCurve(cvNum, pts, (isP and "P" or "G") .. f, true)
      end
    elseif tx.menu == "TIMER" and tx.sub == "RACE" then
      if tx.cursor == 5 then PRO.RACE.swId = 0; PRO.RACE.swPrev = false; PRO.extMarkDirty()
      elseif tx.cursor == 7 or tx.cursor == 8 then PRO.raceReset(); beepSave() end
    elseif tx.menu == "TIMER" and tx.sub == "LOG" then
      if tx.cursor == 4 then
        PRO.LOG.entries = {}
        PRO.logSaveConfig(tx.etxModelName)
        beepSave()
      elseif tx.cursor >= 5 then
        local idx = tx.cursor - 4
        if PRO.LOG.entries[idx] then
          table.remove(PRO.LOG.entries, idx)
          PRO.logSaveConfig(tx.etxModelName)
          beepSave()
        end
      end
    elseif tx.menu == "TIMER" then
      if tx.cursor == 3 then
        if model and model.resetTimer then pcall(model.resetTimer, tx.selTimer - 1) end
      elseif tx.cursor == 11 then
        PRO.modelSec = 0; PRO.saveStats(); beepSave()
      end
    elseif tx.menu == "SPEICHER" and tx.sub == "ROOT" and tx.cursor == 5 then
      PRO.modelSec = 0; PRO.saveStats(); beepSave()
    end

  elseif cmd == "ENTER" then
    if tx.screen == "INFO" then
      if PRO.wkRinging then PRO.wkRinging = false; beepKey(); return end
      if tx.infoIdx == 1 and hasAnyLamp() then clearAlarmLamps(); return end
      if tx.infoIdx == 10 then PRO.mswToggle(PRO.MSW.selTile); return end
      if tx.infoIdx == 11 then PRO.mswRunScene(PRO.MSW.selScene); return end
      if tx.infoIdx == 12 then tx.screen = "MENU"; tx.menu = "TIMER"; tx.sub = "GPS_SCALE"; tx.cursor = 3; return end
      if tx.infoIdx == 13 then PRO.opsToggleCheck(PRO.OPS.chk.selRow); return end
      if tx.infoIdx == 14 then PRO.sailSelectCourse(((PRO.MXA.cfg[10].cIdx or 1) % 4) + 1); return end
      beepKey(); tx.screen = "MENU"; tx.menu = "SETUP"; tx.sub = "ROOT"; tx.cursor = 1
    elseif tx.screen == "MENU" then
      if tx.menu == "MIXER" and tx.sub == "ROOT" and tx.mixMoveMode then
        tx.mixMoveMode = false
        beepSave()
        return
      end
      beepKey()
      if tx.cursor == 1 then
        tx.editing = false
        tx.mixMoveMode = false
        flushPendingSaves(true)
        if tx.menu == "SETUP" and tx.sub == "MAGIC_DETAIL" then
          tx.sub = "MAGIC"; tx.cursor = tx.selMagic + 1
        elseif tx.menu == "SETUP" and tx.sub == "PHASEN_DETAIL" then
          tx.sub = "PHASEN"; tx.cursor = tx.selFm + 5
        elseif tx.menu == "SETUP" and tx.sub == "SF_DETAIL" then
          tx.sub = "SF"; tx.cursor = tx.selSf + 1
        elseif tx.menu == "SETUP" and tx.sub == "GV_DETAIL" then
          tx.sub = "GV"; tx.cursor = tx.selGv + 2
        elseif tx.menu == "SETUP" and tx.sub == "GV" then
          tx.menu = tx.gvReturnMenu or "SETUP"
          tx.sub  = tx.gvReturnSub or "ROOT"
          if tx.menu == "MIXER" and tx.sub == "ASSIST" then tx.cursor = tx.gvReturnCursor or 10
          elseif tx.menu == "MIXER" then tx.cursor = #tx.mixList + 4
          elseif tx.menu == "GEBER" then tx.cursor = #tx.axes + 8
          else tx.cursor = 10 end
        elseif tx.menu == "SETUP" and tx.sub == "FS" then
          tx.menu = tx.fsReturnMenu or "SETUP"
          tx.sub  = tx.fsReturnSub or "ROOT"
          tx.cursor = (tx.menu == "SERVO") and 7 or 11
        elseif tx.menu == "SETUP" and tx.sub == "DIGI" then
          tx.sub = "ROOT"; tx.cursor = 12
        elseif tx.menu == "SETUP" and tx.sub == "VARIO" then
          tx.sub = "ROOT"; tx.cursor = 6
        elseif tx.menu == "SETUP" and tx.sub == "TRAINER" then
          tx.sub = "ROOT"; tx.cursor = 15
        elseif tx.menu == "SETUP" and tx.sub == "SAFETY_CFG" then
          tx.menu   = PRO.CHK.retMenu or "SETUP"
          tx.sub    = PRO.CHK.retSub or "SENDER"
          tx.cursor = PRO.CHK.retCursor or 11
        elseif tx.menu == "SETUP" and tx.sub == "MAPA" then
          tx.menu   = PRO.MAP.retMenu or "SPEICHER"
          tx.sub    = PRO.MAP.retSub or "ROOT"
          tx.cursor = PRO.MAP.retCursor or 7
        elseif tx.menu == "SETUP" and tx.sub == "BAT_MAH" then
          tx.sub = "SENSORIK"; tx.cursor = 7
        elseif tx.menu == "SETUP" and tx.sub == "AUDIT" then
          tx.menu   = PRO.AUD.retMenu or "SPEICHER"
          tx.sub    = PRO.AUD.retSub or "ROOT"
          tx.cursor = PRO.AUD.retCursor or 8
        elseif tx.menu == "SERVO" and tx.sub == "ABGLEICH" then
          SRVOPS.stopClamp()
          tx.sub = "ROOT"; tx.cursor = 2
        elseif tx.menu == "SERVO" and tx.sub == "TESTLAUF" then
          SRVOPS.stopTest()
          tx.sub = "ROOT"; tx.cursor = 4
        elseif tx.menu == "MIXER" and tx.sub == "FM" then
          if tx.fmReturnSub == "GEBER_INP" then
            tx.menu = "GEBER"; tx.sub = "DETAIL"; tx.cursor = 8
          else
            tx.sub = tx.fmReturnSub or "DETAIL"
            tx.cursor = (tx.sub == "ASSIST") and (tx.fmReturnCursor or 2) or 8
          end
        elseif tx.menu == "MIXER" and tx.sub == "CURVE_ED" then
          if tx.cvReturnMenu == "GEBER" then
            tx.menu = "GEBER"; tx.sub = tx.cvReturnSub or "GAS"; tx.cursor = 6
            tx.cvReturnMenu = nil
          else
            tx.sub = tx.cvReturnSub or "ROOT"
            tx.cursor = (tx.sub == "DETAIL") and 10 or (#tx.mixList + 3)
          end
          tx.cvLiveSrcId = nil
        elseif tx.menu == "GEBER" and tx.sub == "GAS" then
          tx.sub = "ROOT"; tx.cursor = #tx.axes + 2
        elseif tx.menu == "GEBER" and tx.sub == "SEQ" then
          tx.sub = "ROOT"; tx.cursor = #tx.axes + 3
        elseif tx.menu == "GEBER" and tx.sub == "MPOS" then
          tx.sub = "ROOT"; tx.cursor = #tx.axes + 4
        elseif tx.menu == "GEBER" and tx.sub == "MSW" then
          tx.sub = "ROOT"; tx.cursor = #tx.axes + 5
        elseif tx.menu == "GEBER" and tx.sub == "DRV_LIM" then
          tx.sub = "ROOT"; tx.cursor = #tx.axes + 6
        elseif tx.menu == "GEBER" and tx.sub == "TRIM" then
          tx.sub = "ROOT"; tx.cursor = #tx.axes + 7
        elseif tx.menu == "SERVO" and tx.sub == "DRV_BAL" then
          tx.sub = "ROOT"; tx.cursor = 8
        elseif tx.menu == "TIMER" and tx.sub == "GPS_SCALE" then
          tx.sub = "ROOT"; tx.cursor = 15
        elseif tx.menu == "SPEICHER" and tx.sub == "OPS_META" then
          tx.sub = "ROOT"; tx.cursor = 9
        elseif tx.menu == "TIMER" and tx.sub == "RACE" then
          tx.sub = "ROOT"; tx.cursor = 13
        elseif tx.menu == "TIMER" and tx.sub == "LOG" then
          tx.sub = "ROOT"; tx.cursor = 14
        elseif tx.menu == "MIXER" and tx.sub == "ASSIST" then
          tx.sub = "ROOT"
          tx.mixList = etxListAllMixes()
          tx.cursor = #tx.mixList + 5
        elseif tx.menu == "MIXER" and tx.sub == "CPG" then
          tx.sub = "ROOT"
          tx.mixList = etxListAllMixes()
          tx.cursor = #tx.mixList + 6
        elseif tx.menu == "MIXER" and tx.sub == "DETAIL" then
          tx.sub = "ROOT"
          tx.mixList = etxListAllMixes()
          local ni = tx.selMixEntry and MIXOP.findListIndex(tx.mixList, tx.selMixEntry.chIdx, tx.selMixEntry.line) or 0
          tx.cursor = (ni > 0) and (ni + 1) or 1
        elseif tx.sub ~= "ROOT" then tx.sub = "ROOT"; tx.cursor = 1
        else tx.screen = "INFO"; tx.menu = "NONE" end
        return
      end

      if tx.menu == "SETUP" and tx.sub == "ROOT" then
        local map = { [2]="LAUT", [3]="MLINK", [4]="PHASEN", [5]="SENSORIK", [6]="VARIO", [7]="GEBERZ", [8]="MAGIC", [9]="SF", [10]="GV", [11]="FS", [12]="DIGI", [13]="SENDER", [14]="BENUTZER", [15]="TRAINER" }
        if map[tx.cursor] then
          tx.sub = map[tx.cursor]; tx.cursor = 1
          if tx.sub == "MAGIC" or tx.sub == "PHASEN" or tx.sub == "SF" or tx.sub == "VARIO" or tx.sub == "TRAINER" then probeMixSourcesAndSwitches() end
          if tx.sub == "TRAINER" then PRO.trnProbe(); tx.cursor = 2 end
          if tx.sub == "BENUTZER" then PRO.probeBackup() end
          if tx.sub == "GV" then
            tx.gvFmIdx = tx.etxFmIdx or 0
            tx.gvReturnMenu = "SETUP"; tx.gvReturnSub = "ROOT"
          elseif tx.sub == "FS" then
            tx.fsModIdx = FS.detectActiveModule()
            tx.fsReturnMenu = "SETUP"; tx.fsReturnSub = "ROOT"
          elseif tx.sub == "DIGI" then
            tx.cursor = 2
          end
        end
      elseif tx.menu == "SETUP" and tx.sub == "DIGI" then
        local s = DIGI.slots[DIGI.selSlot]
        if tx.cursor == 2 then
          DIGI.selSlot = (DIGI.selSlot == 1) and 2 or 1
        elseif tx.cursor == 7 then
          -- Czyszczenie wykonuje REV/CLR
        elseif s.kind == "GV" and tx.cursor == 5 then
          -- Wiersz podgladu aktywnej fazy dla GV
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "SETUP" and tx.sub == "FS" then
        if tx.cursor == 2 then
          tx.fsModIdx = ((tx.fsModIdx or 0) + 1) % 2
        elseif tx.cursor == 4 or tx.cursor == 7 then
          -- Wiersz 4 to podglad zakresu, wiersz 7 wykonuje REV/CLR
        elseif tx.cursor == 5 then
          -- Przejmij biezace pozycje wyjsc CH1..CH16 do tabeli Failsafe
          for ch = 1, 16 do
            local raw = getValue("ch" .. ch) or 0
            local pct = math.max(-100, math.min(100, math.floor((raw / 1024.0) * 100 + 0.5)))
            FS.setChannel(ch, pct, true)
          end
          if FS.getMode(tx.fsModIdx or 0) == 0 then FS.setMode(tx.fsModIdx or 0, 2) end
          tx.dirtyFs = true; tx.dirtyFsTick = getTime()
          saveFailsafeConfig()
          beepSave()
        elseif tx.cursor == 6 then
          -- Ustaw kanal gazu na -100% i wlacz tryb Custom
          local thrCh = SF.detectThrottleChIdx() + 1
          FS.setChannel(thrCh, -100, true)
          FS.setMode(tx.fsModIdx or 0, 2)
          tx.dirtyFs = true; tx.dirtyFsTick = getTime()
          saveFailsafeConfig()
          beepSave()
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "SETUP" and tx.sub == "GV" then
        if tx.cursor == 2 then
          tx.editing = not tx.editing
        elseif tx.cursor >= 3 and tx.cursor <= 11 then
          tx.selGv = tx.cursor - 2
          tx.sub = "GV_DETAIL"; tx.cursor = (tx.gvFmIdx or 0) + 4; tx.editing = false
        end
      elseif tx.menu == "SETUP" and tx.sub == "GV_DETAIL" then
        if tx.cursor == 3 then
          tx.gvStepIdx = (tx.gvStepIdx % #GV.STEPS) + 1
        elseif tx.cursor == 13 then
          local baseVal = GV.getEffective(tx.selGv, 0)
          for f = 1, FM_MAX_COUNT - 1 do
            GV.set(tx.selGv, f, baseVal)
          end
          beepSave()
        else
          tx.editing = not tx.editing
        end
      elseif tx.menu == "SETUP" and tx.sub == "SF" then
        local sIdx = tx.cursor - 1
        if sIdx >= 1 and sIdx <= SF.MAX then
          tx.selSf = sIdx
          tx.sub = "SF_DETAIL"; tx.cursor = 2; tx.editing = false
        end
      elseif tx.menu == "SETUP" and tx.sub == "SF_DETAIL" then
        local idx = tx.selSf
        local cf = SF.get(idx)
        local meta = SF.getFuncMeta(cf.func)
        local clearRow = (meta.kind == "reset") and 6 or ((meta.kind == "other") and 4 or 7)
        if tx.cursor == clearRow then
          -- Czyszczenie slotu wykonuje REV/CLR
        elseif meta.kind == "override" and tx.cursor == 6 then
          cf.active = ((cf.active or 0) == 0) and 1 or 0
          SF.set(idx, cf)
        elseif meta.kind == "reset" and tx.cursor == 5 then
          cf.active = ((cf.active or 0) == 0) and 1 or 0
          SF.set(idx, cf)
        elseif meta.kind == "track" and tx.cursor == 4 then
          openRenameEditor("SF_TRACK", idx, "SETUP", "SF_DETAIL")
        elseif (meta.kind == "track" or meta.kind == "value" or meta.kind == "sound" or meta.kind == "haptic") and tx.cursor == 6 then
          SF.testAction(cf)
        else
          tx.editing = not tx.editing
        end
      elseif tx.menu == "SETUP" and tx.sub == "PHASEN" then
        if tx.cursor == 3 then
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        elseif tx.cursor == 4 then
          PRO.FMV.en = not PRO.FMV.en
          PRO.fmvMarkDirty()
          flushPendingSaves(true)
        elseif tx.cursor >= 5 and tx.cursor <= 13 then
          tx.selFm = tx.cursor - 5
          tx.sub = "PHASEN_DETAIL"; tx.cursor = 3; tx.editing = false
        end
      elseif tx.menu == "SETUP" and tx.sub == "PHASEN_DETAIL" then
        if tx.cursor == 3 then
          openRenameEditor("FM", tx.selFm, "SETUP", "PHASEN_DETAIL")
        elseif tx.cursor == 4 and tx.selFm == 0 then
          -- FM0 jest faza domyslna bez przelacznika
        elseif tx.cursor == 8 then
          openRenameEditor("FM_VOICE", tx.selFm, "SETUP", "PHASEN_DETAIL")
        elseif tx.cursor == 9 then
          local fmv = PRO.fmvGet(tx.selFm)
          if fmv.mode == 0 then playTone(900, 50, 0)
          else PRO.fmvPlay(tx.selFm, false) end
        elseif tx.cursor == 10 then
          -- Reset wykonywany klawiszem REV/CLR
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "SETUP" and tx.sub == "MAGIC" then
        local lIdx = tx.cursor - 1
        if lIdx >= 1 and lIdx <= 16 then
          tx.selMagic = lIdx
          tx.sub = "MAGIC_DETAIL"; tx.cursor = 2; tx.editing = false
        end
      elseif tx.menu == "SETUP" and tx.sub == "LAUT" then
        if tx.cursor == 2 then tx.sounds.tastatur = not tx.sounds.tastatur; markDirtySys()
        elseif tx.cursor == 3 then tx.sounds.drehscheibe = not tx.sounds.drehscheibe; markDirtySys()
        elseif tx.cursor == 4 then tx.sounds.alarmBeep = not tx.sounds.alarmBeep; markDirtySys()
        elseif tx.cursor == 5 then tx.sounds.vibAlarm = not tx.sounds.vibAlarm; markDirtySys() end
      elseif tx.menu == "SETUP" and tx.sub == "MLINK" then
        if tx.cursor == 2 then tx.rangeTest = not tx.rangeTest
        elseif tx.cursor == 5 then probeTelemetrySensors(); probeMixSourcesAndSwitches(); beepSave()
        elseif tx.cursor == 6 then tx.screen = "INFO"; tx.infoIdx = 9 end
      elseif tx.menu == "SETUP" and tx.sub == "SENSORIK" then
        if tx.cursor == 7 then tx.sub = "BAT_MAH"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == 8 then tx.alarmTestEnd = getTime() + 300; playTone(1800, 80, 0)
        elseif tx.cursor == 9 then clearAlarmLamps()
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "SETUP" and tx.sub == "BAT_MAH" then
        if tx.cursor == 2 then PRO.BAT.en = not PRO.BAT.en; PRO.extMarkDirty()
        elseif tx.cursor == 9 or tx.cursor == 10 then PRO.batResetUsed(); beepSave()
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "SETUP" and tx.sub == "AUDIT" then
        if tx.cursor == 2 then PRO.audRun(); beepSave() end
      elseif tx.menu == "SETUP" and tx.sub == "VARIO" then
        if tx.cursor == 2 then PRO.varioEn = not PRO.varioEn; PRO.markVarioDirty()
        elseif tx.cursor == 6 then PRO.varioTone = not PRO.varioTone; PRO.markVarioDirty()
        elseif tx.cursor == 8 then PRO.varioMaxAlt = 0; beepSave()
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "SETUP" and tx.sub == "GEBERZ" then
        if tx.cursor == 8 then
          probeMixSourcesAndSwitches()
          PRO.MAP.retMenu = "SETUP"; PRO.MAP.retSub = "GEBERZ"; PRO.MAP.retCursor = 8
          PRO.mapBuild()
          tx.sub = "MAPA"; tx.cursor = 3; tx.editing = false
        end
      elseif tx.menu == "SETUP" and tx.sub == "SENDER" then
        if tx.cursor == 4 then tx.hdMenuRows = (tx.hdMenuRows == 8) and 6 or 8; markDirtySys()
        elseif tx.cursor == 5 then tx.hdSensPerPage = (tx.hdSensPerPage == 6) and 4 or 6; markDirtySys()
        elseif tx.cursor == 6 then
          tx.hdFontCompact = not tx.hdFontCompact
          GFX.compact = tx.hdFontCompact
          GFX.setViewport(GFX.ox, GFX.oy, GFX.w, GFX.h)
          markDirtySys()
        elseif tx.cursor == 9 then PRO.pinEn = not PRO.pinEn; markDirtySys()
        elseif tx.cursor == 10 then PRO.openPinScreen("SET")
        elseif tx.cursor == 11 then
          probeMixSourcesAndSwitches()
          PRO.CHK.retMenu = "SETUP"; PRO.CHK.retSub = "SENDER"; PRO.CHK.retCursor = 11
          tx.sub = "SAFETY_CFG"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == 12 then saveSystemConfig(); beepSave()
        elseif tx.cursor == 13 then tx.screen = "CONFIRM_RESET"
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "SETUP" and tx.sub == "SAFETY_CFG" then
        if tx.cursor == 2 then tx.safetyBoot = not tx.safetyBoot; markDirtySys()
        elseif tx.cursor == 4 then PRO.CHK.autoPass = not PRO.CHK.autoPass; PRO.chkMarkDirty()
        elseif tx.cursor == 9 then
          PRO.chkCaptureCurrent(); beepSave()
        elseif tx.cursor == 10 then
          PRO.openSafetyScreen("SETUP", "SAFETY_CFG", 10)
        elseif tx.cursor == 11 then
          -- Czyszczenie wykonuje REV/CLR
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "SETUP" and tx.sub == "MAPA" then
        if tx.cursor == 2 then
          PRO.MAP.filterIdx = (PRO.MAP.filterIdx % 4) + 1
        end
      elseif tx.menu == "SETUP" and tx.sub == "TRAINER" then
        if tx.cursor >= 4 and tx.cursor <= 7 then
          local ax = tx.cursor - 3
          PRO.TRN.en[ax] = not PRO.TRN.en[ax]
          PRO.trnMarkDirty()
        elseif tx.cursor == 10 then
          if PRO.trnApplyToEdgeTx() then
            PRO.saveTrnConfig()
            beepSave()
          end
        elseif tx.cursor == 11 then
          -- Usuwanie wykonuje REV/CLR
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "SETUP" and tx.sub == "BENUTZER" then
        if tx.cursor == 2 then
          tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end
        elseif tx.cursor == 4 then
          local okExp = PRO.exportFullProfile()
          if okExp then beepSave() else playTone(300, 150, 0) end
        elseif tx.cursor == 5 then
          if PRO.probeBackup() > 0 then tx.screen = "CONFIRM_IMP"
          else playTone(300, 120, 0) end
        elseif tx.cursor == 6 then
          tx.screen = "CONFIRM_RESET"
        end
      elseif tx.menu == "GEBER" and tx.sub == "ROOT" then
        if tx.cursor == (#tx.axes + 2) then
          probeMixSourcesAndSwitches()
          tx.sub = "GAS"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == (#tx.axes + 3) then
          probeMixSourcesAndSwitches()
          SEQ.ensureDefaults()
          tx.sub = "SEQ"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == (#tx.axes + 4) then
          probeMixSourcesAndSwitches()
          tx.sub = "MPOS"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == (#tx.axes + 5) then
          probeMixSourcesAndSwitches()
          tx.sub = "MSW"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == (#tx.axes + 6) then
          probeMixSourcesAndSwitches()
          tx.sub = "DRV_LIM"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == (#tx.axes + 7) then
          PRO.TRM.fmIdx = tx.etxFmIdx or 0
          tx.sub = "TRIM"; tx.cursor = 4; tx.editing = false
        elseif tx.cursor == (#tx.axes + 8) then
          tx.gvFmIdx = tx.etxFmIdx or 0
          tx.gvReturnMenu = "GEBER"; tx.gvReturnSub = "ROOT"
          tx.menu = "SETUP"; tx.sub = "GV"; tx.cursor = 3; tx.editing = false
        else
          probeMixSourcesAndSwitches()
          tx.selAxis = math.min(#tx.axes, tx.cursor - 1)
          local ax = tx.axes[tx.selAxis]
          local inpIdx = ax and etxFindInputForStick(ax.src) or nil
          tx.selInpLine = inpIdx and PRO.inpGetActiveLine(inpIdx) or 0
          tx.sub = "DETAIL"; tx.cursor = 4; tx.editing = false
        end
      elseif tx.menu == "GEBER" and tx.sub == "DETAIL" then
        local a = tx.axes[tx.selAxis]
        local inpIdx = a and etxFindInputForStick(a.src) or nil
        if tx.cursor == 8 and inpIdx then
          tx.fmReturnSub = "GEBER_INP"
          tx.menu = "MIXER"; tx.sub = "FM"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == 9 and inpIdx then
          local okA, newLn = PRO.inpAddLine(inpIdx, tx.selInpLine or 0)
          if okA then tx.selInpLine = newLn; beepSave() end
        elseif tx.cursor == 10 and inpIdx then
          local okM, newLn = PRO.inpMoveLineUp(inpIdx, tx.selInpLine or 0)
          if okM then tx.selInpLine = newLn; beepSave() end
        elseif tx.cursor == 11 then
          -- Usuwanie linii wykonuje REV/CLR
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "GEBER" and tx.sub == "MSW" then
        local fi = math.max(1, math.min(PRO.MSW.count, PRO.MSW.selCfg or 1))
        local it = PRO.MSW.items[fi]
        if tx.cursor == 2 then
          tx.screen = "INFO"; tx.infoIdx = 10; tx.editing = false
        elseif tx.cursor == 3 then
          PRO.MSW.count = (PRO.MSW.count == 8) and 16 or 8
          if PRO.MSW.selCfg > PRO.MSW.count then PRO.MSW.selCfg = PRO.MSW.count end
          PRO.mswMarkDirty()
        elseif tx.cursor == 8 and it then
          openRenameEditor("MSW", fi, "GEBER", "MSW")
        elseif tx.cursor == 9 and it then
          it.mode = (it.mode == 1) and 0 or 1; it.momEnd = 0; PRO.mswMarkDirty()
        elseif tx.cursor == 14 then
          PRO.mswToggle(fi)
        elseif tx.cursor == 15 or tx.cursor == 16 then
          -- Akcje masowe wykonuje REV/CLR
        elseif tx.cursor == 17 then
          tx.screen = "INFO"; tx.infoIdx = 11; tx.editing = false
        elseif tx.cursor == 19 then
          openRenameEditor("MSW_SC", PRO.MSW.selScene, "GEBER", "MSW")
        elseif tx.cursor == 22 then
          PRO.mswCaptureScene(PRO.MSW.selScene)
        elseif tx.cursor == 23 then
          PRO.mswRunScene(PRO.MSW.selScene)
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "GEBER" and tx.sub == "DRV_LIM" then
        if tx.cursor == 2 then PRO.DRV.lim.en = not PRO.DRV.lim.en; PRO.drvMarkDirty()
        elseif tx.cursor == 7 then PRO.drvToggleCruise()
        elseif tx.cursor == 8 then if PRO.drvApplyLim() then PRO.drvSaveConfig(); beepSave() end
        elseif tx.cursor == 9 then -- REV/CLR usuwa
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "GEBER" and tx.sub == "GAS" then
        if tx.cursor == 4 then
          GAS.cntrMode = not GAS.cntrMode
          local curSw = GAS.getNotAusInfo()
          if curSw ~= 0 then GAS.setNotAus(curSw, GAS.cntrMode) end
        elseif tx.cursor == 6 then
          GAS.openGasCurve9P()
        else
          tx.editing = not tx.editing
        end
      elseif tx.menu == "GEBER" and tx.sub == "SEQ" then
        local rows = SEQ.getRowList()
        local r = rows[tx.cursor]
        if r then
          if r.key == "doorClose" then
            SEQ.doorClose = not SEQ.doorClose; SEQ.markDirty()
          elseif r.key == "apply" then
            if SEQ.applyToEdgeTx() then
              SEQ.saveAdvConfig()
              beepSave()
            end
          elseif r.key == "clear" then
            -- Usuwanie wykonuje REV/CLR
          else
            tx.editing = not tx.editing
            if not tx.editing then flushPendingSaves(true) end
          end
        end
      elseif tx.menu == "GEBER" and tx.sub == "MPOS" then
        local rows = MPOS.getRowList()
        local r = rows[tx.cursor]
        if r then
          if r.key == "apply" then
            if MPOS.applyToEdgeTx() then
              SEQ.saveAdvConfig()
              beepSave()
            end
          elseif r.key == "clear" then
            -- Usuwanie wykonuje REV/CLR
          else
            tx.editing = not tx.editing
            if not tx.editing then flushPendingSaves(true) end
          end
        end
      elseif tx.menu == "GEBER" and tx.sub == "TRIM" then
        if tx.cursor == 3 then
          PRO.TRM.stepIdx = (PRO.TRM.stepIdx % 4) + 1
          markDirtySys()
        elseif tx.cursor == 8 then
          if PRO.trmTransferAll() > 0 then beepSave() else playTone(300, 120, 0) end
        elseif tx.cursor == 9 then
          -- Zerowanie wykonuje REV/CLR
        else
          tx.editing = not tx.editing
          if not tx.editing then flushPendingSaves(true) end
        end
      elseif tx.menu == "MIXER" and tx.sub == "ROOT" then
        local mIdx = tx.cursor - 1
        if tx.mixList[mIdx] then
          tx.selMixEntry = tx.mixList[mIdx]
          tx.sub = "DETAIL"; tx.cursor = 1; tx.editing = false
        elseif tx.cursor == (#tx.mixList + 2) then
          -- Otworz kreator nowego miksera z wyborem kanalu, zrodla, nazwy, wagi, trybu i przelacznika
          tx.addMix.ch = tx.selServo
          if tx.addMix.srcIdx < 1 or tx.addMix.srcIdx > #MIX_SOURCES then tx.addMix.srcIdx = 1 end
          local srcObj = MIX_SOURCES[tx.addMix.srcIdx]
          tx.addMix.name = srcObj and srcObj.label or "MIX"
          tx.addMix.customName = false
          tx.addMix.weight = 100
          tx.addMix.mpx = 0
          tx.addMix.swIdx = 1
          tx.addMix.fmMask = 0
          tx.sub = "ADD"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == (#tx.mixList + 3) then
          tx.cvReturnMenu = nil
          tx.cvReturnSub = "ROOT"
          tx.cvLiveSrcId = nil
          tx.sub = "CURVE_ED"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == (#tx.mixList + 4) then
          tx.gvFmIdx = tx.etxFmIdx or 0
          tx.gvReturnMenu = "MIXER"; tx.gvReturnSub = "ROOT"
          tx.menu = "SETUP"; tx.sub = "GV"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == (#tx.mixList + 5) then
          probeMixSourcesAndSwitches()
          tx.sub = "ASSIST"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == (#tx.mixList + 6) then
          tx.sub = "CPG"; tx.cursor = 2; tx.editing = false
        end
      elseif tx.menu == "MIXER" and tx.sub == "CPG" then
        if tx.cursor == 4 then PRO.CPG.editIdx = (PRO.CPG.editIdx == 1) and 2 or 1
        elseif tx.cursor == 12 then if PRO.cpgBindToEdgeTx() then beepSave() end
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "MIXER" and tx.sub == "ASSIST" then
        local rows = PRO.mxaGetRowList()
        local r = rows[tx.cursor]
        if r then
          local c = PRO.mxaCur()
          if r.key == "dfPol" then
            c.mir = not c.mir; PRO.mxaMarkDirty()
          elseif r.key == "clMode" then
            c.mode = ((c.mode or 1) == 1) and 2 or 1; PRO.mxaMarkDirty()
          elseif r.key == "clCopyOut" then
            c.copyOut = not c.copyOut; PRO.mxaMarkDirty()
          elseif r.key == "ztAxis" then
            c.steerIdx = ((c.steerIdx or 1) == 1) and 2 or 1; PRO.mxaMarkDirty()
          elseif r.key == "ztRevB" then
            c.revB = not c.revB; PRO.mxaMarkDirty()
          elseif r.key == "swOpen" then
            tx.screen = "INFO"; tx.infoIdx = 14; tx.editing = false
          elseif r.key == "fm" then
            tx.fmReturnSub = "ASSIST"
            tx.fmReturnCursor = tx.cursor
            tx.sub = "FM"; tx.cursor = 3; tx.editing = false
          elseif r.key == "dfGvEd" then
            tx.gvFmIdx = tx.etxFmIdx or 0
            tx.gvReturnMenu = "MIXER"; tx.gvReturnSub = "ASSIST"; tx.gvReturnCursor = tx.cursor
            local isGvD, gvD = GV.decodeParam(c.w2, 0, true)
            local isGvW, gvW = GV.decodeParam(c.w1, 100, false)
            if isGvD then
              tx.selGv = gvD
              tx.menu = "SETUP"; tx.sub = "GV_DETAIL"; tx.cursor = (tx.etxFmIdx or 0) + 4; tx.editing = false
            elseif isGvW then
              tx.selGv = gvW
              tx.menu = "SETUP"; tx.sub = "GV_DETAIL"; tx.cursor = (tx.etxFmIdx or 0) + 4; tx.editing = false
            else
              tx.menu = "SETUP"; tx.sub = "GV"; tx.cursor = 3; tx.editing = false
            end
          elseif r.key == "apply" then
            if PRO.mxaApplyToEdgeTx() then beepSave() end
          elseif r.key == "clear" then
            -- Usuwanie wykonuje REV/CLR
          else
            tx.editing = not tx.editing
            if not tx.editing then flushPendingSaves(true) end
          end
        end
      elseif tx.menu == "MIXER" and tx.sub == "ADD" then
        if tx.cursor == 4 then
          openRenameEditor("MIX_ADD", tx.addMix.ch, "MIXER", "ADD")
        elseif tx.cursor == 8 then
          tx.fmReturnSub = "ADD"
          tx.sub = "FM"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == 9 then
          local srcObj = MIX_SOURCES[tx.addMix.srcIdx]
          local swObj  = MIX_SWITCHES[tx.addMix.swIdx]
          if srcObj then
            local nm = (tx.addMix.name and #tx.addMix.name > 0) and tx.addMix.name or srcObj.label
            local okAdd, newLine = etxInsertCustomMix(
              tx.addMix.ch - 1,
              srcObj.id,
              tx.addMix.weight,
              tx.addMix.mpx,
              swObj and swObj.id or 0,
              nm,
              tx.addMix.fmMask or 0
            )
            if okAdd then
              tx.selServo = tx.addMix.ch
              tx.selMixEntry = { ch = tx.addMix.ch, chIdx = tx.addMix.ch - 1, line = newLine }
              beepSave()
              tx.sub = "DETAIL"; tx.cursor = 1; tx.editing = false
            end
          end
        else
          tx.editing = not tx.editing
        end
      elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.cursor == 2 then
        openRenameEditor("MIX", tx.selMixEntry and tx.selMixEntry.ch or 1, "MIXER", "DETAIL")
      elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.cursor == 8 then
        tx.fmReturnSub = "DETAIL"
        tx.sub = "FM"; tx.cursor = 3; tx.editing = false
      elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.cursor == 10 then
        local e = tx.selMixEntry
        tx.cvLiveSrcId = nil
        if e then
          local okm, mx = pcall(model.getMix, e.chIdx, e.line)
          if okm and mx then
            tx.cvLiveSrcId = mx.source
            if (mx.curveType or 0) == 3 then
              local absCv = math.abs(math.floor(mx.curveValue or 0))
              if absCv >= 1 and absCv <= MIX_CV_MAX then tx.selCurve = absCv end
            end
          end
        end
        tx.cvReturnMenu = nil
        tx.cvReturnSub = "DETAIL"
        tx.sub = "CURVE_ED"; tx.cursor = 7; tx.editing = false
      elseif tx.menu == "MIXER" and tx.sub == "DETAIL" and tx.cursor >= 15 and tx.cursor <= 18 then
        local e = tx.selMixEntry
        if e then
          if tx.cursor == 15 then
            local okMv, nCh, nLn = MIXOP.move(e.chIdx, e.line, -1)
            if okMv then
              tx.selMixEntry = { ch = nCh + 1, chIdx = nCh, line = nLn }
              beepSave()
            end
          elseif tx.cursor == 16 then
            local okMv, nCh, nLn = MIXOP.move(e.chIdx, e.line, 1)
            if okMv then
              tx.selMixEntry = { ch = nCh + 1, chIdx = nCh, line = nLn }
              beepSave()
            end
          elseif tx.cursor == 17 then
            local okDup, nCh, nLn = MIXOP.duplicate(e.chIdx, e.line)
            if okDup then
              tx.selMixEntry = { ch = nCh + 1, chIdx = nCh, line = nLn }
              beepSave()
            end
          end
          -- cursor 18 (Usun mikser) wywoluje wylacznie klawisz REV/CLR
        end
      elseif tx.menu == "MIXER" and tx.sub == "CURVE_ED" then
        if tx.cursor == 3 then
          openRenameEditor("CURVE", tx.selCurve, "MIXER", "CURVE_ED")
        elseif tx.cursor == 5 then
          local yArr, cvNm, isSm = etxReadCurveData(tx.selCurve)
          etxSaveFullCurve(tx.selCurve, yArr, cvNm, not isSm)
        else
          tx.editing = not tx.editing
        end
      elseif tx.menu == "MIXER" and tx.sub == "FM" then
        local function applyFmMask(newMask)
          if tx.fmReturnSub == "ADD" then
            tx.addMix.fmMask = newMask
          elseif tx.fmReturnSub == "ASSIST" then
            PRO.mxaCur().fmMask = newMask
            PRO.mxaMarkDirty()
          elseif tx.fmReturnSub == "GEBER_INP" then
            local a = tx.axes[tx.selAxis]
            local inpIdx = a and etxFindInputForStick(a.src) or nil
            local ln, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
            if inpIdx and inp then
              inp.flightModes = newMask
              etxSaveInput(inpIdx, inp, ln)
            end
          elseif tx.selMixEntry then
            local e = tx.selMixEntry
            local okm, mx = pcall(model.getMix, e.chIdx, e.line)
            if okm and mx then
              mx.flightModes = newMask
              etxSaveMix(e.chIdx, e.line, mx)
            end
          end
        end
        local curMask = 0
        if tx.fmReturnSub == "ADD" then
          curMask = tx.addMix.fmMask or 0
        elseif tx.fmReturnSub == "ASSIST" then
          curMask = PRO.mxaCur().fmMask or 0
        elseif tx.fmReturnSub == "GEBER_INP" then
          local a = tx.axes[tx.selAxis]
          local inpIdx = a and etxFindInputForStick(a.src) or nil
          local _, inp = PRO.inpGetLine(inpIdx, tx.selInpLine or 0)
          curMask = (inp and inp.flightModes) or 0
        elseif tx.selMixEntry then
          local okm, mx = pcall(model.getMix, tx.selMixEntry.chIdx, tx.selMixEntry.line)
          if okm and mx then curMask = mx.flightModes or 0 end
        end
        if tx.cursor == 2 then
          applyFmMask(0)
        elseif tx.cursor >= 3 and tx.cursor <= 11 then
          applyFmMask(etxFmMaskToggle(curMask, tx.cursor - 3))
        elseif tx.cursor == 12 then
          applyFmMask(etxFmMaskInvert(curMask))
        end
      elseif tx.menu == "SERVO" and tx.sub == "ROOT" then
        if tx.cursor == 2 then tx.sub = "ABGLEICH"; tx.cursor = 1
        elseif tx.cursor == 3 then tx.sub = "ZUORD"; tx.cursor = 1
        elseif tx.cursor == 4 then
          SRVOPS.stopAll()
          SRVOPS.testChIdx = tx.selServo - 1
          tx.sub = "TESTLAUF"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == 5 then tx.screen = "INFO"; tx.infoIdx = 8
        elseif tx.cursor == 6 then tx.screen = "INFO"; tx.infoIdx = 7
        elseif tx.cursor == 7 then
          tx.fsModIdx = FS.detectActiveModule()
          tx.fsReturnMenu = "SERVO"; tx.fsReturnSub = "ROOT"
          tx.menu = "SETUP"; tx.sub = "FS"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == 8 then
          tx.sub = "DRV_BAL"; tx.cursor = 2; tx.editing = false
        end
      elseif tx.menu == "SERVO" and tx.sub == "DRV_BAL" then
        if tx.cursor == 8 then PRO.DRV.bal.bindOut = not PRO.DRV.bal.bindOut; PRO.drvMarkDirty()
        elseif tx.cursor == 9 then if PRO.drvApplyBal() then PRO.drvSaveConfig(); beepSave() end
        elseif tx.cursor == 10 then -- REV/CLR
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "SERVO" and tx.sub == "TESTLAUF" then
        if tx.cursor == 5 then
          if SRVOPS.toggleTest() then beepSave() end
        elseif tx.cursor == 6 then
          -- Wiersz tylko do podgladu wyjscia live
        else
          tx.editing = not tx.editing
        end
      elseif tx.menu == "SERVO" and tx.sub == "ABGLEICH" and tx.cursor == 3 then
        openRenameEditor("SERVO", tx.selServo, "SERVO", "ABGLEICH")
      elseif tx.menu == "TIMER" and tx.sub == "RACE" then
        if tx.cursor == 6 then PRO.RACE.autoLog = not PRO.RACE.autoLog; PRO.extMarkDirty()
        elseif tx.cursor == 7 then PRO.raceToggleStart()
        elseif tx.cursor == 8 then PRO.raceReset(); beepSave()
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "TIMER" and tx.sub == "LOG" then
        if tx.cursor == 2 then
          PRO.LOG.autoSave = not PRO.LOG.autoSave; markDirtySys()
        elseif tx.cursor == 3 then
          PRO.logSaveManual(); beepSave()
        end
      elseif tx.menu == "TIMER" then
        if tx.cursor == 8 then PRO.wkEn = not PRO.wkEn; PRO.wkRinging = false; markDirtySys()
        elseif tx.cursor == 11 or tx.cursor == 12 then
          -- Nalot modelu kasuje REV/CLR, czas radia jest tylko do odczytu
        elseif tx.cursor == 13 then
          probeMixSourcesAndSwitches()
          tx.sub = "RACE"; tx.cursor = 7; tx.editing = false
        elseif tx.cursor == 14 then
          tx.sub = "LOG"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == 15 then
          tx.sub = "GPS_SCALE"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == 16 then
          tx.screen = "INFO"; tx.infoIdx = 9; tx.editing = false
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "TIMER" and tx.sub == "GPS_SCALE" then
        if tx.cursor == 2 then tx.screen = "INFO"; tx.infoIdx = 12; tx.editing = false
        elseif tx.cursor == 8 then PRO.opsResetVmax(); beepSave()
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "SPEICHER" and tx.sub == "ROOT" then
        if tx.cursor == 3 then openRenameEditor("MODEL", 1, "SPEICHER", "ROOT")
        elseif tx.cursor == 4 then tx.sub = "VORLAGEN"; tx.cursor = 1
        elseif tx.cursor == 5 then
          -- Nalot modelu kasuje REV/CLR
        elseif tx.cursor == 6 then
          probeMixSourcesAndSwitches()
          PRO.CHK.retMenu = "SPEICHER"; PRO.CHK.retSub = "ROOT"; PRO.CHK.retCursor = 6
          tx.menu = "SETUP"; tx.sub = "SAFETY_CFG"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == 7 then
          probeMixSourcesAndSwitches()
          PRO.MAP.retMenu = "SPEICHER"; PRO.MAP.retSub = "ROOT"; PRO.MAP.retCursor = 7
          PRO.mapBuild()
          tx.menu = "SETUP"; tx.sub = "MAPA"; tx.cursor = 3; tx.editing = false
        elseif tx.cursor == 8 then
          PRO.AUD.retMenu = "SPEICHER"; PRO.AUD.retSub = "ROOT"; PRO.AUD.retCursor = 8
          PRO.audRun(); tx.menu = "SETUP"; tx.sub = "AUDIT"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == 9 then
          tx.sub = "OPS_META"; tx.cursor = 2; tx.editing = false
        elseif tx.cursor == 10 then saveSystemConfig(); beepSave() end
      elseif tx.menu == "SPEICHER" and tx.sub == "OPS_META" then
        if tx.cursor == 2 then tx.screen = "INFO"; tx.infoIdx = 13; tx.editing = false
        elseif tx.cursor == 4 then openRenameEditor("OPS_PACK", 1, "SPEICHER", "OPS_META")
        elseif tx.cursor == 5 then openRenameEditor("OPS_BAL", 1, "SPEICHER", "OPS_META")
        elseif tx.cursor == 6 then openRenameEditor("OPS_PROP", 1, "SPEICHER", "OPS_META")
        elseif tx.cursor >= 10 and tx.cursor <= 15 then openRenameEditor("OPS_CHK", tx.cursor - 9, "SPEICHER", "OPS_META")
        elseif tx.cursor == 7 or tx.cursor == 8 then -- REV/CLR zeruje
        else tx.editing = not tx.editing; if not tx.editing then flushPendingSaves(true) end end
      elseif tx.menu == "SPEICHER" and tx.sub == "VORLAGEN" then
        local tplName = tx.templates[tx.cursor - 1]
        if tplName then tx.tplTarget = tplName; tx.screen = "CONFIRM_TPL" end
      else
        tx.editing = not tx.editing
        if not tx.editing then flushPendingSaves(true) end
      end
    end
  end
end

-- ============================================================================
-- INICJALIZACJA I GLOWNA PETLA RENDEROWANIA
-- ============================================================================
local function init()
  HW.probe()
  tx.etxVer, tx.etxRadio = etxGetRadioInfo()
  tx.txBatMin, tx.txBatMax, tx.txBatWarn = etxGetBattSpec()
  tx.etxModelName = etxGetModelName()
  tx.sessionStartTick = getTime()
  tx.fsModIdx = FS.detectActiveModule()
  loadFailsafeConfig(tx.etxModelName)
  loadDigiConfig(tx.etxModelName)
  probeTelemetrySensors()
  SF.initDefs()
  probeMixSourcesAndSwitches()
  MPOS.refreshSwitchNames()
  buildLogicalSwitchFuncs()
  GAS.init()
  SEQ.loadAdvConfig(tx.etxModelName)
  SEQ.ensureDefaults()
  PRO.loadVarioConfig(tx.etxModelName)
  PRO.loadTrnConfig(tx.etxModelName)
  PRO.trnProbe()
  PRO.mxaLoadConfig(tx.etxModelName)
  PRO.fmvLoadConfig(tx.etxModelName)
  PRO.chkLoadConfig(tx.etxModelName)
  PRO.logLoadConfig(tx.etxModelName)
  if PRO.mswLoadConfig then PRO.mswLoadConfig(tx.etxModelName) end
  if PRO.extLoadConfig then PRO.extLoadConfig(tx.etxModelName) end
  if PRO.drvLoadConfig then PRO.drvLoadConfig(tx.etxModelName) end
  if PRO.opsLoadConfig then PRO.opsLoadConfig(tx.etxModelName) end
  if PRO.grpResetAll then PRO.grpResetAll() end
  PRO.MAP.dirty = true
  PRO.loadStats(tx.etxModelName)
  PRO.probeBackup()
  SRVOPS.cleanupAllTags()
  DIGI.syncLastRaw()

  local hasSys = loadSystemConfig()
  GFX.compact = tx.hdFontCompact
  GFX.setViewport(GFX.ox, GFX.oy, GFX.w, GFX.h)
  if not hasSys then
    tx.firstBootLang = true; tx.langSkipped = false; tx.langCursor = 2
  else
    tx.firstBootLang = false; tx.langSkipped = false
  end
  tx.bootTick = getTime()
  if tx.sounds.startup then playTone(880, 70, 0); playTone(1320, 110, 0) end
end

local function run(event, touchState)
  local out = updateLiveEdgeTxData()
  tx.holdEnter = (event == EVT_ENTER_LONG)

  if EVT_ENTER_LONG and event == EVT_ENTER_LONG and tx.screen == "RENAME" then
    commitRename()
  elseif (EVT_VIRTUAL_NEXT and event == EVT_VIRTUAL_NEXT) or (EVT_ROT_RIGHT and event == EVT_ROT_RIGHT) then handleButton("PLUS")
  elseif (EVT_VIRTUAL_PREV and event == EVT_VIRTUAL_PREV) or (EVT_ROT_LEFT and event == EVT_ROT_LEFT) then handleButton("MINUS")
  elseif EVT_VIRTUAL_ENTER and event == EVT_VIRTUAL_ENTER then handleButton("ENTER")
  elseif EVT_VIRTUAL_EXIT and event == EVT_VIRTUAL_EXIT then
    if tx.screen == "LANG_SELECT" or (tx.screen == "PIN_LOCK" and PRO.pinMode == "UNLOCK") then
      -- Na SELECT LANGUAGE i PIN UNLOCK nie mozna wyjsc przez EXIT
    elseif tx.screen == "PIN_LOCK" and PRO.pinMode == "SET" then
      tx.screen = "MENU"; tx.menu = "SETUP"; tx.sub = "SENDER"
    elseif tx.screen == "SAFETY" then
      if PRO.CHK.retMenu then beepKey(); PRO.leaveSafetyScreen()
      else handleButton("ENTER") end
    elseif tx.screen == "RENAME" or tx.screen == "CONFIRM_RESET" or tx.screen == "CONFIRM_TPL" or tx.screen == "CONFIRM_IMP" then
      tx.screen = "MENU"
    else
      flushPendingSaves(true)
      if tx.screen == "MENU" and DIGI.arming then
        DIGI.arming = false; DIGI.armTarget = nil; beepKey()
      elseif tx.screen == "MENU" and tx.menu == "MIXER" and tx.sub == "ROOT" and tx.mixMoveMode then
        tx.mixMoveMode = false; beepKey()
      elseif tx.screen == "MENU" then tx.cursor = 1; handleButton("ENTER") else tx.infoIdx = 1 end
    end
  end

  if EVT_TOUCH_TAP and event == EVT_TOUCH_TAP and touchState then
    local x, y = GFX.toVirtualTouch(touchState.x, touchState.y)
    if y >= 192 and y < 211 and hasAnyLamp() then
      clearAlarmLamps()
    elseif y >= 211 and y < 240 then
      local isModal = (tx.screen == "LANG_SELECT" or tx.screen == "BOOT" or tx.screen == "RENAME" or tx.screen == "CONFIRM_RESET" or tx.screen == "CONFIRM_TPL" or tx.screen == "CONFIRM_IMP" or tx.screen == "PIN_LOCK" or tx.screen == "SAFETY")
      if not isModal then
        local idx = math.floor((x - 6) / 78) + 1
        local menus = { "SETUP", "GEBER", "MIXER", "SERVO", "TIMER", "SPEICHER" }
        local m = menus[idx]
        if m then
          beepKey(); flushPendingSaves(true); tx.mixMoveMode = false; DIGI.arming = false; SRVOPS.stopAll()
          if tx.screen == "MENU" and tx.menu == m then
            tx.cursor = 1; handleButton("ENTER")
          else
            tx.screen = "MENU"; tx.menu = m; tx.sub = "ROOT"; tx.cursor = 1; tx.editing = false
          end
        end
      end
    elseif y >= 240 then
      if x < 91 then handleButton("AUFSCH")
      elseif x < 178 then handleButton("REVCLR")
      elseif x < 309 then handleButton("ENTER")
      elseif x < 392 then handleButton("MINUS")
      else handleButton("PLUS") end
    elseif y < 192 then
      if tx.screen == "LANG_SELECT" then
        local row = math.floor((y - (LCD_Y + 38)) / 24) + 1
        if row >= 1 and row <= #LANG_SELECT_ITEMS then tx.langCursor = row; confirmLangSelection() end
      elseif tx.screen == "RENAME" then
        if y >= LCD_Y + 42 and y <= LCD_Y + 76 then
          local maxLen = tx.renameMaxLen or 15
          local cellW = (maxLen <= 6) and 38 or ((maxLen <= 10) and 36 or ((maxLen <= 15) and 26 or 23))
          local startX = LCD_CX - math.floor((maxLen * cellW) / 2)
          local col = math.floor((x - startX) / cellW) + 1
          if col >= 1 and col <= maxLen then tx.renamePos = col; beepKey() end
        elseif y >= LCD_Y + 90 and y <= LCD_Y + 124 then
          if x >= LCD_CX - 145 and x <= LCD_CX - 5 then commitRename()
          elseif x >= LCD_CX + 15 and x <= LCD_CX + 115 then beepKey(); tx.screen = "MENU" end
        end
      elseif tx.screen == "PIN_LOCK" then
        if y >= LCD_Y + 44 and y <= LCD_Y + 88 then
          local cellW = 46
          local startX = LCD_CX - (2 * cellW)
          local col = math.floor((x - startX) / cellW) + 1
          if col >= 1 and col <= 4 then PRO.pinPos = col; beepKey() end
        elseif PRO.pinMode == "SET" and y >= LCD_Y + 94 and y <= LCD_Y + 124 then
          if x >= LCD_CX - 135 and x <= LCD_CX - 10 then
            for i = 1, 4 do PRO.pinCode[i] = PRO.pinInput[i] or 0 end
            saveSystemConfig(); beepSave()
            tx.screen = "MENU"; tx.menu = "SETUP"; tx.sub = "SENDER"; tx.cursor = 10
          elseif x >= LCD_CX + 10 and x <= LCD_CX + 135 then
            beepKey(); tx.screen = "MENU"; tx.menu = "SETUP"; tx.sub = "SENDER"
          end
        end
      elseif tx.screen == "SAFETY" then handleButton("ENTER")
      elseif tx.screen == "INFO" then
        if (tx.infoIdx == 7 or tx.infoIdx == 8) and y >= LCD_Y and y <= LCD_Y + 22 then
          tx.servoShowUs = not tx.servoShowUs; markDirtySys(); beepKey()
        elseif tx.infoIdx == 9 and y >= LCD_Y and y <= LCD_Y + 24 then
          PRO.grpNextChan((x < LCD_CX) and -1 or 1); beepKey()
        elseif tx.infoIdx == 10 then
          if y <= LCD_Y + 24 then
            if x < LCD_X + 26 then handleButton("MINUS")
            elseif x > LCD_X + LCD_W - 26 then handleButton("PLUS")
            elseif PRO.MSW.count > 8 then
              PRO.MSW.bank = (PRO.MSW.bank == 1) and 2 or 1
              PRO.MSW.selTile = (PRO.MSW.bank == 2) and 9 or 1
              beepKey()
            end
          elseif y < LCD_Y + 148 then
            local col = math.floor((x - (LCD_X + 12)) / 109)
            local row = math.floor((y - (LCD_Y + 25)) / 62)
            if col >= 0 and col <= 3 and row >= 0 and row <= 1 then
              local fIdx = ((PRO.MSW.bank == 2) and 8 or 0) + row * 4 + col + 1
              if fIdx >= 1 and fIdx <= PRO.MSW.count then
                PRO.MSW.selTile = fIdx
                PRO.mswToggle(fIdx)
              end
            end
          else
            if x < 150 then handleButton("MINUS")
            elseif x > 330 then handleButton("PLUS")
            else tx.screen = "MENU"; tx.menu = "GEBER"; tx.sub = "MSW"; tx.cursor = 2; beepKey() end
          end
        elseif tx.infoIdx == 11 then
          if y <= LCD_Y + 24 then
            if x < LCD_X + 26 then handleButton("MINUS")
            elseif x > LCD_X + LCD_W - 26 then handleButton("PLUS")
            else tx.screen = "MENU"; tx.menu = "GEBER"; tx.sub = "MSW"; tx.cursor = 18; beepKey() end
          elseif y < LCD_Y + 111 then
            local col = math.floor((x - (LCD_X + 12)) / 146)
            local row = math.floor((y - (LCD_Y + 24)) / 44)
            if col >= 0 and col <= 2 and row >= 0 and row <= 1 then
              PRO.mswRunScene(row * 3 + col + 1)
            end
          elseif y < LCD_Y + 145 then
            local bi = math.floor((x - (LCD_X + 12)) / 87) + 1
            if bi >= 1 and bi <= 5 then PRO.mswStartSignal(bi) end
          else
            if x < 150 then handleButton("MINUS") elseif x > 330 then handleButton("PLUS")
            else PRO.mswCaptureScene(PRO.MSW.selScene) end
          end
        elseif tx.infoIdx == 13 then
          if y <= LCD_Y + 24 then
            if x < LCD_X + 26 then handleButton("MINUS") elseif x > LCD_X + LCD_W - 26 then handleButton("PLUS") end
          elseif x < LCD_X + 258 and y < LCD_Y + 144 then
            local r = math.floor((y - (LCD_Y + 24)) / 19) + 1
            if r >= 1 and r <= 6 then PRO.opsToggleCheck(r) end
          elseif y >= LCD_Y + 144 then
            if x < 150 then handleButton("MINUS") elseif x > 330 then handleButton("PLUS")
            else tx.screen = "MENU"; tx.menu = "SPEICHER"; tx.sub = "OPS_META"; tx.cursor = 3; beepKey() end
          else
            tx.screen = "MENU"; tx.menu = "SPEICHER"; tx.sub = "OPS_META"; tx.cursor = 4; beepKey()
          end
        elseif tx.infoIdx == 14 then
          if y <= LCD_Y + 24 then
            if x < LCD_X + 26 then handleButton("MINUS") elseif x > LCD_X + LCD_W - 26 then handleButton("PLUS") end
          elseif y < LCD_Y + 80 then
            local ci = math.floor((x - (LCD_X + 12)) / 109) + 1
            if ci >= 1 and ci <= 4 then PRO.sailSelectCourse(ci) end
          elseif y >= LCD_Y + 116 and y < LCD_Y + 145 then
            if x < LCD_X + 111 then PRO.sailStepJib(-2)
            elseif x < LCD_X + 214 then PRO.sailStepJib(2)
            else PRO.sailToggleGust() end
          elseif x < 150 then handleButton("MINUS")
          elseif x > 330 then handleButton("PLUS") end
        elseif x < 150 then handleButton("MINUS")
        elseif x > 330 then handleButton("PLUS")
        else handleButton("ENTER") end
      elseif tx.screen == "MENU" then
        local maxVis, rowTop, rowStep = getMenuLayout()
        local visRow = math.floor((y - rowTop) / rowStep)
        if visRow >= 0 and visRow < maxVis then tx.cursor = tx.scrollStart + visRow; handleButton("ENTER") end
      end
    end
  end

  local cBg, cPx, cDim = drawHardwareFrame()

  if tx.screen == "BOOT" then
    lcd.drawText(LCD_CX, LCD_Y + 30, "MULTIPLEX", cPx + GFX.fNrmB + A_CENTER)
    lcd.drawText(LCD_CX, LCD_Y + 74, "PROFI TX 16 MASTER EDITION", cPx + GFX.fSmlB + A_CENTER)
    local subTxt = tx.firstBootLang and (tr("bootSub") .. APP_VERSION) or (tr("bootSub") .. APP_VERSION .. " (" .. LANGS[tx.langIdx] .. ")")
    lcd.drawText(LCD_CX, LCD_Y + 114, subTxt, cPx + GFX.fTinyB + A_CENTER)
    if (not tx.showStart) or (getTime() - tx.bootTick > 130) then
      if tx.firstBootLang then tx.screen = "LANG_SELECT"
      elseif PRO.pinEn then PRO.openPinScreen("UNLOCK")
      elseif tx.safetyBoot then PRO.openSafetyScreen(nil, nil, 1)
      else tx.screen = "INFO" end
    end

  elseif tx.screen == "PIN_LOCK" then
    PRO.drawPinScreen(cBg, cPx)

  elseif tx.screen == "LANG_SELECT" then
    drawLangSelectScreen(cBg, cPx)

  elseif tx.screen == "RENAME" then
    drawRenameScreen(cBg, cPx)

  elseif tx.screen == "CONFIRM_RESET" then
    drawConfirmBox(cBg, cPx, tr("rstTitle"), tr("rstLine1"), tr("rstLine2"))

  elseif tx.screen == "CONFIRM_TPL" then
    local tplDisp = (L10N.tplNames[tx.tplTarget] and L10N.tplNames[tx.tplTarget][tx.langIdx or 1]) or tx.tplTarget
    drawConfirmBox(cBg, cPx, tr("tplConfTit"), tplDisp .. " -> " .. tr("tplConfL1"), tr("tplConfL2"))

  elseif tx.screen == "CONFIRM_IMP" then
    drawConfirmBox(cBg, cPx, tr("impConfTit"), tr("impConfL1"), tr("impConfL2"))

  elseif tx.screen == "SAFETY" then
    PRO.drawSafetyScreen(cBg, cPx)

  elseif tx.screen == "INFO" then
    if tx.infoIdx == 5 and GFX.isHD and tx.hdSensPerPage == 6 then tx.infoIdx = 4 end
    if tx.infoIdx == 1 then drawInfoSystem(cBg, cPx)
    elseif tx.infoIdx == 2 then drawInfoTimers(cBg, cPx)
    elseif tx.infoIdx == 3 then drawInfoSensors(cBg, cPx, 1)
    elseif tx.infoIdx == 4 then drawInfoSensors(cBg, cPx, 2)
    elseif tx.infoIdx == 5 then drawInfoSensors(cBg, cPx, 3)
    elseif tx.infoIdx == 6 then drawInfoTechnik(cPx)
    elseif tx.infoIdx == 7 then drawInfoServoNum(cPx, out)
    elseif tx.infoIdx == 8 then drawInfoServoGraf(cPx, out)
    elseif tx.infoIdx == 9 then PRO.drawInfoGraph(cBg, cPx)
    elseif tx.infoIdx == 10 then PRO.drawInfoMultiSwitch(cBg, cPx)
    elseif tx.infoIdx == 11 then PRO.drawInfoMswScenes(cBg, cPx)
    elseif tx.infoIdx == 12 then PRO.drawInfoGpsScale(cBg, cPx)
    elseif tx.infoIdx == 13 then PRO.drawInfoOpsStart(cBg, cPx)
    elseif tx.infoIdx == 14 then PRO.drawInfoSail(cBg, cPx, out)
    end

  elseif tx.screen == "MENU" then
    renderMenuSystem(cBg, cPx, out)
  end

  drawDigiOverlays(cBg, cPx)
  drawKeyboardBar()
  return 0
end

-- ============================================================================
-- EKSPORT EDGETX FULLSCREEN WIDGET (TX16S MkII 480x272 & TX16S MkIII 800x480)
-- ============================================================================
local function applyWidgetZone(zone)
  if zone and zone.w and zone.h and zone.w >= 240 and zone.h >= 160 then
    GFX.setViewport(zone.x or 0, zone.y or 0, zone.w, zone.h)
  else
    GFX.setViewport(0, 0, HW_LCD_W, HW_LCD_H)
  end
end

local function create(zone, options)
  applyWidgetZone(zone)
  init()
  return { zone = zone, options = options }
end

local function update(widget, options)
  widget.options = options
  applyWidgetZone(widget.zone)
end

local function background(widget)
  SRVOPS.stopAll()
  flushPendingSaves(false)
end

local function refresh(widget, event, touchState)
  applyWidgetZone(widget.zone)
  run(event or 0, touchState)
end

return {
  name = "PROFITX16",
  options = {},
  create = create,
  update = update,
  refresh = refresh,
  background = background
}
