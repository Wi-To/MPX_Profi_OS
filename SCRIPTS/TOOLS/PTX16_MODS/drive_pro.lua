-- ============================================================================
-- PTX16_MODS/drive_pro.lua - Naped PRO: Ogranicznik + Tempomat + Balans 2xESC (v30.0)
-- Zapis per model: PTX16_DRV.cfg
-- Zasoby EdgeTX: GV8 (Limit FWD), GV9 (Tempomat), CV10 (Lewy), CV11 (Prawy)
-- ============================================================================
return function(E)
  local PRO, tx, GFX, lcd = E.PRO, E.tx, E.GFX, E.lcd
  local tr, onOff = E.tr, E.onOff
  local A_CENTER, A_RIGHT = E.A_CENTER, E.A_RIGHT
  local LCD_X, LCD_Y = E.LCD_X, E.LCD_Y
  local GV, MIXOP, SRVOPS, GAS, HW = E.GV, E.MIXOP, E.SRVOPS, E.GAS, E.HW
  local readSdFile, writeSdFile, sanitizeModelKey = E.readSdFile, E.writeSdFile, E.sanitizeModelKey
  local etxGetOutput, etxSetOutput = E.etxGetOutput, E.etxSetOutput
  local etxInsertCustomMix = E.etxInsertCustomMix
  local etxGetSwitchLabel, etxIsSwitchActive = E.etxGetSwitchLabel, E.etxIsSwitchActive
  local etxSaveFullCurve = E.etxSaveFullCurve

  PRO.DRV = {
    POT_LABELS = { "---", "S1", "S2", "LS", "RS" },
    lim = {
      en = false,
      ch = 3,
      potIdx = 1,       -- 0=reczny, 1=S1, 2=S2, 3=LS, 4=RS
      limPct = 70,      -- 30..100% maksymalny gaz naprzod
      cruSwId = 0,      -- przelacznik aktywacji tempomatu
      cruSwPrev = false,
      cruOn = false,
      cruVal = 35,      -- zapamietana predkosc marszowa (10..100%)
      lastGvSent = -1
    },
    bal = {
      chL = 1,
      chR = 2,
      fwdBias = 0,      -- -25..+25% (ujemny zwalnia L, dodatni zwalnia R)
      revBias = 0,      -- -35..+35% (osobny balans dla biegu wstecz)
      deadL = 3,        -- 0..15% martwa strefa lewego ESC
      deadR = 3,        -- 0..15% martwa strefa prawego ESC
      bindOut = true    -- przypnij CV10/CV11 bezposrednio do wyjsc CH
    },
    dirty = false,
    dirtyT = 0
  }

  function PRO.drvMarkDirty()
    PRO.DRV.dirty = true
    PRO.DRV.dirtyT = getTime()
  end

  local function getPotKey(idx)
    if idx == 1 then return HW.pot1Key
    elseif idx == 2 then return HW.pot2Key
    elseif idx == 3 then return HW.sl1Key
    elseif idx == 4 then return HW.sl2Key end
    return nil
  end

  local function findThrSrcId()
    if PRO.mxaFindSrcId then return PRO.mxaFindSrcId("THR") end
    if getFieldInfo then
      local ok, fi = pcall(getFieldInfo, "thr")
      if ok and fi and fi.id then return fi.id end
    end
    return nil
  end

  function PRO.drvRemoveLimMixes()
    if not (model and model.deleteMix and model.getMix) then return end
    for ch = 0, 15 do
      local n = MIXOP.channelCount(ch)
      for ln = n - 1, 0, -1 do
        local okm, mx = pcall(model.getMix, ch, ln)
        if okm and mx and (mx.name == "DR_REV" or mx.name == "DR_FWD" or mx.name == "DR_CRU") then
          pcall(model.deleteMix, ch, ln)
        end
      end
    end
    PRO.DRV.lim.en = false
    PRO.DRV.lim.cruOn = false
    tx.etxSyncTick = getTime()
  end

  function PRO.drvSyncCruiseLine()
    local l = PRO.DRV.lim
    local chIdx = math.max(0, math.min(15, (l.ch or 3) - 1))
    local fm = tx.etxFmIdx or 0
    if not (model and model.getMix and model.deleteMix) then return end
    local n = MIXOP.channelCount(chIdx)
    for ln = n - 1, 0, -1 do
      local okm, mx = pcall(model.getMix, chIdx, ln)
      if okm and mx and mx.name == "DR_CRU" then
        pcall(model.deleteMix, chIdx, ln)
      end
    end
    if l.cruOn then
      local v = math.max(5, math.min(l.limPct, math.floor(l.cruVal or 30)))
      GV.set(9, 0, v)
      if fm ~= 0 then GV.set(9, fm, v) end
      local maxId = SRVOPS.getMaxSourceId()
      if maxId and MIXOP.countTotal() < MIXOP.MAX_TOTAL then
        etxInsertCustomMix(chIdx, maxId, GV.encodeWeight(9, false), 2, 0, "DR_CRU", 0, 0, 0)
      end
    else
      GV.set(9, 0, 0)
      if fm ~= 0 then GV.set(9, fm, 0) end
    end
  end

  function PRO.drvDisengageCruise(beep)
    if PRO.DRV.lim.cruOn then
      PRO.DRV.lim.cruOn = false
      PRO.drvSyncCruiseLine()
      if beep then
        playTone(900, 45, 0)
        playTone(650, 70, 25)
      end
    end
  end

  function PRO.drvToggleCruise()
    local l = PRO.DRV.lim
    if l.cruOn then
      PRO.drvDisengageCruise(true)
      return false
    end
    local _, isCut = GAS.getNotAusInfo()
    if isCut then
      playTone(350, 120, 0)
      return false
    end
    local thrPct = math.floor(((getValue("thr") or 0) / 1024.0) * 100 + 0.5)
    local eff = math.floor((math.max(10, thrPct) * l.limPct) / 100.0 + 0.5)
    l.cruVal = math.max(10, math.min(l.limPct, eff))
    l.cruOn = true
    PRO.drvSyncCruiseLine()
    playTone(1550, 65, 0)
    return true
  end

  function PRO.drvApplyLim()
    local l = PRO.DRV.lim
    PRO.drvRemoveLimMixes()
    local thrId = findThrSrcId()
    if not thrId then return false end
    local chIdx = math.max(0, math.min(15, (l.ch or 3) - 1))
    local fm = tx.etxFmIdx or 0
    GV.set(8, 0, l.limPct)
    if fm ~= 0 then GV.set(8, fm, l.limPct) end
    l.lastGvSent = l.limPct

    -- 1) Pelne 100% wstecz (Func x<0, curveType=2, curveValue=2) do awaryjnego hamowania
    local ok1 = etxInsertCustomMix(chIdx, thrId, 100, 2, 0, "DR_REV", 0, 2, 2)
    -- 2) Bieg naprzod skalowany przez GV8 (30..100%, Func x>0, curveType=2, curveValue=1)
    local ok2 = etxInsertCustomMix(chIdx, thrId, GV.encodeWeight(8, false), 0, 0, "DR_FWD", 0, 2, 1)
    l.en = (ok1 and ok2)
    if l.cruOn then PRO.drvSyncCruiseLine() end
    PRO.drvMarkDirty()
    return l.en
  end

  function PRO.drvBuildBalCurve(isRight)
    local b = PRO.DRV.bal
    local dead = isRight and (b.deadR or 0) or (b.deadL or 0)
    local fScale = isRight and (100 - math.max(0, b.fwdBias or 0)) or (100 + math.min(0, b.fwdBias or 0))
    local rScale = isRight and (100 - math.max(0, b.revBias or 0)) or (100 + math.min(0, b.revBias or 0))
    local xs = { -100, -75, -50, -25, 0, 25, 50, 75, 100 }
    local pts = {}
    for i = 1, 9 do
      local x = xs[i]
      if math.abs(x) <= dead then
        pts[i] = 0
      elseif x > 0 then
        local norm = (x - dead) / math.max(1, 100 - dead)
        pts[i] = math.floor(norm * fScale + 0.5)
      else
        local norm = (math.abs(x) - dead) / math.max(1, 100 - dead)
        pts[i] = -math.floor(norm * rScale + 0.5)
      end
    end
    return pts
  end

  function PRO.drvApplyBal()
    local b = PRO.DRV.bal
    local ptsL = PRO.drvBuildBalCurve(false)
    local ptsR = PRO.drvBuildBalCurve(true)
    local okL = etxSaveFullCurve(10, ptsL, "BL", false)
    local okR = etxSaveFullCurve(11, ptsR, "BR", false)
    if b.bindOut and okL and okR then
      local oL = etxGetOutput(b.chL)
      oL.curve = 10
      etxSetOutput(b.chL, oL)
      if b.chR ~= b.chL then
        local oR = etxGetOutput(b.chR)
        oR.curve = 11
        etxSetOutput(b.chR, oR)
      end
    end
    PRO.drvMarkDirty()
    return okL and okR
  end

  function PRO.drvClearBal()
    local b = PRO.DRV.bal
    local oL = etxGetOutput(b.chL)
    if (oL.curve or 0) == 10 then oL.curve = 0; etxSetOutput(b.chL, oL) end
    local oR = etxGetOutput(b.chR)
    if (oR.curve or 0) == 11 then oR.curve = 0; etxSetOutput(b.chR, oR) end
  end

  function PRO.drvTick()
    local l = PRO.DRV.lim
    if not l.en then return end

    local pKey = getPotKey(l.potIdx or 0)
    if pKey then
      local raw = getValue(pKey) or 0
      local pct = math.max(30, math.min(100, math.floor(30 + ((raw + 1024.0) / 2048.0) * 70 + 0.5)))
      if math.abs(pct - (l.lastGvSent or -1)) >= 2 then
        l.limPct = pct
        l.lastGvSent = pct
        local fm = tx.etxFmIdx or 0
        GV.set(8, 0, pct)
        if fm ~= 0 then GV.set(8, fm, pct) end
        if l.cruOn and l.cruVal > pct then
          l.cruVal = pct
          GV.set(9, 0, pct)
          if fm ~= 0 then GV.set(9, fm, pct) end
        end
      end
    end

    if (l.cruSwId or 0) ~= 0 then
      local act = etxIsSwitchActive(l.cruSwId)
      if act and (not l.cruSwPrev) then PRO.drvToggleCruise() end
      l.cruSwPrev = act
    else
      l.cruSwPrev = false
    end

    if l.cruOn then
      local thrRaw = getValue("thr") or 0
      local _, isCut = GAS.getNotAusInfo()
      if thrRaw < -155 or isCut then
        PRO.drvDisengageCruise(true)
      end
    end
  end

  function PRO.drvLimSummary()
    local l = PRO.DRV.lim
    if not l.en then return tr("off") end
    if l.cruOn then return string.format("CRU %d%%", l.cruVal) end
    return string.format("LIM %d%%", l.limPct)
  end

  function PRO.drvBalSummary()
    local b = PRO.DRV.bal
    return string.format("F%+d R%+d", b.fwdBias or 0, b.revBias or 0)
  end

  function PRO.drvLoadConfig(modelName)
    local l, b = PRO.DRV.lim, PRO.DRV.bal
    l.en = false; l.ch = (GAS.chIdx or 2) + 1; l.potIdx = 1; l.limPct = 70; l.cruSwId = 0; l.cruOn = false; l.cruVal = 35; l.lastGvSent = -1
    b.chL = 1; b.chR = 2; b.fwdBias = 0; b.revBias = 0; b.deadL = 3; b.deadR = 3; b.bindOut = true
    PRO.DRV.dirty = false
    local raw = readSdFile("PTX16_DRV.cfg")
    if not raw then return false end
    local key = sanitizeModelKey(modelName or tx.etxModelName)
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k, body = string.match(line, "^M:([%w_%-]+)=(.*)$")
      if k == key and body then
        local a = {}
        for v in string.gmatch(body, "[^,]+") do a[#a + 1] = tonumber(v) end
        if #a >= 12 then
          l.en = (a[1] == 1)
          l.ch = math.max(1, math.min(16, math.floor(a[2] or 3)))
          l.potIdx = math.max(0, math.min(4, math.floor(a[3] or 1)))
          l.limPct = math.max(30, math.min(100, math.floor(a[4] or 70)))
          l.cruSwId = math.floor(a[5] or 0)
          l.cruSwPrev = (l.cruSwId ~= 0) and etxIsSwitchActive(l.cruSwId) or false
          b.chL = math.max(1, math.min(16, math.floor(a[6] or 1)))
          b.chR = math.max(1, math.min(16, math.floor(a[7] or 2)))
          b.fwdBias = math.max(-25, math.min(25, math.floor(a[8] or 0)))
          b.revBias = math.max(-35, math.min(35, math.floor(a[9] or 0)))
          b.deadL = math.max(0, math.min(15, math.floor(a[10] or 3)))
          b.deadR = math.max(0, math.min(15, math.floor(a[11] or 3)))
          b.bindOut = (a[12] ~= 0)
        end
        return true
      end
    end
    return false
  end

  function PRO.drvSaveConfig()
    local l, b = PRO.DRV.lim, PRO.DRV.bal
    local key = sanitizeModelKey(tx.etxModelName)
    local newLine = string.format("M:%s=%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d",
      key, l.en and 1 or 0, l.ch, l.potIdx, l.limPct, math.floor(l.cruSwId or 0),
      b.chL, b.chR, b.fwdBias, b.revBias, b.deadL, b.deadR, b.bindOut and 1 or 0)
    local outLines, replaced = {}, false
    local raw = readSdFile("PTX16_DRV.cfg")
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
    if writeSdFile("PTX16_DRV.cfg", table.concat(outLines, "\n") .. "\n") then
      PRO.DRV.dirty = false
      tx.sdBadgeTick = getTime()
      return true
    end
    return false
  end

  function PRO.drawDrvLimPanel(cBg, cPx, out)
    local l = PRO.DRV.lim
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    local hdr = l.cruOn and string.format("CRUISE %d%% [CH%d]", l.cruVal, l.ch) or string.format("LIM %d%% [CH%d]", l.limPct, l.ch)
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, hdr, cBg + GFX.fTinyB + A_CENTER)

    local live = out[l.ch] or 0
    local bx, by, bw, bh = gx + 10, gy + 26, gw - 20, 18
    local mid = bx + math.floor(bw / 2)
    lcd.drawRectangle(bx, by, bw, bh, cPx)
    lcd.drawLine(mid, by - 3, mid, by + bh + 2, SOLID, cPx)
    local limX = mid + math.floor((l.limPct / 100.0) * (bw / 2 - 2))
    lcd.drawLine(limX, by - 4, limX, by + bh + 3, DOTTED, cPx)
    local cl = math.max(-100, math.min(100, live))
    local fw = math.floor((math.abs(cl) / 100.0) * (bw / 2 - 2))
    if cl >= 0 then
      if fw > 0 then lcd.drawFilledRectangle(mid, by + 2, fw, bh - 4, cPx) end
    else
      if fw > 0 then lcd.drawFilledRectangle(mid - fw, by + 2, fw, bh - 4, cPx) end
    end

    lcd.drawText(gx + 8, gy + 54, string.format("FWD MAX: %d%% (GV8)", l.limPct), cPx + GFX.fTinyB)
    lcd.drawText(gx + 8, gy + 70, "REV MAX: 100% (HAM.)", cPx + GFX.fTiny)
    lcd.drawText(gx + 8, gy + 86, string.format("WYJ CH%02d: %+d%%", l.ch, live), cPx + GFX.fSmlB)
    lcd.drawLine(gx + 6, gy + 111, gx + gw - 6, gy + 111, DOTTED, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 116, l.cruOn and "REV/THR<-15%: STOP" or "ENT:Cruise / Apply", cPx + GFX.fTiny + A_CENTER)
  end

  function PRO.drawDrvBalPanel(cBg, cPx, out)
    local b = PRO.DRV.bal
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("L:CH%d  R:CH%d", b.chL, b.chR), cBg + GFX.fTinyB + A_CENTER)

    local function drawVBar(bx, val)
      local by, bw, bh = gy + 24, 14, 72
      local midY = by + math.floor(bh / 2)
      lcd.drawRectangle(bx, by, bw, bh, cPx)
      lcd.drawLine(bx - 1, midY, bx + bw + 1, midY, SOLID, cPx)
      local c = math.max(-100, math.min(100, val or 0))
      local fh = math.floor((math.abs(c) / 100.0) * (bh / 2 - 2))
      if c >= 0 then
        if fh > 0 then lcd.drawFilledRectangle(bx + 2, midY - fh, bw - 4, fh, cPx) end
      else
        if fh > 0 then lcd.drawFilledRectangle(bx + 2, midY, bw - 4, fh, cPx) end
      end
    end
    drawVBar(gx + 6, out[b.chL] or 0)
    drawVBar(gx + gw - 20, out[b.chR] or 0)

    local px, py, pw, ph = gx + 28, gy + 24, gw - 56, 72
    lcd.drawRectangle(px, py, pw, ph, cPx)
    lcd.drawLine(px, py + math.floor(ph / 2), px + pw, py + math.floor(ph / 2), DOTTED, cPx)
    lcd.drawLine(px + math.floor(pw / 2), py, px + math.floor(pw / 2), py + ph, DOTTED, cPx)

    local pL = PRO.drvBuildBalCurve(false)
    local pR = PRO.drvBuildBalCurve(true)
    local function poly(pts, pat)
      local lx, ly = nil, nil
      for i = 1, 9 do
        local cx = px + math.floor(((i - 1) / 8.0) * (pw - 4)) + 2
        local cy = py + math.floor(((100 - pts[i]) / 200.0) * (ph - 4)) + 2
        if lx then lcd.drawLine(lx, ly, cx, cy, pat, cPx) end
        lx, ly = cx, cy
      end
    end
    poly(pL, SOLID)
    poly(pR, DOTTED)

    lcd.drawText(gx + math.floor(gw / 2), gy + 100, string.format("FWD:%+d%% REV:%+d%%", b.fwdBias, b.revBias), cPx + GFX.fTiny + A_CENTER)
    lcd.drawText(gx + math.floor(gw / 2), gy + 116, string.format("DB L:%d%% R:%d%% (CV10/11)", b.deadL, b.deadR), cPx + GFX.fTiny + A_CENTER)
  end
end
