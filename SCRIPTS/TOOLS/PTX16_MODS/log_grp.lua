-- ============================================================================
-- PTX16_MODS/log_grp.lua - Czarna skrzynka (PRO.LOG) + Wykres 60s (PRO.GRP)
-- ============================================================================
return function(E)
  local PRO, tx, GFX, lcd = E.PRO, E.tx, E.GFX, E.lcd
  local tr = E.tr
  local A_CENTER, A_RIGHT = E.A_CENTER, E.A_RIGHT
  local LCD_X, LCD_Y, LCD_W = E.LCD_X, E.LCD_Y, E.LCD_W
  local readSdFile, writeSdFile, sanitizeModelKey = E.readSdFile, E.writeSdFile, E.sanitizeModelKey

-- MODULY PROFI TX v28.6: CZARNA SKRZYNKA (PRO.LOG) + WYKRES TELEMETRII (PRO.GRP)
-- ============================================================================
PRO.LOG = {
  MAX      = 10,
  autoSave = true,
  entries  = {},
  msgTick  = 0,
  cur      = {
    active = false, dur = 0, idleSec = 0, dt = "",
    minRx = nil, minBat = nil, minLnk = nil,
    maxCur = nil, maxTmp = nil, maxAlt = nil, minTx = nil
  }
}

function PRO.logNowStr()
  local dt = getDateTime and getDateTime() or nil
  if dt and dt.day and dt.mon and dt.hour and dt.min then
    return string.format("%02d.%02d %02d:%02d", dt.day, dt.mon, dt.hour, dt.min)
  end
  return "--.-- --:--"
end

function PRO.logFmtDur(sec)
  local s = math.max(0, math.floor(sec or 0))
  local m = math.floor(s / 60)
  local r = s % 60
  if m >= 100 then
    return string.format("%dh%02d", math.floor(m / 60), m % 60)
  end
  return string.format("%02d:%02d", m, r)
end

function PRO.logResetCurrent()
  local c = PRO.LOG.cur
  c.active  = false
  c.dur     = 0
  c.idleSec = 0
  c.dt      = ""
  c.minRx   = nil
  c.minBat  = nil
  c.minLnk  = nil
  c.maxCur  = nil
  c.maxTmp  = nil
  c.maxAlt  = nil
  c.minTx   = nil
end

function PRO.logSampleInto(c)
  local sRx  = tx.sensors[1]
  local sLnk = tx.sensors[2]
  local sBat = tx.sensors[3]
  local sCur = tx.sensors[4]
  local sTmp = tx.sensors[7]
  local sAlt = tx.sensors[10]

  if sRx and sRx.present and (sRx.val or 0) > 0.1 then
    if c.minRx == nil or sRx.val < c.minRx then c.minRx = sRx.val end
  end
  if sBat and sBat.present and (sBat.val or 0) > 0.1 then
    if c.minBat == nil or sBat.val < c.minBat then c.minBat = sBat.val end
  end
  if sLnk and sLnk.present and (sLnk.val or 0) > 0 then
    if c.minLnk == nil or sLnk.val < c.minLnk then c.minLnk = sLnk.val end
  end
  if sCur and sCur.present then
    if c.maxCur == nil or sCur.val > c.maxCur then c.maxCur = sCur.val end
  end
  if sTmp and sTmp.present then
    if c.maxTmp == nil or sTmp.val > c.maxTmp then c.maxTmp = sTmp.val end
  end
  if sAlt and sAlt.present then
    if c.maxAlt == nil or sAlt.val > c.maxAlt then c.maxAlt = sAlt.val end
  end
  if tx.txBatV and tx.txBatV > 0.5 then
    if c.minTx == nil or tx.txBatV < c.minTx then c.minTx = tx.txBatV end
  end
end

function PRO.logSerializeEntry(e)
  local dtSafe = string.gsub(tostring(e.dt or "--.-- --:--"), "[,;|\r\n]", " ")
  local rx10  = (e.minRx ~= nil)  and math.floor(e.minRx * 10 + 0.5)  or -1
  local bat10 = (e.minBat ~= nil) and math.floor(e.minBat * 10 + 0.5) or -1
  local lnk   = (e.minLnk ~= nil) and math.floor(e.minLnk + 0.5)      or -1
  local cur10 = (e.maxCur ~= nil) and math.floor(e.maxCur * 10 + 0.5) or -1
  local tmp   = (e.maxTmp ~= nil) and math.floor(e.maxTmp + 0.5)      or -999
  local alt   = (e.maxAlt ~= nil) and math.floor(e.maxAlt + 0.5)      or -9999
  local tx10  = (e.minTx ~= nil)  and math.floor(e.minTx * 10 + 0.5)  or -1
  local tag   = (e.tag == "M" or e.tag == "R") and e.tag or "A"
  return string.format("%s,%d,%d,%d,%d,%d,%d,%d,%d,%s",
    dtSafe, math.max(0, math.floor(e.dur or 0)),
    rx10, bat10, lnk, cur10, tmp, alt, tx10, tag)
end

function PRO.logParseEntry(str)
  local parts = {}
  for tok in string.gmatch(str or "", "[^,]+") do parts[#parts + 1] = tok end
  if #parts < 10 then return nil end
  local dur   = tonumber(parts[2]) or 0
  local rx10  = tonumber(parts[3]) or -1
  local bat10 = tonumber(parts[4]) or -1
  local lnk   = tonumber(parts[5]) or -1
  local cur10 = tonumber(parts[6]) or -1
  local tmp   = tonumber(parts[7]) or -999
  local alt   = tonumber(parts[8]) or -9999
  local tx10  = tonumber(parts[9]) or -1
  return {
    dt     = parts[1],
    dur    = dur,
    minRx  = (rx10 >= 0)    and (rx10 / 10.0)  or nil,
    minBat = (bat10 >= 0)   and (bat10 / 10.0) or nil,
    minLnk = (lnk >= 0)     and lnk            or nil,
    maxCur = (cur10 >= 0)   and (cur10 / 10.0) or nil,
    maxTmp = (tmp > -900)   and tmp            or nil,
    maxAlt = (alt > -9000)  and alt            or nil,
    minTx  = (tx10 >= 0)    and (tx10 / 10.0)  or nil,
    tag    = (parts[10] == "M" or parts[10] == "R") and parts[10] or "A"
  }
end

function PRO.logLoadConfig(modelName)
  PRO.LOG.entries = {}
  PRO.logResetCurrent()
  local raw = readSdFile("PTX16_LOG.cfg")
  if not raw then return false end
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, body = string.match(line, "^M:([%w_%-]+)=(.*)$")
    if k == key and body then
      for chunk in string.gmatch(body, "[^;]+") do
        if #PRO.LOG.entries < PRO.LOG.MAX then
          local e = PRO.logParseEntry(chunk)
          if e then PRO.LOG.entries[#PRO.LOG.entries + 1] = e end
        end
      end
      return true
    end
  end
  return false
end

function PRO.logSaveConfig(modelName)
  local key = sanitizeModelKey(modelName or tx.etxModelName)
  local chunks = {}
  for i = 1, math.min(PRO.LOG.MAX, #PRO.LOG.entries) do
    chunks[i] = PRO.logSerializeEntry(PRO.LOG.entries[i])
  end
  local newLine = "M:" .. key .. "=" .. table.concat(chunks, ";")
  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_LOG.cfg")
  if raw then
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k = string.match(line, "^M:([%w_%-]+)=")
      if k then
        if k == key then
          if #chunks > 0 then outLines[#outLines + 1] = newLine end
          replaced = true
        elseif #outLines < 14 then
          outLines[#outLines + 1] = line
        end
      end
    end
  end
  if (not replaced) and #chunks > 0 then
    outLines[#outLines + 1] = newLine
  end
  local payload = (#outLines > 0) and (table.concat(outLines, "\n") .. "\n") or ""
  if writeSdFile("PTX16_LOG.cfg", payload) then
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

function PRO.logCommitCurrent(tag, modelName)
  local c = PRO.LOG.cur
  local e = {
    dt     = (#c.dt > 0) and c.dt or PRO.logNowStr(),
    dur    = math.max(1, math.floor(c.dur or 0)),
    minRx  = c.minRx,
    minBat = c.minBat,
    minLnk = c.minLnk,
    maxCur = c.maxCur,
    maxTmp = c.maxTmp,
    maxAlt = c.maxAlt,
    minTx  = c.minTx,
    tag    = tag or "A"
  }
  table.insert(PRO.LOG.entries, 1, e)
  while #PRO.LOG.entries > PRO.LOG.MAX do
    table.remove(PRO.LOG.entries)
  end
  PRO.logSaveConfig(modelName)
  PRO.logResetCurrent()
  PRO.LOG.msgTick = getTime()
  return true
end

function PRO.logSaveManual()
  local c = PRO.LOG.cur
  if not c.active or (c.dur or 0) <= 0 then
    c.dt = PRO.logNowStr()
    local t1v = math.abs(math.floor((tx.timers[1] and tx.timers[1].val) or 0))
    local sessS = math.max(1, math.floor((getTime() - tx.sessionStartTick) / 100))
    c.dur = (t1v > 0) and t1v or sessS
    PRO.logSampleInto(c)
  end
  return PRO.logCommitCurrent("M", tx.etxModelName)
end

function PRO.logStepSec(dSec, isActive)
  local c = PRO.LOG.cur
  if isActive then
    if not c.active then
      PRO.logResetCurrent()
      c.active = true
      c.dt = PRO.logNowStr()
    end
    c.dur = c.dur + dSec
    c.idleSec = 0
    PRO.logSampleInto(c)
  elseif c.active then
    c.idleSec = c.idleSec + dSec
    if c.idleSec >= 10 then
      if c.dur >= 15 and PRO.LOG.autoSave then
        PRO.logCommitCurrent("A", tx.etxModelName)
      else
        PRO.logResetCurrent()
      end
    end
  end
end

function PRO.logSummaryTag()
  local cnt = #PRO.LOG.entries
  if PRO.LOG.cur.active then
    return tr("lgRecTag") .. " " .. tostring(cnt) .. "/10"
  end
  return tostring(cnt) .. "/10"
end

function PRO.drawLogPanel(cBg, cPx)
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)

  local selIdx = (tx.cursor >= 5) and (tx.cursor - 4) or 0
  local e = (selIdx >= 1) and PRO.LOG.entries[selIdx] or nil
  local isLive = (e == nil)
  local d = e or PRO.LOG.cur

  local hdrTxt
  if isLive then
    hdrTxt = PRO.LOG.cur.active and (tr("lgLiveHdr") .. " " .. PRO.logFmtDur(PRO.LOG.cur.dur)) or tr("lgStbyHdr")
  else
    hdrTxt = string.format("#%02d %s [%s]", selIdx, string.sub(e.dt or "", 1, 11), e.tag or "A")
  end
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, hdrTxt, cBg + GFX.fTinyB + A_CENTER)

  local function fmtF(v, unit, prec)
    if v == nil then return "---" end
    if prec == 1 then return string.format("%.1f%s", v, unit) end
    return string.format("%.0f%s", v, unit)
  end

  local durShow = isLive and (PRO.LOG.cur.active and PRO.logFmtDur(PRO.LOG.cur.dur) or "00:00") or PRO.logFmtDur(d.dur)
  lcd.drawText(gx + 6, gy + 22, tr("lgDurLbl") .. " " .. durShow, cPx + GFX.fTinyB)
  lcd.drawText(gx + gw - 6, gy + 22, "Tx:" .. fmtF(d.minTx, "V", 1), cPx + GFX.fTiny + A_RIGHT)

  local rows = {
    { "RxBt:", fmtF(d.minRx,  "V", 1), "Lnk:", fmtF(d.minLnk, "%", 0) },
    { "VFAS:", fmtF(d.minBat, "V", 1), "Cur:", fmtF(d.maxCur, "A", 1) },
    { "Tmp1:", fmtF(d.maxTmp, "C", 0), "Alt:", fmtF(d.maxAlt, "m", 0) }
  }
  local y = gy + 40
  for i = 1, 3 do
    lcd.drawText(gx + 6,      y, rows[i][1], cPx + GFX.fTiny)
    lcd.drawText(gx + 81,     y, rows[i][2], cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(gx + 87,     y, rows[i][3], cPx + GFX.fTiny)
    lcd.drawText(gx + gw - 5, y, rows[i][4], cPx + GFX.fTinyB + A_RIGHT)
    y = y + 22
  end

  lcd.drawLine(gx + 6, gy + 109, gx + gw - 6, gy + 109, DOTTED, cPx)
  if PRO.LOG.msgTick > 0 and (getTime() - PRO.LOG.msgTick < 180) then
    lcd.drawText(gx + math.floor(gw / 2), gy + 114, tr("lgSavedOk"), cPx + GFX.fTinyB + A_CENTER)
  elseif not isLive then
    lcd.drawText(gx + math.floor(gw / 2), gy + 114, "REV/CLR: " .. tr("btnDel"), cPx + GFX.fTiny + A_CENTER)
  else
    lcd.drawText(gx + math.floor(gw / 2), gy + 114, "SD: " .. tostring(#PRO.LOG.entries) .. "/" .. tostring(PRO.LOG.MAX), cPx + GFX.fTiny + A_CENTER)
  end
end

-- ============================================================================
-- WYKRES TELEMETRII NA ZYWO 60s (PRO.GRP -> EKRAN INFO NR 9)
-- ============================================================================
PRO.GRP = {
  MAX_PTS    = 60,
  selIdx     = 8, -- Domyslnie TxBt (zawsze aktywny), auto-wybor czujnika RX gdy online
  userPicked = false,
  CHANS      = {
    { key = "RxBt", sensIdx = 1,  unit = "V",   prec = 1, minSpan = 0.6 },
    { key = "Link", sensIdx = 2,  unit = "%",   prec = 0, minSpan = 10.0 },
    { key = "VFAS", sensIdx = 3,  unit = "V",   prec = 1, minSpan = 1.0 },
    { key = "Curr", sensIdx = 4,  unit = "A",   prec = 1, minSpan = 2.0 },
    { key = "Tmp1", sensIdx = 7,  unit = "C",   prec = 0, minSpan = 10.0 },
    { key = "Alt",  sensIdx = 10, unit = "m",   prec = 0, minSpan = 10.0 },
    { key = "VSpd", sensIdx = 11, unit = "m/s", prec = 1, minSpan = 1.0 },
    { key = "TxBt", sensIdx = 0,  unit = "V",   prec = 1, minSpan = 0.4 }
  },
  buf = {}
}

function PRO.grpResetAll()
  PRO.GRP.buf = {}
  for c = 1, #PRO.GRP.CHANS do
    PRO.GRP.buf[c] = { vals = {}, head = 0, count = 0 }
  end
  PRO.GRP.userPicked = false
end

PRO.grpResetAll()

function PRO.grpResetChannel(idx)
  local c = math.max(1, math.min(#PRO.GRP.CHANS, math.floor(idx or PRO.GRP.selIdx)))
  PRO.GRP.buf[c] = { vals = {}, head = 0, count = 0 }
end

function PRO.grpReadChan(idx)
  local ch = PRO.GRP.CHANS[idx]
  if not ch then return nil, false end
  if ch.sensIdx == 0 then
    local v = tx.txBatV or 0
    return (v > 0.1) and v or nil, (v > 0.1)
  end
  local s = tx.sensors[ch.sensIdx]
  if s and s.present and s.val ~= nil then
    return s.val, true
  end
  return nil, false
end

function PRO.grpSampleSec()
  for c = 1, #PRO.GRP.CHANS do
    local b = PRO.GRP.buf[c]
    if not b then
      b = { vals = {}, head = 0, count = 0 }
      PRO.GRP.buf[c] = b
    end
    local v, ok = PRO.grpReadChan(c)
    b.head = (b.head % PRO.GRP.MAX_PTS) + 1
    b.vals[b.head] = ok and v or false
    if b.count < PRO.GRP.MAX_PTS then b.count = b.count + 1 end
  end
end

function PRO.grpAutoPick()
  if PRO.GRP.userPicked then return end
  for c = 1, #PRO.GRP.CHANS - 1 do
    local _, ok = PRO.grpReadChan(c)
    if ok then
      PRO.GRP.selIdx = c
      return
    end
  end
  PRO.GRP.selIdx = #PRO.GRP.CHANS -- TxBt
end

function PRO.grpNextChan(dir)
  local n = #PRO.GRP.CHANS
  PRO.GRP.selIdx = ((PRO.GRP.selIdx - 1 + (dir or 1)) % n) + 1
  PRO.GRP.userPicked = true
end

function PRO.grpFmtVal(ch, v)
  if v == nil then return "---" end
  if ch.prec == 1 then return string.format("%.1f", v) end
  return string.format("%.0f", v)
end

function PRO.grpSensorLabel(ch)
  if ch.sensIdx > 0 and tx.sensors[ch.sensIdx] then
    local s = tx.sensors[ch.sensIdx]
    if tx.langIdx == 2 then return s.nEN end
    if tx.langIdx == 3 then return s.nPL end
    return s.nDE
  end
  return tr("txAkku")
end

function PRO.drawInfoGraph(cBg, cPx)
  PRO.grpAutoPick()
  local idx = PRO.GRP.selIdx
  local ch = PRO.GRP.CHANS[idx] or PRO.GRP.CHANS[8]
  local b = PRO.GRP.buf[idx]
  local liveV, liveOk = PRO.grpReadChan(idx)

  -- Naglowek z nazwa czujnika i wartoscia biezaca
  local sName = PRO.grpSensorLabel(ch)
  lcd.drawText(LCD_X + 7, LCD_Y + 4, "<", cPx + GFX.fTinyB)
  lcd.drawText(LCD_X + 20, LCD_Y + 4, string.format("%s (%d/%d) %s", ch.key, idx, #PRO.GRP.CHANS, string.sub(sName, 1, 13)), cPx + GFX.fTinyB)
  local valStr = liveOk and (PRO.grpFmtVal(ch, liveV) .. " " .. ch.unit) or ("-.- " .. ch.unit)
  lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 4, valStr, cPx + GFX.fTinyB + A_RIGHT)
  lcd.drawText(LCD_X + LCD_W - 7, LCD_Y + 4, ">", cPx + GFX.fTinyB + A_RIGHT)
  lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

  -- Zbierz probki chronologicznie (od najstarszej do najnowszej)
  local pts = {}
  local vMin, vMax, vSum, vCnt = nil, nil, 0, 0
  if b and b.count > 0 then
    local startPos = (b.count < PRO.GRP.MAX_PTS) and 1 or ((b.head % PRO.GRP.MAX_PTS) + 1)
    for k = 1, b.count do
      local pos = ((startPos - 1 + (k - 1)) % PRO.GRP.MAX_PTS) + 1
      local v = b.vals[pos]
      pts[k] = v
      if type(v) == "number" then
        if vMin == nil or v < vMin then vMin = v end
        if vMax == nil or v > vMax then vMax = v end
        vSum = vSum + v
        vCnt = vCnt + 1
      end
    end
  end

  local px, py, pw, ph = LCD_X + 46, LCD_Y + 25, LCD_W - 58, 102
  lcd.drawRectangle(px, py, pw, ph, cPx)

  -- Pionowa siatka czasu (-40s, -20s)
  local x40 = px + math.floor(pw / 3)
  local x20 = px + math.floor((pw * 2) / 3)
  lcd.drawLine(x40, py + 1, x40, py + ph - 1, DOTTED, cPx)
  lcd.drawLine(x20, py + 1, x20, py + ph - 1, DOTTED, cPx)
  lcd.drawLine(px + 1, py + math.floor(ph / 2), px + pw - 1, py + math.floor(ph / 2), DOTTED, cPx)

  if vCnt == 0 then
    lcd.drawText(px + math.floor(pw / 2), py + 34, tr("grNoData"), cPx + GFX.fSmlB + A_CENTER)
    lcd.drawText(px + math.floor(pw / 2), py + 62, tr("grHint"), cPx + GFX.fTiny + A_CENTER)
  else
    local yLo, yHi = vMin, vMax
    local span = yHi - yLo
    local minSp = ch.minSpan or 1.0
    if span < minSp then
      local mid = (yLo + yHi) / 2.0
      yLo = mid - minSp / 2.0
      yHi = mid + minSp / 2.0
    else
      local pad = span * 0.12
      yLo = yLo - pad
      yHi = yHi + pad
    end
    local yMid = (yLo + yHi) / 2.0

    -- Etykiety osi Y
    lcd.drawText(px - 3, py - 2, PRO.grpFmtVal(ch, yHi), cPx + GFX.fTiny + A_RIGHT)
    lcd.drawText(px - 3, py + math.floor(ph / 2) - 5, PRO.grpFmtVal(ch, yMid), cPx + GFX.fTiny + A_RIGHT)
    lcd.drawText(px - 3, py + ph - 10, PRO.grpFmtVal(ch, yLo), cPx + GFX.fTiny + A_RIGHT)

    -- Rysowanie linii wykresu (0s po prawej stronie)
    local nPts = #pts
    local maxSlot = PRO.GRP.MAX_PTS - 1
    local prevX, prevY = nil, nil
    for k = 1, nPts do
      local v = pts[k]
      if type(v) == "number" then
        local slotFromRight = nPts - k
        local x = px + pw - 2 - math.floor((slotFromRight / maxSlot) * (pw - 4) + 0.5)
        local norm = (v - yLo) / math.max(0.001, yHi - yLo)
        norm = math.max(0.0, math.min(1.0, norm))
        local y = py + ph - 3 - math.floor(norm * (ph - 6) + 0.5)
        if prevX ~= nil then
          lcd.drawLine(prevX, prevY, x, y, SOLID, cPx)
          if y + 1 < py + ph - 1 and prevY + 1 < py + ph - 1 then
            lcd.drawLine(prevX, prevY + 1, x, y + 1, SOLID, cPx)
          end
        end
        prevX, prevY = x, y
      else
        prevX, prevY = nil, nil
      end
    end
    if prevX ~= nil then
      lcd.drawFilledRectangle(prevX - 2, prevY - 2, 5, 5, cPx)
    end
  end

  -- Os czasu pod wykresem
  lcd.drawText(px, py + ph + 2, "-60s", cPx + GFX.fTiny)
  lcd.drawText(px + math.floor(pw / 2), py + ph + 2, "-30s", cPx + GFX.fTiny + A_CENTER)
  lcd.drawText(px + pw, py + ph + 2, "0s", cPx + GFX.fTiny + A_RIGHT)

  -- Dolny pasek statystyk okna 60s + podpowiedz klawiszy
  lcd.drawLine(LCD_X + 10, LCD_Y + 144, LCD_X + LCD_W - 10, LCD_Y + 144, DOTTED, cPx)
  if vCnt > 0 then
    local avgV = vSum / vCnt
    local statTxt = string.format("Min:%s  %s:%s  %s:%s %s",
      PRO.grpFmtVal(ch, vMin), tr("grAvg"), PRO.grpFmtVal(ch, avgV),
      tr("grMax"), PRO.grpFmtVal(ch, vMax), ch.unit)
    lcd.drawText(LCD_X + 12, LCD_Y + 149, statTxt, cPx + GFX.fTinyB)
  else
    lcd.drawText(LCD_X + 12, LCD_Y + 149, tr("grTitle"), cPx + GFX.fTinyB)
  end
  local rBadge = PRO.LOG.cur.active and (tr("lgRecTag") .. " " .. PRO.logFmtDur(PRO.LOG.cur.dur)) or tr("grHint")
  lcd.drawText(LCD_X + LCD_W - 12, LCD_Y + 149, rBadge, cPx + GFX.fTiny + A_RIGHT)
end

-- ============================================================================

function PRO.logCommitRace(durSec)
  local c = PRO.LOG.cur
  PRO.logSampleInto(c)
  local e = {
    dt     = PRO.logNowStr(),
    dur    = math.max(1, math.floor(durSec or 1)),
    minRx  = c.minRx,
    minBat = c.minBat,
    minLnk = c.minLnk,
    maxCur = c.maxCur,
    maxTmp = c.maxTmp,
    maxAlt = c.maxAlt,
    minTx  = c.minTx,
    tag    = "R"
  }
  table.insert(PRO.LOG.entries, 1, e)
  while #PRO.LOG.entries > PRO.LOG.MAX do table.remove(PRO.LOG.entries) end
  PRO.logSaveConfig(tx.etxModelName)
  PRO.LOG.msgTick = getTime()
  return true
end

end
