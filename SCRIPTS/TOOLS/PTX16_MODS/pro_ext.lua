-- ============================================================================
-- PTX16_MODS/pro_ext.lua - Audytor (AUD) + Pakiet mAh (BAT) + Race (RACE) + Pitch/Gas (CPG)
-- Zapis zbiorczy per model: PTX16_EXT.cfg (v30.0)
-- ============================================================================
return function(E)
  local PRO, tx, GFX, lcd = E.PRO, E.tx, E.GFX, E.lcd
  local L10N, tr, onOff = E.L10N, E.tr, E.onOff
  local A_CENTER, A_RIGHT = E.A_CENTER, E.A_RIGHT
  local LCD_X, LCD_Y, LCD_W, LCD_CX = E.LCD_X, E.LCD_Y, E.LCD_W, E.LCD_CX
  local MIXOP, SRVOPS, FS, GAS, SEQ, MPOS = E.MIXOP, E.SRVOPS, E.FS, E.GAS, E.SEQ, E.MPOS
  local readSdFile, writeSdFile, sanitizeModelKey = E.readSdFile, E.writeSdFile, E.sanitizeModelKey
  local etxGetSwitchLabel, etxIsSwitchActive = E.etxGetSwitchLabel, E.etxIsSwitchActive
  local etxReadCurveData, etxSaveFullCurve = E.etxReadCurveData, E.etxSaveFullCurve
  local etxInsertCustomMix, etxGetFlightModeName = E.etxInsertCustomMix, E.etxGetFlightModeName

  -- ==========================================================================
  -- 1. AUDYTOR BEZPIECZENSTWA MODELU (PRO.AUD)
  -- ==========================================================================
  PRO.AUD = {
    items     = {},
    errCnt    = 0,
    wrnCnt    = 0,
    retMenu   = "SPEICHER",
    retSub    = "ROOT",
    retCursor = 8
  }

  function PRO.audRun()
    local res = {}
    local errs, wrns = 0, 0
    local function add(sev, lblKey, detail, hint)
      if sev == 2 then errs = errs + 1 elseif sev == 1 then wrns = wrns + 1 end
      res[#res + 1] = { sev = sev, lbl = tr(lblKey), detail = detail, hint = hint }
    end

    -- Test 1: Kolizje przelacznikow logicznych L08..L16 miedzy modulami
    local lsUse = {}
    local function markLs(n, who)
      if not lsUse[n] then lsUse[n] = {} end
      lsUse[n][#lsUse[n] + 1] = who
    end
    if PRO.TRN and PRO.TRN.OVRS and ((PRO.TRN.OVRS[PRO.TRN.ovrIdx] or 0) > 0) and PRO.trnCountLines() > 0 then
      for n = 10, 13 do markLs(n, "TRN") end
    end
    if SEQ.countActiveLines() > 0 and (SEQ.doorClose or SEQ.typeIdx == 3) then
      for n = 14, 16 do markLs(n, "SEQ") end
    end
    if MPOS.countActiveLines() > 0 and MPOS.modeIdx == 3 then
      for n = 8, 16 do markLs(n, "MPOS") end
    end
    if PRO.MXA and PRO.mxaCountLines("MA_BT") > 0 and (PRO.MXA.cfg[11].thrCut or 0) > 0 then
      markLs(9, "BOW")
    end
    local lsCol = {}
    for n = 8, 16 do
      if lsUse[n] and #lsUse[n] > 1 then
        lsCol[#lsCol + 1] = string.format("L%02d(%s)", n, table.concat(lsUse[n], "+"))
      end
    end
    if #lsCol > 0 then
      add(2, "audLsChk", table.concat(lsCol, " "), "TRN/SEQ/MPOS/BOW")
    else
      add(0, "audLsChk", "L08..L16 OK", tr("audPassLbl"))
    end

    -- Test 2: Odciecie gazu NOT-AUS
    local swGas = GAS.getNotAusInfo()
    local thrCh = (GAS.chIdx or 2) + 1
    if swGas ~= 0 then
      add(0, "audGasChk", "CH" .. thrCh .. " " .. etxGetSwitchLabel(swGas), "SF Override OK")
    else
      add(1, "audGasChk", "CH" .. thrCh .. " " .. tr("off"), "DRAZKI > Gaz")
    end

    -- Test 3: Failsafe aktywnego modulu RF
    local fsMode = FS.getMode(tx.fsModIdx or 0)
    if fsMode == 0 then
      add(2, "audFsChk", "Not Set!", "USTAW. > Failsafe")
    else
      add(0, "audFsChk", FS.summaryTag(), "INT/EXT RF OK")
    end

    -- Test 4: Limit 64 linii miksera EdgeTX
    local totMix = MIXOP.countTotal()
    local maxMix = MIXOP.MAX_TOTAL or 64
    if totMix >= 60 then
      add(2, "audMixChk", string.format("%d / %d!", totMix, maxMix), "Limit 64 ETX!")
    elseif totMix >= 52 then
      add(1, "audMixChk", string.format("%d / %d", totMix, maxMix), "Blisko 64 linii")
    else
      add(0, "audMixChk", string.format("%d / %d", totMix, maxMix), "Zapas OK")
    end

    -- Test 5: Konflikty kanalow docelowych miedzy modulami (MSW/SEQ/MPOS/MXA)
    local chMod = {}
    local function markCh(ch, who)
      if not chMod[ch] then chMod[ch] = {} end
      for _, w in ipairs(chMod[ch]) do if w == who then return end end
      chMod[ch][#chMod[ch] + 1] = who
    end
    if model and model.getMix then
      for ch = 0, 15 do
        local n = MIXOP.channelCount(ch)
        for ln = 0, n - 1 do
          local okm, mx = pcall(model.getMix, ch, ln)
          if okm and mx and mx.name and #mx.name > 0 then
            local nm = mx.name
            if nm == "MSW_F" or nm == "MSW_C" then markCh(ch + 1, "MSW")
            elseif string.sub(nm, 1, 3) == "SQ_" then markCh(ch + 1, "SEQ")
            elseif string.sub(nm, 1, 3) == "MP_" then markCh(ch + 1, "MPOS")
            elseif string.sub(nm, 1, 3) == "MA_" then markCh(ch + 1, "MXA")
            elseif string.sub(nm, 1, 3) == "DR_" then markCh(ch + 1, "DRV")
            end
          end
        end
      end
    end
    local chCol = {}
    for ch = 1, 16 do
      if chMod[ch] and #chMod[ch] > 1 then
        chCol[#chCol + 1] = string.format("C%d(%s)", ch, table.concat(chMod[ch], "+"))
      end
    end
    if #chCol > 0 then
      add(2, "audChChk", table.concat(chCol, " "), "Sprawdz MIKSER")
    else
      add(0, "audChChk", "CH1..CH16 OK", tr("audPassLbl"))
    end

    -- Test 6: Pozostawiona klamra Abgleichhilfe lub Auto-test serwa
    if SRVOPS.clampActive or SRVOPS.testActive then
      add(2, "audClpChk", SRVOPS.clampActive and "CLAMP!" or "TEST!", "SERWO > wylacz")
    else
      add(0, "audClpChk", "Brak _PTX_", "Wyjscia wolne")
    end

    -- Test 7: Checklista SAFETY na starcie
    local chkSwCnt = 0
    if PRO.CHK and PRO.CHK.sw then
      for i = 1, 4 do if (PRO.CHK.sw[i] or 0) ~= 0 then chkSwCnt = chkSwCnt + 1 end end
    end
    if tx.safetyBoot and PRO.CHK and (PRO.CHK.thrMode > 0 or chkSwCnt > 0) then
      add(0, "audSafChk", PRO.chkSummaryTag(), "Start check OK")
    else
      add(1, "audSafChk", tr("off"), "PAMIEC > SAFETY")
    end

    -- Test 8: Licznik pojemnosci mAh
    if PRO.BAT and PRO.BAT.en then
      local pct = PRO.batUsedPct()
      if pct >= PRO.BAT.warnPct then
        add(2, "audBatChk", string.format("%d%% / %d%%!", pct, PRO.BAT.warnPct), "Zmien pakiet!")
      else
        add(0, "audBatChk", string.format("%d%% / %dmAh", pct, PRO.BAT.capMah), "Monitor OK")
      end
    else
      add(1, "audBatChk", tr("off"), "USTAW. > Czujniki")
    end

    PRO.AUD.items  = res
    PRO.AUD.errCnt = errs
    PRO.AUD.wrnCnt = wrns
    return res
  end

  function PRO.audSummaryTag()
    if #PRO.AUD.items == 0 then PRO.audRun() end
    if PRO.AUD.errCnt > 0 then return tostring(PRO.AUD.errCnt) .. " " .. tr("audErrTag") end
    if PRO.AUD.wrnCnt > 0 then return tostring(PRO.AUD.wrnCnt) .. " " .. tr("audWrnTag") end
    return tr("audAllOk")
  end

  function PRO.drawAuditPanel(cBg, cPx)
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    local hdr = (PRO.AUD.errCnt > 0) and string.format("%d %s / %d %s", PRO.AUD.errCnt, tr("audErrTag"), PRO.AUD.wrnCnt, tr("audWrnTag"))
      or ((PRO.AUD.wrnCnt > 0) and string.format("0 %s / %d %s", tr("audErrTag"), PRO.AUD.wrnCnt, tr("audWrnTag")) or tr("audPassLbl"))
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, hdr, cBg + GFX.fTinyB + A_CENTER)

    local idx = tx.cursor - 2
    local it = (idx >= 1) and PRO.AUD.items[idx] or nil
    if not it then
      lcd.drawText(gx + 8, gy + 28, "ERR: " .. tostring(PRO.AUD.errCnt), cPx + GFX.fSmlB)
      lcd.drawText(gx + 8, gy + 50, "WRN: " .. tostring(PRO.AUD.wrnCnt), cPx + GFX.fSmlB)
      lcd.drawText(gx + 8, gy + 74, "OK:  " .. tostring(#PRO.AUD.items - PRO.AUD.errCnt - PRO.AUD.wrnCnt), cPx + GFX.fTinyB)
      lcd.drawLine(gx + 6, gy + 104, gx + gw - 6, gy + 104, DOTTED, cPx)
      lcd.drawText(gx + math.floor(gw / 2), gy + 112, "MODS: " .. tostring(PRO.modsLoaded or 0) .. "/7", cPx + GFX.fTinyB + A_CENTER)
      return
    end
    local badge = (it.sev == 2) and tr("audErrTag") or ((it.sev == 1) and tr("audWrnTag") or tr("audAllOk"))
    if it.sev >= 1 then
      lcd.drawFilledRectangle(gx + 8, gy + 24, 44, 15, cPx)
      lcd.drawText(gx + 30, gy + 25, badge, cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawRectangle(gx + 8, gy + 24, 44, 15, cPx)
      lcd.drawText(gx + 30, gy + 25, badge, cPx + GFX.fTinyB + A_CENTER)
    end
    lcd.drawText(gx + 58, gy + 25, string.sub(it.lbl, 1, 15), cPx + GFX.fTinyB)
    lcd.drawText(gx + 8, gy + 50, string.sub(it.detail or "", 1, 22), cPx + GFX.fTinyB)
    if #(it.detail or "") > 22 then
      lcd.drawText(gx + 8, gy + 66, string.sub(it.detail, 23, 44), cPx + GFX.fTiny)
    end
    lcd.drawLine(gx + 6, gy + 96, gx + gw - 6, gy + 96, DOTTED, cPx)
    lcd.drawText(gx + 8, gy + 104, string.sub(it.hint or "", 1, 22), cPx + GFX.fTiny)
  end

  -- ==========================================================================
  -- 2. PROFILE PAKIETOW (LiPo/LiFe/Pb/NiMH) + PRZYSIAD + ETA + mAh (PRO.BAT v30.0)
  -- ==========================================================================
  PRO.BAT = {
    CHEMS = {
      { name = "LiPo", nom = 3.70, warn = 3.55, crit = 3.35 },
      { name = "LiFe", nom = 3.20, warn = 3.05, crit = 2.85 },
      { name = "Pb",   nom = 2.00, warn = 1.97, crit = 1.90 },
      { name = "NiMH", nom = 1.20, warn = 1.08, crit = 0.98 }
    },
    en         = false,
    capMah     = 5000,
    warnPct    = 80,
    srcMode    = 1,    -- 1=AUTO (Capa->Curr), 2=Capa, 3=Curr integr.
    usedMah    = 0.0,
    chem       = 1,    -- 1=LiPo, 2=LiFe, 3=Pb, 4=NiMH
    cells      = 0,    -- 0=AUTO, 2..12 recznie
    detCells   = 0,
    sagSec     = 3,    -- 0..10s filtr przysiadu napiecia
    sagTimer   = 0,
    autoDetSec = 0,
    vCell      = 0.0,
    avgCur     = 0.0,
    etaMin     = -1,
    voltAlarm  = false,
    dirty      = false,
    dirtyT     = 0
  }

  function PRO.batUsedPct()
    local cap = math.max(100, PRO.BAT.capMah or 5000)
    return math.max(0, math.min(100, math.floor((PRO.BAT.usedMah / cap) * 100 + 0.5)))
  end

  function PRO.batRemPct()
    return math.max(0, 100 - PRO.batUsedPct())
  end

  function PRO.batEffectiveCells()
    if (PRO.BAT.cells or 0) > 0 then return PRO.BAT.cells end
    return PRO.BAT.detCells or 0
  end

  function PRO.batSummaryTag()
    if not PRO.BAT.en then return tr("off") end
    local chm = PRO.BAT.CHEMS[PRO.BAT.chem] or PRO.BAT.CHEMS[1]
    return string.format("%s %d%%", chm.name, PRO.batRemPct())
  end

  function PRO.batResetUsed()
    PRO.BAT.usedMah    = 0.0
    PRO.BAT.detCells   = 0
    PRO.BAT.autoDetSec = 0
    PRO.BAT.sagTimer   = 0
    PRO.BAT.avgCur     = 0.0
    PRO.BAT.etaMin     = -1
    PRO.BAT.voltAlarm  = false
    PRO.extMarkDirty()
  end

  function PRO.batStepSec(dSec)
    if not PRO.BAT.en then return end
    local ds = math.max(1, math.floor(dSec or 1))
    local sCapa = tx.sensors[6]
    local sCurr = tx.sensors[4]
    local sBat  = tx.sensors[3]
    local usedCapa = false
    if PRO.BAT.srcMode ~= 3 and sCapa and sCapa.present and (sCapa.val or 0) >= 0 then
      PRO.BAT.usedMah = math.max(0, sCapa.val)
      usedCapa = true
    end
    if (not usedCapa) and PRO.BAT.srcMode ~= 2 and sCurr and sCurr.present and (sCurr.val or 0) > 0.05 then
      PRO.BAT.usedMah = PRO.BAT.usedMah + (sCurr.val * (ds / 3.6))
    end
    if PRO.batUsedPct() >= (PRO.BAT.warnPct or 80) then
      tx.lampActive[3]  = true
      tx.lampLatched[3] = true
    end

    -- Wykladnicza srednia pradu i estymacja czasu pozostalego (ETA)
    if sCurr and sCurr.present and (sCurr.val or 0) > 0.3 then
      PRO.BAT.avgCur = (PRO.BAT.avgCur <= 0.1) and sCurr.val or (PRO.BAT.avgCur * 0.92 + sCurr.val * 0.08)
      local remMah = math.max(0, (PRO.BAT.capMah or 5000) - PRO.BAT.usedMah)
      PRO.BAT.etaMin = math.min(999, math.floor((remMah / (PRO.BAT.avgCur * 1000.0)) * 60.0 + 0.5))
    end

    -- Autodetekcja liczby cel + kompensacja przysiadu napiecia
    local chm = PRO.BAT.CHEMS[PRO.BAT.chem] or PRO.BAT.CHEMS[1]
    if sBat and sBat.present and (sBat.val or 0) > 2.0 then
      local v = sBat.val
      local nCells = PRO.BAT.cells or 0
      if nCells == 0 then
        if PRO.BAT.detCells == 0 then
          local lowLoad = (not (sCurr and sCurr.present)) or ((sCurr.val or 0) < 2.5)
          if lowLoad then
            PRO.BAT.autoDetSec = (PRO.BAT.autoDetSec or 0) + ds
            if PRO.BAT.autoDetSec >= 3 then
              if PRO.BAT.chem == 3 then
                PRO.BAT.detCells = (v < 9.0) and 3 or 6
              elseif PRO.BAT.chem == 4 then
                PRO.BAT.detCells = math.max(4, math.min(12, math.floor(v / 1.25 + 0.5)))
              else
                PRO.BAT.detCells = math.max(2, math.min(6, math.floor(v / chm.nom + 0.5)))
              end
            end
          end
        end
        nCells = PRO.BAT.detCells
      end
      if nCells > 0 then
        PRO.BAT.vCell = v / nCells
        if PRO.BAT.vCell <= chm.crit then
          PRO.BAT.sagTimer = PRO.BAT.sagTimer + ds
          if PRO.BAT.sagTimer >= 1 then PRO.BAT.voltAlarm = true end
        elseif PRO.BAT.vCell <= chm.warn then
          PRO.BAT.sagTimer = PRO.BAT.sagTimer + ds
          if PRO.BAT.sagTimer >= (PRO.BAT.sagSec or 3) then PRO.BAT.voltAlarm = true end
        elseif PRO.BAT.vCell >= (chm.warn + 0.05) then
          PRO.BAT.sagTimer = 0
          PRO.BAT.voltAlarm = false
        end
        if PRO.BAT.voltAlarm then
          tx.lampActive[1]  = true
          tx.lampLatched[1] = true
        end
      end
    else
      PRO.BAT.vCell = 0.0
      PRO.BAT.sagTimer = 0
      PRO.BAT.voltAlarm = false
    end
  end

  function PRO.drawBatPanel(cBg, cPx)
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    local chm = PRO.BAT.CHEMS[PRO.BAT.chem] or PRO.BAT.CHEMS[1]
    local nc = PRO.batEffectiveCells()
    local sBat = tx.sensors[3]
    local vStr = (sBat and sBat.present and (sBat.val or 0) > 0.5)
      and string.format("%.1fV", sBat.val) or "-.-V"
    local cTag = (nc > 0) and (tostring(nc) .. "S") or "AUTO"

    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("%s %s %s", chm.name, cTag, vStr), cBg + GFX.fTinyB + A_CENTER)

    local rem = PRO.batRemPct()
    local used = PRO.batUsedPct()
    local bx, by, bw, bh = gx + 10, gy + 23, gw - 20, 17
    lcd.drawRectangle(bx, by, bw, bh, cPx)
    local fw = math.floor((rem / 100.0) * (bw - 4))
    if fw > 0 then lcd.drawFilledRectangle(bx + 2, by + 2, fw, bh - 4, cPx) end
    local wx = bx + 2 + math.floor(((100 - (PRO.BAT.warnPct or 80)) / 100.0) * (bw - 4))
    lcd.drawLine(wx, by - 3, wx, by + bh + 2, SOLID, cPx)

    lcd.drawText(gx + 8, gy + 45, string.format("Used:%d/%dm (%d%%)", math.floor(PRO.BAT.usedMah + 0.5), PRO.BAT.capMah, used), cPx + GFX.fTiny)
    local etaStr = (PRO.BAT.etaMin and PRO.BAT.etaMin >= 0) and (tostring(PRO.BAT.etaMin) .. "m") or "---"
    lcd.drawText(gx + 8, gy + 61, string.format("Avg:%.1fA  ETA:~%s", PRO.BAT.avgCur or 0, etaStr), cPx + GFX.fTinyB)
    local vcStr = (PRO.BAT.vCell > 0.1) and string.format("%.2fV/c", PRO.BAT.vCell) or "-.--V/c"
    lcd.drawText(gx + 8, gy + 79, string.format("%s  Sag:%d/%ds", vcStr, PRO.BAT.sagTimer or 0, PRO.BAT.sagSec or 3), cPx + GFX.fTiny)

    local isAlm = PRO.BAT.en and (used >= PRO.BAT.warnPct or PRO.BAT.voltAlarm)
    lcd.drawLine(gx + 6, gy + 101, gx + gw - 6, gy + 101, DOTTED, cPx)
    if isAlm then
      lcd.drawFilledRectangle(gx + 10, gy + 108, gw - 20, 17, cPx)
      lcd.drawText(gx + math.floor(gw / 2), gy + 110, PRO.BAT.voltAlarm and "ALARM NAPIECIA!" or "ALARM mAh!", cBg + GFX.fTinyB + A_CENTER)
    elseif (PRO.BAT.sagTimer or 0) > 0 then
      lcd.drawText(gx + math.floor(gw / 2), gy + 111, "PRZYSIAD NAPIECIA...", cPx + GFX.fTinyB + A_CENTER)
    else
      lcd.drawText(gx + math.floor(gw / 2), gy + 111, string.format("Prg:%.2fV  REV:0", chm.warn), cPx + GFX.fTiny + A_CENTER)
    end
  end

  -- ==========================================================================
  -- 3. STOPER ZAWODNICZY (PRO.RACE — NS / NSS / HEAT / SPRINT)
  -- ==========================================================================
  PRO.RACE = {
    PRESETS = {
      { prep = 60,  run = 420 }, -- 1: NS  1:00 + 7:00
      { prep = 120, run = 600 }, -- 2: NSS 2:00 + 10:00
      { prep = 30,  run = 300 }, -- 3: Bieg 0:30 + 5:00
      { prep = 15,  run = 180 }, -- 4: Sprint 0:15 + 3:00
      { prep = 60,  run = 420 }  -- 5: Wlasny
    },
    presetIdx = 1,
    prepSec   = 60,
    runSec    = 420,
    swId      = 0,
    swPrev    = false,
    autoLog   = true,
    state     = 0,   -- 0=IDLE, 1=PREP, 2=RUN, 3=DONE
    paused    = false,
    remSec    = 60,
    elapsed   = 0
  }

  function PRO.raceApplyPreset(idx)
    local p = math.max(1, math.min(5, math.floor(idx or 1)))
    PRO.RACE.presetIdx = p
    if p <= 4 then
      PRO.RACE.prepSec = PRO.RACE.PRESETS[p].prep
      PRO.RACE.runSec  = PRO.RACE.PRESETS[p].run
    end
    PRO.raceReset()
    PRO.extMarkDirty()
  end

  function PRO.raceReset()
    PRO.RACE.state   = 0
    PRO.RACE.paused  = false
    PRO.RACE.remSec  = (PRO.RACE.prepSec > 0) and PRO.RACE.prepSec or PRO.RACE.runSec
    PRO.RACE.elapsed = 0
  end

  function PRO.raceToggleStart()
    local r = PRO.RACE
    if r.state == 0 or r.state == 3 then
      r.paused  = false
      r.elapsed = 0
      if (r.prepSec or 0) > 0 then
        r.state  = 1
        r.remSec = r.prepSec
        playTone(1000, 120, 0)
      else
        r.state  = 2
        r.remSec = r.runSec
        playTone(1500, 180, 0)
      end
    else
      r.paused = not r.paused
      playTone(r.paused and 700 or 1200, 70, 0)
    end
  end

  function PRO.raceFmt(sec)
    local s = math.max(0, math.floor(sec or 0))
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
  end

  function PRO.raceStateLabel()
    local s = PRO.RACE.state
    if s == 1 then return tr("rcStPrep")
    elseif s == 2 then return tr("rcStRun")
    elseif s == 3 then return tr("rcStDone")
    else return tr("rcIdle") end
  end

  function PRO.raceSummaryTag()
    local r = PRO.RACE
    if r.state == 1 or r.state == 2 then
      return (r.state == 1 and "P " or "R ") .. PRO.raceFmt(r.remSec)
    end
    return PRO.raceFmt(r.runSec)
  end

  function PRO.raceStepSec(dSec)
    local r = PRO.RACE
    if (r.swId or 0) ~= 0 then
      local act = etxIsSwitchActive(r.swId)
      if act and (not r.swPrev) then PRO.raceToggleStart() end
      r.swPrev = act
    else
      r.swPrev = false
    end
    if (r.state ~= 1 and r.state ~= 2) or r.paused then return end

    for _ = 1, math.max(1, math.floor(dSec or 1)) do
      if r.state == 1 then
        r.remSec = r.remSec - 1
        if r.remSec > 0 and r.remSec <= 10 then
          if playNumber and r.remSec <= 5 then pcall(playNumber, r.remSec, 0, 0) end
          playTone(1100, 45, 0)
        elseif r.remSec <= 0 then
          r.state  = 2
          r.remSec = r.runSec
          r.elapsed = 0
          playTone(1650, 220, 0)
          if playHaptic then playHaptic(40, 0) end
        end
      elseif r.state == 2 then
        r.remSec  = r.remSec - 1
        r.elapsed = r.elapsed + 1
        if r.remSec == 60 or r.remSec == 30 then
          playTone(1250, 80, 0)
        elseif r.remSec > 0 and r.remSec <= 10 then
          if playNumber and r.remSec <= 5 then pcall(playNumber, r.remSec, 0, 0) end
          playTone(1450, 55, 0)
        elseif r.remSec <= 0 then
          r.state  = 3
          r.remSec = 0
          playTone(1200, 120, 40)
          playTone(1800, 240, 0)
          if playHaptic then playHaptic(60, 0) end
          if r.autoLog and PRO.logCommitRace then
            PRO.logCommitRace(r.elapsed)
          end
          break
        end
      end
    end
  end

  function PRO.drawRacePanel(cBg, cPx)
    local r = PRO.RACE
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    local active = (r.state == 1 or r.state == 2) and (not r.paused)
    if active then
      lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
      lcd.drawText(gx + math.floor(gw / 2), gy + 3, PRO.raceStateLabel(), cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
      lcd.drawText(gx + math.floor(gw / 2), gy + 3, PRO.raceStateLabel() .. (r.paused and " [||]" or ""), cPx + GFX.fTinyB + A_CENTER)
    end

    lcd.drawText(gx + math.floor(gw / 2), gy + 30, PRO.raceFmt(r.remSec), cPx + GFX.fMidB + A_CENTER)

    -- Pasek postepu fazy
    local tot = (r.state == 1) and math.max(1, r.prepSec) or math.max(1, r.runSec)
    local ratio = (r.state == 0) and 1.0 or ((r.state == 3) and 0.0 or math.max(0, math.min(1, r.remSec / tot)))
    local bx, by, bw, bh = gx + 12, gy + 72, gw - 24, 14
    lcd.drawRectangle(bx, by, bw, bh, cPx)
    local fw = math.floor(ratio * (bw - 4))
    if fw > 0 then lcd.drawFilledRectangle(bx + 2, by + 2, fw, bh - 4, cPx) end

    lcd.drawText(gx + math.floor(gw / 2), gy + 94, string.format("P:%s  R:%s", PRO.raceFmt(r.prepSec), PRO.raceFmt(r.runSec)), cPx + GFX.fTiny + A_CENTER)
    lcd.drawLine(gx + 6, gy + 111, gx + gw - 6, gy + 111, DOTTED, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 116, "ENT:Start  REV:Reset", cPx + GFX.fTiny + A_CENTER)
  end

  -- ==========================================================================
  -- 4. KRZYWE SPRZEZONE PITCH / GAS PER FM0..FM3 (PRO.CPG)
  --    CV1..CV4 = GAZ (FM0..FM3), CV5..CV8 = PITCH (FM0..FM3)
  -- ==========================================================================
  PRO.CPG = {
    fmIdx   = 0,  -- 0..3 (FM0..FM3)
    editIdx = 1,  -- 1=GAZ, 2=PITCH
    preset  = 1,  -- 1=Normal, 2=Idle-1, 3=Idle-2, 4=Hold
    gasCh   = 3,
    pitCh   = 6,
    PRESET_G = {
      { -100, -50,   0,  50, 100 }, -- 1: Normal liniowy
      {   80,  65,  55,  65,  80 }, -- 2: Idle-1 V-curve
      {  100,  90,  85,  90, 100 }, -- 3: Idle-2 akro
      { -100,-100,-100,-100,-100 }  -- 4: Hold (autorotacja)
    },
    PRESET_P = {
      {  -30,  -5,  25,  62, 100 }, -- 1: Normal
      { -100, -50,   0,  50, 100 }, -- 2: Idle-1 symetryczny
      { -100, -50,   0,  50, 100 }, -- 3: Idle-2 symetryczny
      {  -45, -10,  20,  60, 100 }  -- 4: Hold
    }
  }

  function PRO.cpgCurveNum(isPitch, fm)
    local f = math.max(0, math.min(3, math.floor(fm or PRO.CPG.fmIdx or 0)))
    return isPitch and (5 + f) or (1 + f)
  end

  function PRO.cpgRead5P(cvNum)
    local y = etxReadCurveData(cvNum)
    local out = {}
    if #y == 5 then return y end
    for i = 1, 5 do
      local u = ((i - 1) / 4.0) * math.max(1, #y - 1) + 1
      local k = math.min(#y, math.max(1, math.floor(u + 0.5)))
      out[i] = y[k] or 0
    end
    return out
  end

  function PRO.cpgApplyPreset(pIdx)
    local p = math.max(1, math.min(4, math.floor(pIdx or 1)))
    PRO.CPG.preset = p
    local f = PRO.CPG.fmIdx or 0
    etxSaveFullCurve(PRO.cpgCurveNum(false, f), PRO.CPG.PRESET_G[p], "G" .. f, true)
    etxSaveFullCurve(PRO.cpgCurveNum(true,  f), PRO.CPG.PRESET_P[p], "P" .. f, true)
  end

  function PRO.cpgBindToEdgeTx()
    if not (model and model.deleteMix and model.getMix) then return false end
    -- Usun wczesniejsze linie CPG_G / CPG_P
    for ch = 0, 15 do
      local n = MIXOP.channelCount(ch)
      for ln = n - 1, 0, -1 do
        local okm, mx = pcall(model.getMix, ch, ln)
        if okm and mx and (mx.name == "CPG_G" or mx.name == "CPG_P") then
          pcall(model.deleteMix, ch, ln)
        end
      end
    end
    local thrId = PRO.mxaFindSrcId and PRO.mxaFindSrcId("THR") or nil
    if not thrId then return false end
    local added = 0
    for f = 0, 3 do
      local fmMask = 511 - (2 ^ f) -- tylko faza f aktywna (bit f = 0)
      local cvG = PRO.cpgCurveNum(false, f)
      local cvP = PRO.cpgCurveNum(true,  f)
      if MIXOP.countTotal() < MIXOP.MAX_TOTAL then
        if etxInsertCustomMix(PRO.CPG.gasCh - 1, thrId, 100, 2, 0, "CPG_G", fmMask, 3, cvG) then added = added + 1 end
      end
      if PRO.CPG.pitCh ~= PRO.CPG.gasCh and MIXOP.countTotal() < MIXOP.MAX_TOTAL then
        if etxInsertCustomMix(PRO.CPG.pitCh - 1, thrId, 100, 2, 0, "CPG_P", fmMask, 3, cvP) then added = added + 1 end
      end
    end
    PRO.extMarkDirty()
    return added > 0
  end

  function PRO.drawCpgPanel(cBg, cPx)
    local f = PRO.CPG.fmIdx or 0
    local yG = PRO.cpgRead5P(PRO.cpgCurveNum(false, f))
    local yP = PRO.cpgRead5P(PRO.cpgCurveNum(true,  f))
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 15, cPx)
    local actStr = (PRO.CPG.editIdx == 1) and ("GAS:CV" .. (1 + f)) or ("PIT:CV" .. (5 + f))
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("FM%d  %s", f, actStr), cBg + GFX.fTinyB + A_CENTER)

    -- Pole wykresu
    local px, py, pw, ph = gx + 10, gy + 22, gw - 20, 88
    lcd.drawRectangle(px, py, pw, ph, cPx)
    lcd.drawLine(px, py + math.floor(ph / 2), px + pw, py + math.floor(ph / 2), DOTTED, cPx)
    lcd.drawLine(px + math.floor(pw / 2), py, px + math.floor(pw / 2), py + ph, DOTTED, cPx)

    local function drawPoly(pts, solid, thick)
      local lx, ly = nil, nil
      for i = 1, 5 do
        local cx = px + math.floor(((i - 1) / 4.0) * pw)
        local cy = py + math.floor(((100 - (pts[i] or 0)) / 200.0) * ph)
        if lx then
          lcd.drawLine(lx, ly, cx, cy, solid and SOLID or DOTTED, cPx)
          if thick then lcd.drawLine(lx, ly + 1, cx, cy + 1, SOLID, cPx) end
        end
        if thick then
          lcd.drawFilledRectangle(cx - 2, cy - 2, 5, 5, cPx)
        end
        lx, ly = cx, cy
      end
    end

    if PRO.CPG.editIdx == 1 then
      drawPoly(yP, false, false) -- Pitch przerywana w tle
      drawPoly(yG, true,  true)  -- Gas pelna aktywna
    else
      drawPoly(yG, false, false) -- Gas przerywana w tle
      drawPoly(yP, true,  true)  -- Pitch pelna aktywna
    end

    -- Zywy kursor drazka gazu
    local thrNorm = math.max(-1, math.min(1, (getValue("thr") or 0) / 1024.0))
    local kx = px + math.floor(((thrNorm + 1.0) * 0.5) * pw)
    lcd.drawLine(kx, py, kx, py + ph, SOLID, cPx)

    lcd.drawText(gx + math.floor(gw / 2), gy + 115, string.format("G:CH%d(CV%d) P:CH%d(CV%d)", PRO.CPG.gasCh, 1 + f, PRO.CPG.pitCh, 5 + f), cPx + GFX.fTiny + A_CENTER)
  end

  -- ==========================================================================
  -- 5. WSPOLNY ZAPIS SD: PTX16_EXT.cfg (BAT + RACE + CPG per model)
  -- ==========================================================================
  function PRO.extMarkDirty()
    PRO.BAT.dirty  = true
    PRO.BAT.dirtyT = getTime()
  end

  function PRO.extLoadConfig(modelName)
    PRO.BAT.en = false; PRO.BAT.capMah = 5000; PRO.BAT.warnPct = 80; PRO.BAT.srcMode = 1; PRO.BAT.usedMah = 0.0; PRO.BAT.chem = 1; PRO.BAT.cells = 0; PRO.BAT.sagSec = 3; PRO.BAT.detCells = 0; PRO.BAT.sagTimer = 0; PRO.BAT.autoDetSec = 0; PRO.BAT.avgCur = 0.0; PRO.BAT.etaMin = -1; PRO.BAT.voltAlarm = false
    PRO.RACE.presetIdx = 1; PRO.RACE.prepSec = 60; PRO.RACE.runSec = 420; PRO.RACE.swId = 0; PRO.RACE.autoLog = true; PRO.raceReset()
    PRO.CPG.gasCh = 3; PRO.CPG.pitCh = 6
    PRO.BAT.dirty = false

    local raw = readSdFile("PTX16_EXT.cfg")
    if not raw then return false end
    local key = sanitizeModelKey(modelName or tx.etxModelName)
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k, body = string.match(line, "^M:([%w_%-]+)=(.*)$")
      if k == key and body then
        local bStr, rStr, cStr = string.match(body, "^B:([^|]+)|R:([^|]+)|C:(.*)$")
        local function nums(s)
          local a = {}
          for v in string.gmatch(s or "", "[^,]+") do a[#a + 1] = tonumber(v) end
          return a
        end
        local bn = nums(bStr)
        if #bn >= 5 then
          PRO.BAT.en      = (bn[1] == 1)
          PRO.BAT.capMah  = math.max(500, math.min(20000, math.floor(bn[2] or 5000)))
          PRO.BAT.warnPct = math.max(50, math.min(95, math.floor(bn[3] or 80)))
          PRO.BAT.srcMode = math.max(1, math.min(3, math.floor(bn[4] or 1)))
          PRO.BAT.usedMah = math.max(0, bn[5] or 0)
          if bn[6] then PRO.BAT.chem = math.max(1, math.min(4, math.floor(bn[6]))) end
          if bn[7] then PRO.BAT.cells = math.max(0, math.min(12, math.floor(bn[7]))) end
          if bn[8] then PRO.BAT.sagSec = math.max(0, math.min(10, math.floor(bn[8]))) end
        end
        local rn = nums(rStr)
        if #rn >= 5 then
          PRO.RACE.presetIdx = math.max(1, math.min(5, math.floor(rn[1] or 1)))
          PRO.RACE.prepSec   = math.max(0, math.min(300, math.floor(rn[2] or 60)))
          PRO.RACE.runSec    = math.max(30, math.min(1800, math.floor(rn[3] or 420)))
          PRO.RACE.swId      = math.floor(rn[4] or 0)
          PRO.RACE.swPrev    = (PRO.RACE.swId ~= 0) and etxIsSwitchActive(PRO.RACE.swId) or false
          PRO.RACE.autoLog   = (rn[5] ~= 0)
          PRO.raceReset()
        end
        local cn = nums(cStr)
        if #cn >= 2 then
          PRO.CPG.gasCh = math.max(1, math.min(16, math.floor(cn[1] or 3)))
          PRO.CPG.pitCh = math.max(1, math.min(16, math.floor(cn[2] or 6)))
        end
        return true
      end
    end
    return false
  end

  function PRO.extSaveConfig()
    local key = sanitizeModelKey(tx.etxModelName)
    local bStr = string.format("%d,%d,%d,%d,%d,%d,%d,%d",
      PRO.BAT.en and 1 or 0, math.floor(PRO.BAT.capMah), math.floor(PRO.BAT.warnPct),
      math.floor(PRO.BAT.srcMode), math.floor(PRO.BAT.usedMah + 0.5),
      math.floor(PRO.BAT.chem or 1), math.floor(PRO.BAT.cells or 0), math.floor(PRO.BAT.sagSec or 3))
    local rStr = string.format("%d,%d,%d,%d,%d",
      math.floor(PRO.RACE.presetIdx), math.floor(PRO.RACE.prepSec), math.floor(PRO.RACE.runSec),
      math.floor(PRO.RACE.swId or 0), PRO.RACE.autoLog and 1 or 0)
    local cStr = string.format("%d,%d", math.floor(PRO.CPG.gasCh), math.floor(PRO.CPG.pitCh))
    local newLine = "M:" .. key .. "=B:" .. bStr .. "|R:" .. rStr .. "|C:" .. cStr

    local outLines = {}
    local replaced = false
    local raw = readSdFile("PTX16_EXT.cfg")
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
    if writeSdFile("PTX16_EXT.cfg", table.concat(outLines, "\n") .. "\n") then
      PRO.BAT.dirty = false
      tx.sdBadgeTick = getTime()
      return true
    end
    return false
  end
end
