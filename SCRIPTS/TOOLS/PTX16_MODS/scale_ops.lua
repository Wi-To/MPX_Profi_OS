-- ============================================================================
-- PTX16_MODS/scale_ops.lua - Predkosc makietowa GPS + Checklista + Metryczka (v30.0)
-- Zapis per model: PTX16_OPS.cfg
-- ============================================================================
return function(E)
  local PRO, tx, GFX, lcd = E.PRO, E.tx, E.GFX, E.lcd
  local L10N, tr = E.L10N, E.tr
  local A_CENTER, A_RIGHT = E.A_CENTER, E.A_RIGHT
  local LCD_X, LCD_Y, LCD_W, LCD_CX = E.LCD_X, E.LCD_Y, E.LCD_W, E.LCD_CX
  local readSdFile, writeSdFile, sanitizeModelKey = E.readSdFile, E.writeSdFile, E.sanitizeModelKey

  local SCALES = { 10, 15, 20, 25, 35, 48, 50, 72, 100, 144, 200, 350 }
  local CHK_TEMPLATES = {
    { items = { "Smarowanie walow", "Korek zezowy", "Uszczelka pokladu", "Test pompy wody", "Syrena i MSW", "Failsafe OK" } },
    { items = { "Napiecie szotow", "Winda kursy 4P", "Uszczelka luku", "Pakiet Rx/Winda", "Ster i linka", "Test zasiegu" } },
    { items = { "Pakiet i srodek CG", "Stery i rewersy", "Zakres lotek D/R", "NOT-AUS gazu", "Failsafe RF", "Test zasiegu" } },
    { items = { "Linki i uchwyt", "Timer / zbiornik", "Mocowanie silnika", "Ruch steru wys.", "Wywazenie CG", "Strefa lotu" } }
  }

  PRO.OPS = {
    SCALES = SCALES,
    CHK_TEMPLATES = CHK_TEMPLATES,
    gps = {
      scaleIdx = 7,     -- 1:50
      law = 1,          -- 1=Froude (sqrt(S)), 2=Liniowy (S)
      srcUnit = 1,      -- 1=km/h, 2=kt
      dispUnit = 2,     -- 1=km/h, 2=kt
      targetV = 18,     -- predkosc makietowa celu (w dispUnit)
      realKmh = 0.0,
      scaleDisp = 0.0,
      vmaxDisp = 0.0,
      vmaxReal = 0.0,
      present = false
    },
    chk = {
      tplIdx = 1,
      items = {},
      done = { false, false, false, false, false, false },
      selRow = 1
    },
    meta = {
      pack = "3S 5000 LiFe",
      ballast = "1.4kg",
      prop = "2x40mm mos",
      motoSec = 0,
      srvSec = 0,
      srvLimH = 10
    },
    dirty = false,
    dirtyT = 0
  }

  function PRO.opsMarkDirty()
    PRO.OPS.dirty = true
    PRO.OPS.dirtyT = getTime()
  end

  function PRO.opsApplyChkTemplate(idx)
    local t = math.max(1, math.min(#CHK_TEMPLATES, math.floor(idx or 1)))
    PRO.OPS.chk.tplIdx = t
    PRO.OPS.chk.items = {}
    for i = 1, 6 do
      PRO.OPS.chk.items[i] = CHK_TEMPLATES[t].items[i]
      PRO.OPS.chk.done[i] = false
    end
    PRO.opsMarkDirty()
  end

  PRO.opsApplyChkTemplate(1)

  function PRO.opsResetChecklist()
    for i = 1, 6 do PRO.OPS.chk.done[i] = false end
  end

  function PRO.opsToggleCheck(idx)
    local i = math.max(1, math.min(6, math.floor(idx or 1)))
    PRO.OPS.chk.selRow = i
    PRO.OPS.chk.done[i] = not PRO.OPS.chk.done[i]
    if tx.sounds and tx.sounds.tastatur then
      playTone(PRO.OPS.chk.done[i] and 1600 or 900, 30, 0)
    end
  end

  function PRO.opsCountChecked()
    local c = 0
    for i = 1, 6 do if PRO.OPS.chk.done[i] then c = c + 1 end end
    return c
  end

  function PRO.opsGpsScale()
    return SCALES[PRO.OPS.gps.scaleIdx or 7] or 50
  end

  function PRO.opsResetVmax()
    PRO.OPS.gps.vmaxDisp = 0.0
    PRO.OPS.gps.vmaxReal = 0.0
  end

  function PRO.opsSummaryTag()
    return string.format("%d/6 %dh", PRO.opsCountChecked(), math.floor((PRO.OPS.meta.motoSec or 0) / 3600))
  end

  function PRO.opsGpsSummary()
    return string.format("1:%d %s", PRO.opsGpsScale(), (PRO.OPS.gps.dispUnit == 2) and "kt" or "kmh")
  end

  function PRO.opsStepSec(dSec, runAct)
    local ds = math.max(1, math.floor(dSec or 1))
    if runAct then
      PRO.OPS.meta.motoSec = (PRO.OPS.meta.motoSec or 0) + ds
      PRO.OPS.meta.srvSec = (PRO.OPS.meta.srvSec or 0) + ds
    end

    local g = PRO.OPS.gps
    local sGps = tx.sensors and tx.sensors[12] or nil
    if sGps and sGps.present and sGps.val ~= nil then
      g.present = true
      local raw = math.max(0, sGps.val)
      local realKmh = (g.srcUnit == 2) and (raw * 1.852) or raw
      g.realKmh = realKmh
      local sc = PRO.opsGpsScale()
      local mult = (g.law == 1) and math.sqrt(sc) or sc
      local scKmh = realKmh * mult
      g.scaleDisp = (g.dispUnit == 2) and (scKmh / 1.852) or scKmh
      if g.scaleDisp > g.vmaxDisp then g.vmaxDisp = g.scaleDisp end
      if realKmh > g.vmaxReal then g.vmaxReal = realKmh end
    else
      g.present = false
      g.realKmh = 0.0
      g.scaleDisp = 0.0
    end
  end

  function PRO.opsLoadConfig(modelName)
    local g, m = PRO.OPS.gps, PRO.OPS.meta
    g.scaleIdx = 7; g.law = 1; g.srcUnit = 1; g.dispUnit = 2; g.targetV = 18
    PRO.opsResetVmax()
    PRO.opsApplyChkTemplate(1)
    m.pack = "3S 5000 LiFe"; m.ballast = "1.4kg"; m.prop = "2x40mm mos"
    m.motoSec = 0; m.srvSec = 0; m.srvLimH = 10
    PRO.OPS.dirty = false

    local raw = readSdFile("PTX16_OPS.cfg")
    if not raw then return false end
    local key = sanitizeModelKey(modelName or tx.etxModelName)
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k, body = string.match(line, "^M:([%w_%-]+)=(.*)$")
      if k == key and body then
        local segs = {}
        for p in string.gmatch(body, "[^|]+") do segs[#segs + 1] = p end
        local gn = {}
        for v in string.gmatch(segs[1] or "", "[^,]+") do gn[#gn + 1] = tonumber(v) end
        if #gn >= 5 then
          g.scaleIdx = math.max(1, math.min(#SCALES, math.floor(gn[1] or 7)))
          g.law = (gn[2] == 2) and 2 or 1
          g.srcUnit = (gn[3] == 2) and 2 or 1
          g.dispUnit = (gn[4] == 1) and 1 or 2
          g.targetV = math.max(2, math.min(500, math.floor(gn[5] or 18)))
        end
        local mn = {}
        for v in string.gmatch(segs[2] or "", "[^;]+") do mn[#mn + 1] = v end
        if #mn >= 6 then
          m.pack = string.sub(mn[1] or "", 1, 15)
          m.ballast = string.sub(mn[2] or "", 1, 15)
          m.prop = string.sub(mn[3] or "", 1, 15)
          m.motoSec = math.max(0, tonumber(mn[4]) or 0)
          m.srvSec = math.max(0, tonumber(mn[5]) or 0)
          m.srvLimH = math.max(1, math.min(100, tonumber(mn[6]) or 10))
        end
        if segs[3] then
          local i = 1
          for it in string.gmatch(segs[3], "[^;]+") do
            if i <= 6 then PRO.OPS.chk.items[i] = string.sub(it, 1, 18) end
            i = i + 1
          end
        end
        return true
      end
    end
    return false
  end

  function PRO.opsSaveConfig()
    local g, m = PRO.OPS.gps, PRO.OPS.meta
    local key = sanitizeModelKey(tx.etxModelName)
    local clean = function(s, lim) return string.sub(string.gsub(tostring(s or ""), "[;|\r\n]", " "), 1, lim) end
    local sG = string.format("%d,%d,%d,%d,%d", g.scaleIdx, g.law, g.srcUnit, g.dispUnit, g.targetV)
    local sM = string.format("%s;%s;%s;%d;%d;%d",
      clean(m.pack, 15), clean(m.ballast, 15), clean(m.prop, 15),
      math.floor(m.motoSec or 0), math.floor(m.srvSec or 0), math.floor(m.srvLimH or 10))
    local chkClean = {}
    for i = 1, 6 do chkClean[i] = clean(PRO.OPS.chk.items[i] or ("Pkt " .. i), 18) end
    local newLine = "M:" .. key .. "=" .. sG .. "|" .. sM .. "|" .. table.concat(chkClean, ";")

    local outLines, replaced = {}, false
    local raw = readSdFile("PTX16_OPS.cfg")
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
    if writeSdFile("PTX16_OPS.cfg", table.concat(outLines, "\n") .. "\n") then
      PRO.OPS.dirty = false
      tx.sdBadgeTick = getTime()
      return true
    end
    return false
  end

  -- INFO 12: Predkosc makietowa GPS
  function PRO.drawInfoGpsScale(cBg, cPx)
    local g = PRO.OPS.gps
    local sc = PRO.opsGpsScale()
    local uStr = (g.dispUnit == 2) and "kt" or "km/h"
    local lawStr = (g.law == 1) and "Froude" or "Lin."

    lcd.drawText(LCD_X + 7, LCD_Y + 4, "<", cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + 20, LCD_Y + 4, string.format("SKALA 1:%d (%s)", sc, lawStr), cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 4, g.present and "GPS OK" or "BRAK GPS", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + LCD_W - 7, LCD_Y + 4, ">", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

    local valStr = g.present and string.format("%.1f %s", g.scaleDisp, uStr) or ("--.- " .. uStr)
    lcd.drawText(LCD_X + 116, LCD_Y + 34, valStr, cPx + GFX.fMidB + A_CENTER)
    lcd.drawText(LCD_X + 116, LCD_Y + 68, string.format("x%.2f (%s)", (g.law == 1) and math.sqrt(sc) or sc, lawStr), cPx + GFX.fTiny + A_CENTER)

    lcd.drawLine(LCD_X + 230, LCD_Y + 24, LCD_X + 230, LCD_Y + 88, DOTTED, cPx)
    lcd.drawText(LCD_X + 240, LCD_Y + 28, "Real:", cPx + GFX.fTiny)
    lcd.drawText(LCD_X + LCD_W - 14, LCD_Y + 28, string.format("%.1f km/h", g.realKmh), cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + 240, LCD_Y + 48, "Vmax:", cPx + GFX.fTiny)
    lcd.drawText(LCD_X + LCD_W - 14, LCD_Y + 48, string.format("%.1f %s", g.vmaxDisp, uStr), cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + 240, LCD_Y + 68, "Cel:", cPx + GFX.fTiny)
    lcd.drawText(LCD_X + LCD_W - 14, LCD_Y + 68, string.format("%d %s", g.targetV, uStr), cPx + GFX.fTinyB + A_RIGHT)

    local bx, by, bw, bh = LCD_X + 14, LCD_Y + 96, LCD_W - 28, 22
    lcd.drawRectangle(bx, by, bw, bh, cPx)
    local maxScale = math.max(1, g.targetV * 1.25)
    local ratio = math.max(0, math.min(1, g.scaleDisp / maxScale))
    local fw = math.floor(ratio * (bw - 4))
    if fw > 0 then lcd.drawFilledRectangle(bx + 2, by + 2, fw, bh - 4, cPx) end
    local txPos = bx + 2 + math.floor(0.8 * (bw - 4))
    lcd.drawLine(txPos, by - 4, txPos, by + bh + 3, SOLID, cPx)

    if g.present and g.scaleDisp > (g.targetV * 1.15) then
      lcd.drawFilledRectangle(LCD_CX - 76, LCD_Y + 123, 152, 16, cPx)
      lcd.drawText(LCD_CX, LCD_Y + 124, "ZA SZYBKO (FALA!)", cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawText(LCD_CX, LCD_Y + 124, string.format("Real Vmax: %.1f km/h", g.vmaxReal), cPx + GFX.fTiny + A_CENTER)
    end

    lcd.drawLine(LCD_X + 10, LCD_Y + 146, LCD_X + LCD_W - 10, LCD_Y + 146, DOTTED, cPx)
    lcd.drawText(LCD_CX, LCD_Y + 150, "ENT:Ustaw  PRZ:Skala/kt  REV:Zeruj Vmax", cPx + GFX.fTiny + A_CENTER)
  end

  function PRO.drawGpsPanel(cBg, cPx)
    local g = PRO.OPS.gps
    local sc = PRO.opsGpsScale()
    local uStr = (g.dispUnit == 2) and "kt" or "km/h"
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("1:%d %s", sc, (g.law == 1) and "FROUDE" or "LIN"), cBg + GFX.fTinyB + A_CENTER)
    local valStr = g.present and string.format("%.1f %s", g.scaleDisp, uStr) or ("--.- " .. uStr)
    lcd.drawText(gx + math.floor(gw / 2), gy + 28, valStr, cPx + GFX.fMidB + A_CENTER)
    lcd.drawText(gx + 8, gy + 64, string.format("Real: %.1f km/h", g.realKmh), cPx + GFX.fTinyB)
    lcd.drawText(gx + 8, gy + 82, string.format("Vmax: %.1f %s", g.vmaxDisp, uStr), cPx + GFX.fTiny)
    lcd.drawText(gx + 8, gy + 98, string.format("Cel:  %d %s", g.targetV, uStr), cPx + GFX.fTiny)
    lcd.drawLine(gx + 6, gy + 113, gx + gw - 6, gy + 113, DOTTED, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 117, g.present and "GSpd AKTYWNY" or "Brak sensora GSpd", cPx + GFX.fTiny + A_CENTER)
  end

  -- INFO 13: Checklista przedstartowa + Metryczka + Motogodziny
  function PRO.drawInfoOpsStart(cBg, cPx)
    local doneCnt = PRO.opsCountChecked()
    local ready = (doneCnt == 6)
    lcd.drawText(LCD_X + 7, LCD_Y + 4, "<", cPx + GFX.fTinyB)
    if ready then
      lcd.drawFilledRectangle(LCD_X + 18, LCD_Y + 2, 230, 16, cPx)
      lcd.drawText(LCD_X + 133, LCD_Y + 3, "GOTOWY DO STARTU [6/6]", cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawText(LCD_X + 20, LCD_Y + 4, string.format("CHECKLISTA [%d/6]", doneCnt), cPx + GFX.fTinyB)
    end
    lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 4, string.sub(tx.etxModelName, 1, 12), cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + LCD_W - 7, LCD_Y + 4, ">", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

    for i = 1, 6 do
      local ry = LCD_Y + 24 + (i - 1) * 19
      local isSel = (i == PRO.OPS.chk.selRow)
      local isDone = PRO.OPS.chk.done[i]
      if isSel then lcd.drawRectangle(LCD_X + 10, ry - 1, 244, 17, cPx) end
      if isDone then
        lcd.drawFilledRectangle(LCD_X + 14, ry + 1, 12, 12, cPx)
        lcd.drawText(LCD_X + 20, ry, "X", cBg + GFX.fTiny + A_CENTER)
      else
        lcd.drawRectangle(LCD_X + 14, ry + 1, 12, 12, cPx)
      end
      lcd.drawText(LCD_X + 31, ry + 1, string.sub(PRO.OPS.chk.items[i] or ("Pkt " .. i), 1, 18), cPx + (isDone and GFX.fTiny or GFX.fTinyB))
    end

    local mx, my, mw, mh = LCD_X + 260, LCD_Y + 24, 186, 118
    local m = PRO.OPS.meta
    lcd.drawRectangle(mx, my, mw, mh, cPx)
    lcd.drawText(mx + 6, my + 4,  "Pak: " .. string.sub(m.pack or "", 1, 14), cPx + GFX.fTiny)
    lcd.drawText(mx + 6, my + 20, "Bal: " .. string.sub(m.ballast or "", 1, 14), cPx + GFX.fTiny)
    lcd.drawText(mx + 6, my + 36, "Nap: " .. string.sub(m.prop or "", 1, 14), cPx + GFX.fTiny)
    lcd.drawLine(mx + 5, my + 55, mx + mw - 5, my + 55, DOTTED, cPx)

    local mhH = math.floor((m.motoSec or 0) / 3600)
    local mhM = math.floor(((m.motoSec or 0) % 3600) / 60)
    lcd.drawText(mx + 6, my + 60, string.format("Moto: %dh %02dm", mhH, mhM), cPx + GFX.fTinyB)

    local srvH = (m.srvSec or 0) / 3600.0
    local limH = math.max(1, m.srvLimH or 10)
    local needSrv = (srvH >= limH)
    if needSrv then
      lcd.drawFilledRectangle(mx + 6, my + 78, mw - 12, 16, cPx)
      lcd.drawText(mx + math.floor(mw / 2), my + 79, string.format("SERWIS! %.1f/%dh", srvH, limH), cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawText(mx + 6, my + 78, string.format("Serwis: %.1f / %dh", srvH, limH), cPx + GFX.fTiny)
    end
    local bx, by, bw, bh = mx + 6, my + 99, mw - 12, 10
    lcd.drawRectangle(bx, by, bw, bh, cPx)
    local fw = math.floor(math.min(1.0, srvH / limH) * (bw - 4))
    if fw > 0 then lcd.drawFilledRectangle(bx + 2, by + 2, fw, bh - 4, cPx) end

    lcd.drawLine(LCD_X + 10, LCD_Y + 146, LCD_X + LCD_W - 10, LCD_Y + 146, DOTTED, cPx)
    lcd.drawText(LCD_CX, LCD_Y + 150, "Dotyk:Odhacz  PRZ:Edycja  REV:Reset", cPx + GFX.fTiny + A_CENTER)
  end

  function PRO.drawOpsPanel(cBg, cPx)
    local m = PRO.OPS.meta
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("START %d/6", PRO.opsCountChecked()), cBg + GFX.fTinyB + A_CENTER)
    lcd.drawText(gx + 6, gy + 23, "Pak: " .. string.sub(m.pack or "", 1, 13), cPx + GFX.fTiny)
    lcd.drawText(gx + 6, gy + 38, "Bal: " .. string.sub(m.ballast or "", 1, 13), cPx + GFX.fTiny)
    lcd.drawText(gx + 6, gy + 53, "Nap: " .. string.sub(m.prop or "", 1, 13), cPx + GFX.fTiny)
    lcd.drawLine(gx + 6, gy + 71, gx + gw - 6, gy + 71, DOTTED, cPx)
    local mhH = math.floor((m.motoSec or 0) / 3600)
    local mhM = math.floor(((m.motoSec or 0) % 3600) / 60)
    lcd.drawText(gx + 6, gy + 76, string.format("Moto: %dh %02dm", mhH, mhM), cPx + GFX.fTinyB)
    local srvH = (m.srvSec or 0) / 3600.0
    lcd.drawText(gx + 6, gy + 94, string.format("Serw: %.1f/%dh", srvH, m.srvLimH or 10), cPx + GFX.fTiny)
    lcd.drawLine(gx + 6, gy + 112, gx + gw - 6, gy + 112, DOTTED, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 117, "ENT:Edytuj  INFO 13", cPx + GFX.fTiny + A_CENTER)
  end
end
