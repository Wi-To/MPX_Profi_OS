-- ============================================================================
-- PTX16_MODS/msw.lua - Dotykowy MultiSwitch 8-16 v3 PRO (Sceny + Kaskada + COLREG/Morse)
-- ============================================================================
return function(E)
  local PRO, tx, GFX, lcd = E.PRO, E.tx, E.GFX, E.lcd
  local tr, onOff = E.tr, E.onOff
  local A_CENTER, A_RIGHT = E.A_CENTER, E.A_RIGHT
  local LCD_X, LCD_Y, LCD_W, LCD_CX = E.LCD_X, E.LCD_Y, E.LCD_W, E.LCD_CX
  local MIXOP, SRVOPS = E.MIXOP, E.SRVOPS
  local readSdFile, writeSdFile, sanitizeModelKey = E.readSdFile, E.writeSdFile, E.sanitizeModelKey
  local etxSaveMix = E.etxSaveMix
  local etxGetSwitchLabel, etxIsSwitchActive = E.etxGetSwitchLabel, E.etxIsSwitchActive

  PRO.MSW = {
    MAX       = 16,
    count     = 16, -- 8 lub 16 funkcji
    outMode   = 1,  -- 1=DIR (kanaly bezposr.), 2=COD (1 kanal kodowany), 3=DIR+COD
    codedCh   = 8,  -- Kanal dla dekodera MultiSwitch (1..16)
    pulse10   = 12, -- Czas impulsu MOM w 0.1s (domyslnie 1.2s)
    bank      = 1,  -- 1 = F01..F08, 2 = F09..F16
    selTile   = 1,  -- Aktywny kafelek (1..16)
    selCfg    = 1,  -- Edytowana funkcja w menu GEBER > MSW (1..16)
    lastTrig  = 0,  -- Ostatnio wlaczona funkcja (priorytet dla CODED CH)
    items     = {},
    scenes    = {},
    selScene  = 1,
    q         = {}, -- Kolejka kaskady sceny { idx, on, at }
    qScene    = 0,
    qTotal    = 0,
    sig       = { targetIdx = 4, dot10 = 2, active = false, id = 0, step = 0, nextT = 0, prevState = false, keyOn = false },
    SIG_PATTERNS = {
      { tag = "1K(P)", seq = { 1 } },
      { tag = "2K(L)", seq = { 1, -1, 1 } },
      { tag = "3K(W)", seq = { 1, -1, 1, -1, 1 } },
      { tag = "1D(!)", seq = { 4 } },
      { tag = "SOS",   seq = { 1,-1,1,-1,1, -2, 3,-1,3,-1,3, -2, 1,-1,1,-1,1 } }
    },
    SCENE_DEFAULTS = {
      { name = "DZIEN", mask = 0x0000, step10 = 0 },
      { name = "NOC",   mask = 0x0003, step10 = 4 },
      { name = "PORT",  mask = 0x0023, step10 = 5 },
      { name = "AKCJA", mask = 0x0017, step10 = 4 },
      { name = "KOTW.", mask = 0x0041, step10 = 3 },
      { name = "ALARM", mask = 0x0037, step10 = 2 }
    },
    dirty     = false,
    dirtyT    = 0,
    DEFAULTS  = {
      { de = "Licht",  en = "Light",  pl = "Swiatl", mode = 0, ch = 5  },
      { de = "Posit.", en = "NavLt",  pl = "Navig",  mode = 0, ch = 6  },
      { de = "Suchl.", en = "Spot",   pl = "Szper",  mode = 0, ch = 7  },
      { de = "Horn",   en = "Horn",   pl = "Syrena", mode = 1, ch = 8  },
      { de = "Rauch",  en = "Smoke",  pl = "Dym",    mode = 0, ch = 9  },
      { de = "Radar",  en = "Radar",  pl = "Radar",  mode = 0, ch = 10 },
      { de = "Anker",  en = "Anchr",  pl = "Kotwic", mode = 0, ch = 11 },
      { de = "Pumpe",  en = "Pump",   pl = "Pompa",  mode = 0, ch = 12 },
      { de = "Kran",   en = "Crane",  pl = "Dzwig",  mode = 0, ch = 0  },
      { de = "Deck",   en = "Deck",   pl = "Poklad", mode = 0, ch = 0  },
      { de = "Kanone", en = "Cannon", pl = "Dzialo", mode = 1, ch = 0  },
      { de = "Kabine", en = "Cabin",  pl = "Kabina", mode = 0, ch = 0  },
      { de = "Abwurf", en = "Drop",   pl = "Zrzut",  mode = 1, ch = 0  },
      { de = "Winde",  en = "Winch",  pl = "Winda",  mode = 0, ch = 0  },
      { de = "Aux 15", en = "Aux 15", pl = "Dod 15", mode = 0, ch = 0  },
      { de = "Aux 16", en = "Aux 16", pl = "Dod 16", mode = 0, ch = 0  }
    }
  }

  function PRO.mswDefaultName(idx)
    local d = PRO.MSW.DEFAULTS[idx]
    if not d then return "F" .. string.format("%02d", idx) end
    local lg = tx and tx.langIdx or 3
    if lg == 1 then return d.de elseif lg == 2 then return d.en else return d.pl end
  end

  function PRO.mswResetDefaults()
    PRO.MSW.count   = 16
    PRO.MSW.outMode = 1
    PRO.MSW.codedCh = 8
    PRO.MSW.pulse10 = 12
    PRO.MSW.bank    = 1
    PRO.MSW.selTile = 1
    PRO.MSW.selCfg  = 1
    PRO.MSW.lastTrig = 0
    PRO.MSW.selScene = 1
    PRO.MSW.q       = {}
    PRO.MSW.qScene  = 0
    PRO.MSW.qTotal  = 0
    PRO.MSW.sig     = { targetIdx = 4, dot10 = 2, active = false, id = 0, step = 0, nextT = 0, prevState = false, keyOn = false }
    PRO.MSW.items   = {}
    for i = 1, PRO.MSW.MAX do
      local d = PRO.MSW.DEFAULTS[i]
      PRO.MSW.items[i] = {
        name   = PRO.mswDefaultName(i),
        mode   = d and d.mode or 0,
        ch     = d and d.ch or 0,
        state  = false,
        momEnd = 0,
        swId   = 0,
        swPrev = false,
        grp    = 0,  -- 0=brak, 1..4=G1..G4 (Interlock)
        slow10 = 0   -- 0..60 (0.0..6.0s Slow Up/Dn)
      }
    end
    PRO.MSW.scenes = {}
    for s = 1, 6 do
      local sd = PRO.MSW.SCENE_DEFAULTS[s]
      PRO.MSW.scenes[s] = {
        name   = sd.name,
        mask   = sd.mask,
        step10 = sd.step10,
        swId   = 0,
        swPrev = false
      }
    end
    PRO.MSW.dirty = false
  end

  PRO.mswResetDefaults()

  function PRO.mswMarkDirty()
    PRO.MSW.dirty = true
    PRO.MSW.dirtyT = getTime()
  end

  function PRO.mswCountActive()
    local cnt = 0
    for i = 1, PRO.MSW.count do
      if PRO.MSW.items[i] and PRO.MSW.items[i].state then cnt = cnt + 1 end
    end
    return cnt
  end

  function PRO.mswCountMaskBits(mask)
    local m = math.max(0, math.floor(mask or 0))
    local cnt = 0
    for i = 0, PRO.MSW.count - 1 do
      if (math.floor(m / (2 ^ i)) % 2) == 1 then cnt = cnt + 1 end
    end
    return cnt
  end

  function PRO.mswSummaryTag()
    local act = PRO.mswCountActive()
    return string.format("%d/%d", act, PRO.MSW.count)
  end

  function PRO.mswWriteChLine(chIdx, wPct, tag, slow10)
    local maxId = SRVOPS.getMaxSourceId()
    if not (maxId and model and model.getMix and model.insertMix) then return false end
    local w = math.max(-100, math.min(100, math.floor(wPct or -100)))
    local sl = math.max(0, math.min(60, math.floor(slow10 or 0)))
    local tbl = {
      source      = maxId,
      weight      = w,
      offset      = 0,
      curveType   = 0,
      curveValue  = 0,
      multiplex   = 2,
      switch      = 0,
      flightModes = 0,
      slowUp      = sl,
      slowDown    = sl,
      delayUp     = 0,
      delayDown   = 0,
      name        = tag
    }
    local cnt = MIXOP.channelCount(chIdx)
    for ln = cnt - 1, 0, -1 do
      local okm, mx = pcall(model.getMix, chIdx, ln)
      if okm and mx and mx.name == tag then
        return etxSaveMix(chIdx, ln, tbl)
      end
    end
    if MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return false end
    local ok = pcall(model.insertMix, chIdx, cnt, tbl)
    if ok then tx.etxSyncTick = getTime() end
    return ok
  end

  function PRO.mswRemoveAllMixes()
    if not (model and model.deleteMix and model.getMix) then return end
    for ch = 0, 15 do
      local n = MIXOP.channelCount(ch)
      for ln = n - 1, 0, -1 do
        local okm, mx = pcall(model.getMix, ch, ln)
        if okm and mx and (mx.name == "MSW_F" or mx.name == "MSW_C") then
          pcall(model.deleteMix, ch, ln)
        end
      end
    end
    tx.etxSyncTick = getTime()
  end

  function PRO.mswCalcCodedPct()
    local pick = 0
    for i = 1, PRO.MSW.count do
      local it = PRO.MSW.items[i]
      if it and it.state and it.mode == 1 then pick = i; break end
    end
    if pick == 0 and PRO.MSW.lastTrig >= 1 and PRO.MSW.lastTrig <= PRO.MSW.count then
      local it = PRO.MSW.items[PRO.MSW.lastTrig]
      if it and it.state then pick = PRO.MSW.lastTrig end
    end
    if pick == 0 then
      for i = 1, PRO.MSW.count do
        local it = PRO.MSW.items[i]
        if it and it.state then pick = i; break end
      end
    end
    if pick == 0 then return -100, 0 end
    local step = 188.0 / math.max(1, PRO.MSW.count)
    local pct = math.floor(-88.0 + (pick - 0.5) * step + 0.5)
    return math.max(-95, math.min(100, pct)), pick
  end

  function PRO.mswSyncChannel(idx, overrideSlow)
    local it = PRO.MSW.items[idx]
    if not it then return end
    local sl = (overrideSlow ~= nil) and overrideSlow or (it.slow10 or 0)
    if (PRO.MSW.outMode == 1 or PRO.MSW.outMode == 3) and it.ch >= 1 and it.ch <= 16 then
      PRO.mswWriteChLine(it.ch - 1, it.state and 100 or -100, "MSW_F", sl)
    end
    if PRO.MSW.outMode == 2 or PRO.MSW.outMode == 3 then
      local pct = PRO.mswCalcCodedPct()
      PRO.mswWriteChLine(PRO.MSW.codedCh - 1, pct, "MSW_C", 0)
    end
  end

  function PRO.mswSyncAllOutputs()
    if PRO.MSW.outMode == 1 or PRO.MSW.outMode == 3 then
      for i = 1, PRO.MSW.count do
        local it = PRO.MSW.items[i]
        if it and it.ch >= 1 and it.ch <= 16 then
          PRO.mswWriteChLine(it.ch - 1, it.state and 100 or -100, "MSW_F", it.slow10 or 0)
        end
      end
    end
    if PRO.MSW.outMode == 2 or PRO.MSW.outMode == 3 then
      local pct = PRO.mswCalcCodedPct()
      PRO.mswWriteChLine(PRO.MSW.codedCh - 1, pct, "MSW_C", 0)
    end
  end

  function PRO.mswSetState(idx, wantOn, silent)
    local i = math.max(1, math.min(PRO.MSW.count, math.floor(idx or 1)))
    local it = PRO.MSW.items[i]
    if not it then return false end
    if wantOn and (it.grp or 0) >= 1 then
      for j = 1, PRO.MSW.count do
        if j ~= i then
          local o = PRO.MSW.items[j]
          if o and (o.grp or 0) == it.grp and o.state then
            o.state = false
            o.momEnd = 0
            if (PRO.MSW.outMode == 1 or PRO.MSW.outMode == 3) and o.ch >= 1 and o.ch <= 16 then
              PRO.mswWriteChLine(o.ch - 1, -100, "MSW_F", o.slow10 or 0)
            end
          end
        end
      end
    end
    it.state = wantOn and true or false
    it.momEnd = 0
    if it.state then PRO.MSW.lastTrig = i end
    if not silent and tx.sounds and tx.sounds.tastatur then
      playTone(it.state and 1650 or 980, 25, 0)
    end
    PRO.mswSyncChannel(i)
    PRO.mswMarkDirty()
    return true
  end

  function PRO.mswToggle(idx)
    local i = math.max(1, math.min(PRO.MSW.count, math.floor(idx or 1)))
    local it = PRO.MSW.items[i]
    if not it then return false end
    if it.mode == 1 then
      if (it.grp or 0) >= 1 then PRO.mswSetState(i, true, true) end
      it.state = true
      it.momEnd = getTime() + math.max(30, PRO.MSW.pulse10 * 10)
      PRO.MSW.lastTrig = i
      if tx.sounds.tastatur then playTone(1850, 40, 0) end
      PRO.mswSyncChannel(i)
      return true
    else
      return PRO.mswSetState(i, not it.state, false)
    end
  end

  function PRO.mswCaptureScene(scIdx)
    local s = math.max(1, math.min(6, math.floor(scIdx or PRO.MSW.selScene or 1)))
    local sc = PRO.MSW.scenes[s]
    if not sc then return false end
    local mask = 0
    for i = 1, PRO.MSW.count do
      local it = PRO.MSW.items[i]
      if it and it.mode == 0 and it.state then
        mask = mask + (2 ^ (i - 1))
      end
    end
    sc.mask = mask
    PRO.mswMarkDirty()
    playTone(1450, 45, 0); playTone(2050, 60, 20)
    return true
  end

  function PRO.mswRunScene(scIdx)
    local s = math.max(1, math.min(6, math.floor(scIdx or PRO.MSW.selScene or 1)))
    local sc = PRO.MSW.scenes[s]
    if not sc then return false end
    PRO.MSW.selScene = s
    PRO.MSW.q = {}
    local now = getTime()
    local stepT = math.max(0, (sc.step10 or 0) * 10)
    local delay = 0
    for i = 1, PRO.MSW.count do
      local it = PRO.MSW.items[i]
      if it and it.mode == 0 then
        local want = (math.floor((sc.mask or 0) / (2 ^ (i - 1))) % 2) == 1
        if it.state ~= want then
          if stepT == 0 then
            PRO.mswSetState(i, want, true)
          else
            PRO.MSW.q[#PRO.MSW.q + 1] = { idx = i, on = want, at = now + delay }
            delay = delay + stepT
          end
        end
      end
    end
    PRO.MSW.qScene = (#PRO.MSW.q > 0) and s or 0
    PRO.MSW.qTotal = #PRO.MSW.q
    if tx.sounds and tx.sounds.tastatur then playTone(1650, 40, 0) end
    return true
  end

  function PRO.mswStopSignal()
    local sg = PRO.MSW.sig
    if not sg.active then return end
    sg.active = false
    sg.keyOn = false
    sg.id = 0
    local it = PRO.MSW.items[sg.targetIdx]
    if it then
      it.state = sg.prevState
      PRO.mswSyncChannel(sg.targetIdx)
    end
  end

  function PRO.mswStartSignal(sigId)
    local sg = PRO.MSW.sig
    local id = math.max(1, math.min(#PRO.MSW.SIG_PATTERNS, math.floor(sigId or 1)))
    if sg.active and sg.id == id then
      PRO.mswStopSignal()
      if tx.sounds.tastatur then playTone(900, 35, 0) end
      return false
    end
    PRO.mswStopSignal()
    local it = PRO.MSW.items[sg.targetIdx]
    if not it then return false end
    sg.active    = true
    sg.id        = id
    sg.step      = 0
    sg.nextT     = 0
    sg.prevState = it.state
    sg.keyOn     = false
    return true
  end

  function PRO.mswAllOff()
    PRO.MSW.q = {}
    PRO.MSW.qScene = 0
    PRO.MSW.qTotal = 0
    PRO.mswStopSignal()
    local changed = false
    for i = 1, PRO.MSW.MAX do
      local it = PRO.MSW.items[i]
      if it and (it.state or it.momEnd > 0) then
        it.state = false
        it.momEnd = 0
        changed = true
      end
    end
    PRO.MSW.lastTrig = 0
    PRO.mswSyncAllOutputs()
    if changed then PRO.mswMarkDirty() end
  end

  function PRO.mswTick()
    local now = getTime()
    -- 1. Impulsy chwilowe (MOM) + wyzwalanie sprzetowe funkcji F01..F16
    for i = 1, PRO.MSW.count do
      local it = PRO.MSW.items[i]
      if it then
        if it.mode == 1 and it.state and it.momEnd > 0 and now >= it.momEnd then
          it.state = false
          it.momEnd = 0
          PRO.mswSyncChannel(i)
        end
        if (it.swId or 0) ~= 0 then
          local act = etxIsSwitchActive(it.swId)
          if act and (not it.swPrev) then PRO.mswToggle(i) end
          it.swPrev = act
        else
          it.swPrev = false
        end
      end
    end

    -- 2. Wyzwalanie sprzetowe scen S1..S6
    for s = 1, 6 do
      local sc = PRO.MSW.scenes[s]
      if sc and (sc.swId or 0) ~= 0 then
        local act = etxIsSwitchActive(sc.swId)
        if act and (not sc.swPrev) then PRO.mswRunScene(s) end
        sc.swPrev = act
      elseif sc then
        sc.swPrev = false
      end
    end

    -- 3. Kolejka kaskadowa sceny
    if #PRO.MSW.q > 0 then
      local head = PRO.MSW.q[1]
      if now >= head.at then
        table.remove(PRO.MSW.q, 1)
        PRO.mswSetState(head.idx, head.on, false)
        if #PRO.MSW.q == 0 then PRO.MSW.qScene = 0; PRO.MSW.qTotal = 0 end
      end
    end

    -- 4. Generator sygnalow manewrowych COLREG / Morse
    local sg = PRO.MSW.sig
    if sg.active and now >= sg.nextT then
      local pat = PRO.MSW.SIG_PATTERNS[sg.id]
      local it = PRO.MSW.items[sg.targetIdx]
      if not (pat and it) then
        PRO.mswStopSignal()
      else
        sg.step = sg.step + 1
        local tok = pat.seq[sg.step]
        if tok == nil then
          PRO.mswStopSignal()
        else
          local on = (tok > 0)
          local durT = math.max(10, math.abs(tok) * (sg.dot10 or 2) * 10)
          sg.keyOn = on
          sg.nextT = now + durT
          it.state = on
          PRO.mswSyncChannel(sg.targetIdx, 0)
          if on and tx.sounds and tx.sounds.tastatur then
            playTone(1250, math.min(350, durT * 8), 0)
          end
        end
      end
    end
  end

  function PRO.mswLoadConfig(modelName)
    PRO.mswResetDefaults()
    local raw = readSdFile("PTX16_MSW.cfg")
    if not raw then return false end
    local key = sanitizeModelKey(modelName or tx.etxModelName)
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k, body = string.match(line, "^M:([%w_%-]+)=(.*)$")
      if k == key and body then
        local segs = {}
        for p in string.gmatch(body, "[^|]+") do segs[#segs + 1] = p end
        local hdr = segs[1]
        if hdr then
          local h = {}
          for v in string.gmatch(hdr, "[^,]+") do h[#h + 1] = tonumber(v) end
          if #h >= 4 then
            PRO.MSW.count   = (h[1] == 8) and 8 or 16
            PRO.MSW.outMode = math.max(1, math.min(3, math.floor(h[2] or 1)))
            PRO.MSW.codedCh = math.max(1, math.min(16, math.floor(h[3] or 8)))
            PRO.MSW.pulse10 = math.max(3, math.min(50, math.floor(h[4] or 12)))
          end
        end
        local idx = 1
        for chunk in string.gmatch(segs[2] or "", "[^;]+") do
          if idx <= PRO.MSW.MAX then
            local nm, md, ch, st, sw, gr, sl = string.match(chunk, "^([^,]*),(%d+),(%d+),(%d+),([%-]?%d+),(%d+),(%d+)$")
            if not nm then
              nm, md, ch, st = string.match(chunk, "^([^,]*),(%d+),(%d+),(%d+)$")
              sw, gr, sl = 0, 0, 0
            end
            if nm then
              local it = PRO.MSW.items[idx]
              if #nm > 0 then it.name = string.sub(nm, 1, 7) end
              it.mode   = (tonumber(md) == 1) and 1 or 0
              it.ch     = math.max(0, math.min(16, tonumber(ch) or 0))
              it.state  = (it.mode == 0 and tonumber(st) == 1)
              it.momEnd = 0
              it.swId   = math.floor(tonumber(sw) or 0)
              it.swPrev = (it.swId ~= 0) and etxIsSwitchActive(it.swId) or false
              it.grp    = math.max(0, math.min(4, math.floor(tonumber(gr) or 0)))
              it.slow10 = math.max(0, math.min(60, math.floor(tonumber(sl) or 0)))
            end
          end
          idx = idx + 1
        end
        -- v30.0: opcjonalna sekcja scen i sygnalu
        if segs[3] and string.sub(segs[3], 1, 3) == "SC:" then
          local sIdx = 1
          for chunk in string.gmatch(string.sub(segs[3], 4), "[^;]+") do
            if sIdx <= 6 then
              local nm, msk, stp, sw = string.match(chunk, "^([^,]*),(%d+),(%d+),([%-]?%d+)$")
              if nm then
                local sc = PRO.MSW.scenes[sIdx]
                if #nm > 0 then sc.name = string.sub(nm, 1, 6) end
                sc.mask   = math.max(0, math.min(65535, tonumber(msk) or 0))
                sc.step10 = math.max(0, math.min(20, tonumber(stp) or 0))
                sc.swId   = math.floor(tonumber(sw) or 0)
                sc.swPrev = (sc.swId ~= 0) and etxIsSwitchActive(sc.swId) or false
              end
            end
            sIdx = sIdx + 1
          end
        end
        if segs[4] and string.sub(segs[4], 1, 3) == "SG:" then
          local ti, dt = string.match(string.sub(segs[4], 4), "^(%d+),(%d+)$")
          if ti then PRO.MSW.sig.targetIdx = math.max(1, math.min(16, tonumber(ti) or 4)) end
          if dt then PRO.MSW.sig.dot10 = math.max(1, math.min(5, tonumber(dt) or 2)) end
        end
        return true
      end
    end
    return false
  end

  function PRO.mswSaveConfig()
    local key = sanitizeModelKey(tx.etxModelName)
    local hdr = string.format("%d,%d,%d,%d", PRO.MSW.count, PRO.MSW.outMode, PRO.MSW.codedCh, PRO.MSW.pulse10)
    local parts = {}
    for i = 1, PRO.MSW.MAX do
      local it = PRO.MSW.items[i]
      local safeNm = string.gsub(it.name or ("F" .. i), "[,;|\r\n]", "")
      if #safeNm == 0 then safeNm = "F" .. tostring(i) end
      local stBit = (it.mode == 0 and it.state) and 1 or 0
      parts[i] = string.format("%s,%d,%d,%d,%d,%d,%d",
        string.sub(safeNm, 1, 7), it.mode or 0, it.ch or 0, stBit,
        math.floor(it.swId or 0), math.floor(it.grp or 0), math.floor(it.slow10 or 0))
    end
    local scParts = {}
    for s = 1, 6 do
      local sc = PRO.MSW.scenes[s]
      local snm = string.gsub(sc.name or ("S" .. s), "[,;|\r\n]", "")
      if #snm == 0 then snm = "S" .. tostring(s) end
      scParts[s] = string.format("%s,%d,%d,%d",
        string.sub(snm, 1, 6), math.floor(sc.mask or 0), math.floor(sc.step10 or 0), math.floor(sc.swId or 0))
    end
    local sgStr = string.format("SG:%d,%d", math.floor(PRO.MSW.sig.targetIdx or 4), math.floor(PRO.MSW.sig.dot10 or 2))
    local newLine = "M:" .. key .. "=" .. hdr .. "|" .. table.concat(parts, ";") .. "|SC:" .. table.concat(scParts, ";") .. "|" .. sgStr
    local outLines = {}
    local replaced = false
    local raw = readSdFile("PTX16_MSW.cfg")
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
    if writeSdFile("PTX16_MSW.cfg", table.concat(outLines, "\n") .. "\n") then
      PRO.MSW.dirty = false
      tx.sdBadgeTick = getTime()
      return true
    end
    return false
  end

  -- INFO 10: Kafelki F01..F16 (poprawione skalowanie 480x272 i 800x480 HD)
  function PRO.drawInfoMultiSwitch(cBg, cPx)
    if PRO.MSW.count <= 8 then PRO.MSW.bank = 1 end
    local bankStart = (PRO.MSW.bank == 2) and 9 or 1
    local bankEnd   = bankStart + 7
    local mTag = (PRO.MSW.outMode == 1 and "DIR") or ((PRO.MSW.outMode == 2) and ("C" .. PRO.MSW.codedCh) or ("D+C" .. PRO.MSW.codedCh))

    lcd.drawText(LCD_X + 7, LCD_Y + 4, "<", cPx + GFX.fTinyB)
    local bankTag = (PRO.MSW.count > 8) and string.format("[%d-%d]", bankStart, bankEnd) or "[1-8]"
    lcd.drawText(LCD_X + 20, LCD_Y + 4, "MULTISWITCH " .. bankTag, cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 4, string.format("%d/%d %s", PRO.mswCountActive(), PRO.MSW.count, mTag), cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + LCD_W - 7, LCD_Y + 4, ">", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

    local gx0, gy0 = LCD_X + 12, LCD_Y + 25
    local tw, th, gapX, gapY = 104, 56, 5, 6
    local fTiny = GFX.fTiny
    for k = 0, 7 do
      local fIdx = bankStart + k
      local it = PRO.MSW.items[fIdx]
      local col = k % 4
      local row = math.floor(k / 4)
      local x = gx0 + col * (tw + gapX)
      local y = gy0 + row * (th + gapY)
      local isOn = it and it.state
      local isSel = (fIdx == PRO.MSW.selTile)

      if isOn then
        lcd.drawFilledRectangle(x, y, tw, th, cPx)
        if isSel then lcd.drawRectangle(x + 2, y + 2, tw - 4, th - 4, cBg) end
      else
        lcd.drawRectangle(x, y, tw, th, cPx)
        if isSel then lcd.drawRectangle(x + 2, y + 2, tw - 4, th - 4, cPx) end
      end

      local fg = isOn and cBg or cPx
      local chTag = (it and it.ch > 0) and ("C" .. tostring(it.ch)) or ((PRO.MSW.outMode >= 2) and "COD" or "---")
      local tpTag = (it and it.mode == 1) and "M" or "L"
      local hwTag = (it and (it.swId or 0) ~= 0) and "*" or ""
      local grTag = (it and (it.grp or 0) > 0) and ("G" .. tostring(it.grp)) or ""
      lcd.drawText(x + 5, y + 3, string.format("%02d%s%s", fIdx, tpTag, hwTag), fg + fTiny)
      lcd.drawText(x + tw - 5, y + 3, chTag, fg + fTiny + A_RIGHT)
      lcd.drawText(x + math.floor(tw / 2), y + 18, string.sub((it and it.name) or ("F" .. fIdx), 1, 7), fg + GFX.fSmlB + A_CENTER)
      if #grTag > 0 then
        lcd.drawText(x + 5, y + 41, grTag, fg + fTiny)
      end
      lcd.drawText(x + math.floor(tw / 2), y + 41, isOn and tr("on") or tr("off"), fg + fTiny + A_CENTER)
      if it and (it.slow10 or 0) > 0 then
        lcd.drawText(x + tw - 5, y + 41, string.format("%.0fs", (it.slow10 or 0) / 10.0), fg + fTiny + A_RIGHT)
      end
    end

    lcd.drawLine(LCD_X + 10, LCD_Y + 146, LCD_X + LCD_W - 10, LCD_Y + 146, DOTTED, cPx)
    lcd.drawText(LCD_CX, LCD_Y + 150, tr("mswHint"), cPx + fTiny + A_CENTER)
  end

  -- INFO 11: MultiSwitch SCENY (2x3) + Generator sygnalow COLREG / Morse (5 przyciskow)
  function PRO.drawInfoMswScenes(cBg, cPx)
    local sg = PRO.MSW.sig
    local tgt = PRO.MSW.items[sg.targetIdx]
    local tgtLbl = string.format("SIG:F%02d %s", sg.targetIdx, string.sub((tgt and tgt.name) or "", 1, 6))
    local fTiny = GFX.fTiny

    lcd.drawText(LCD_X + 7, LCD_Y + 4, "<", cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + 20, LCD_Y + 4, "MULTISWITCH [SCENY]", cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 4, tgtLbl, cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + LCD_W - 7, LCD_Y + 4, ">", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

    -- 6 kafelkow scen (2 rzedy x 3 kolumny)
    local gx0, gy0 = LCD_X + 12, LCD_Y + 24
    local tw, th, gapX, gapY = 140, 39, 6, 5
    for s = 1, 6 do
      local sc = PRO.MSW.scenes[s]
      local col = (s - 1) % 3
      local row = math.floor((s - 1) / 3)
      local x = gx0 + col * (tw + gapX)
      local y = gy0 + row * (th + gapY)
      local isRun = (PRO.MSW.qScene == s and #PRO.MSW.q > 0)
      local isSel = (s == PRO.MSW.selScene)
      if isRun then
        lcd.drawFilledRectangle(x, y, tw, th, cPx)
        if isSel then lcd.drawRectangle(x + 2, y + 2, tw - 4, th - 4, cBg) end
      else
        lcd.drawRectangle(x, y, tw, th, cPx)
        if isSel then lcd.drawRectangle(x + 2, y + 2, tw - 4, th - 4, cPx) end
      end
      local fg = isRun and cBg or cPx
      local hw = (sc.swId or 0) ~= 0 and "*" or ""
      lcd.drawText(x + 5, y + 2, "S" .. s .. hw, fg + fTiny)
      lcd.drawText(x + tw - 5, y + 2, (sc.step10 > 0) and string.format("%.1fs", sc.step10 / 10.0) or "0s", fg + fTiny + A_RIGHT)
      lcd.drawText(x + math.floor(tw / 2), y + 11, string.sub(sc.name or ("S" .. s), 1, 6), fg + GFX.fSmlB + A_CENTER)
      local sub = isRun and string.format("%d/%d", PRO.MSW.qTotal - #PRO.MSW.q, PRO.MSW.qTotal)
        or (tostring(PRO.mswCountMaskBits(sc.mask)) .. " fkt")
      lcd.drawText(x + math.floor(tw / 2), y + 27, sub, fg + fTiny + A_CENTER)
    end

    -- Pasek 5 sygnalow COLREG / Morse
    local sy, bw, bh, bgap = LCD_Y + 113, 82, 28, 5
    for i = 1, 5 do
      local pat = PRO.MSW.SIG_PATTERNS[i]
      local bx = LCD_X + 12 + (i - 1) * (bw + bgap)
      local act = (sg.active and sg.id == i)
      local inv = act and sg.keyOn
      if inv then
        lcd.drawFilledRectangle(bx, sy, bw, bh, cPx)
      else
        lcd.drawRectangle(bx, sy, bw, bh, cPx)
        if act then lcd.drawRectangle(bx + 2, sy + 2, bw - 4, bh - 4, cPx) end
      end
      lcd.drawText(bx + math.floor(bw / 2), sy + 7, pat.tag, (inv and cBg or cPx) + GFX.fTinyB + A_CENTER)
    end

    lcd.drawLine(LCD_X + 10, LCD_Y + 146, LCD_X + LCD_W - 10, LCD_Y + 146, DOTTED, cPx)
    lcd.drawText(LCD_CX, LCD_Y + 150, tr("mswScHint"), cPx + fTiny + A_CENTER)
  end

  function PRO.drawMswConfigPanel(cBg, cPx)
    local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
    local fTiny = GFX.fTiny
    lcd.drawRectangle(gx, gy, gw, gh, cPx)
    lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
    lcd.drawText(gx + math.floor(gw / 2), gy + 3, string.format("MSW %d/%d  F%02d", PRO.mswCountActive(), PRO.MSW.count, PRO.MSW.selCfg), cBg + GFX.fTinyB + A_CENTER)

    local cw, ch = 36, 17
    local x0, y0 = gx + 8, gy + 22
    for i = 1, PRO.MSW.MAX do
      local col = (i - 1) % 4
      local row = math.floor((i - 1) / 4)
      local x = x0 + col * (cw + 3)
      local y = y0 + row * (ch + 3)
      local it = PRO.MSW.items[i]
      local en = (i <= PRO.MSW.count)
      local isOn = en and it and it.state
      local isSel = (i == PRO.MSW.selCfg)
      local lbl = en and (string.format("%02d", i) .. ((it and (it.swId or 0) ~= 0) and "*" or "")) or "--"
      if isOn then
        lcd.drawFilledRectangle(x, y, cw, ch, cPx)
        lcd.drawText(x + math.floor(cw / 2), y + 2, lbl, cBg + GFX.fTinyB + A_CENTER)
      else
        if en then lcd.drawRectangle(x, y, cw, ch, cPx) end
        lcd.drawText(x + math.floor(cw / 2), y + 2, lbl, cPx + fTiny + A_CENTER)
      end
      if isSel then lcd.drawRectangle(x - 1, y - 1, cw + 2, ch + 2, cPx) end
    end

    lcd.drawLine(gx + 6, gy + 103, gx + gw - 6, gy + 103, DOTTED, cPx)
    local cur = PRO.MSW.items[PRO.MSW.selCfg]
    local gStr = (cur and (cur.grp or 0) > 0) and ("G" .. cur.grp) or "--"
    local swStr = (cur and (cur.swId or 0) ~= 0) and etxGetSwitchLabel(cur.swId) or "--"
    lcd.drawText(gx + math.floor(gw / 2), gy + 106, string.format("HW:%s %s S:%.1fs", swStr, gStr, (cur and cur.slow10 or 0) / 10.0), cPx + fTiny + A_CENTER)
    local codPct, codPick = PRO.mswCalcCodedPct()
    local foot = (PRO.MSW.outMode >= 2)
      and string.format("COD CH%d:%+d%% F%02d", PRO.MSW.codedCh, codPct, codPick)
      or  string.format("DIR: F%02d -> %s", PRO.MSW.selCfg, (cur and cur.ch > 0) and ("CH" .. cur.ch) or "---")
    lcd.drawText(gx + math.floor(gw / 2), gy + 119, foot, cPx + fTiny + A_CENTER)
  end
end
