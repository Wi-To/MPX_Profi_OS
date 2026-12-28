-- ============================================================================
-- PTX16_MODS/mxa.lua - Mischer-Assistent v2 (12 szablonow + Kursy zagla 4P, v30.0)
-- ============================================================================
return function(E)
  local PRO, tx, GFX, lcd = E.PRO, E.tx, E.GFX, E.lcd
  local L10N, tr, onOff = E.L10N, E.tr, E.onOff
  local A_CENTER, A_RIGHT = E.A_CENTER, E.A_RIGHT
  local LCD_X, LCD_Y, LCD_W, LCD_CX = E.LCD_X, E.LCD_Y, E.LCD_W, E.LCD_CX
  local GV, MIXOP, SRVOPS, SEQ = E.GV, E.MIXOP, E.SRVOPS, E.SEQ
  local readSdFile, writeSdFile, sanitizeModelKey = E.readSdFile, E.writeSdFile, E.sanitizeModelKey
  local etxGetOutput, etxSetOutput = E.etxGetOutput, E.etxSetOutput
  local etxInsertCustomMix = E.etxInsertCustomMix
  local etxGetSwitchLabel, etxIsSwitchActive = E.etxGetSwitchLabel, E.etxIsSwitchActive
  local etxFormatFmMask, etxFormatFmRootTag = E.etxFormatFmMask, E.etxFormatFmRootTag
  local etxSetLogicalSwitch = E.etxSetLogicalSwitch

-- MISCHER-ASSISTENT v29.0 (12 SZABLONOW: +WINDA ZAGLOWA +STER STRUMIENIOWY +DZWIG 2D)
-- ============================================================================
PRO.MXA = {
  TYPES    = { "BUTTERFLY", "COMBI", "VTAIL", "DELTA", "SNAPFLAP", "TWINMOT", "AILDIFF", "CHCLONE", "ZEROTURN", "SAILWINCH", "BOWTHR", "TURRET2D" },
  TAGS     = { MA_BF = true, MA_CB = true, MA_VT = true, MA_DL = true, MA_SF = true, MA_TM = true, MA_DF = true, MA_CL = true, MA_ZT = true, MA_SW = true, MA_BT = true, MA_TR = true },
  TAG_BY   = { "MA_BF", "MA_CB", "MA_VT", "MA_DL", "MA_SF", "MA_TM", "MA_DF", "MA_CL", "MA_ZT", "MA_SW", "MA_BT", "MA_TR" },
  BF_SRCS  = { "LS", "THR", "RS", "S1" },
  ZT_AXES  = { "RUD", "AIL" },
  SW_SRCS  = { "THR", "ELE", "LS", "RS" },
  SW_TRIMS = { "S1", "S2", "LS", "RS" },
  BT_AXES  = { "RUD", "AIL", "S1" },
  TR_SRCS  = { "RUD", "AIL", "LS", "S1", "RS", "S2", "ELE", "THR" },
  typeIdx  = 1,
  cfg      = {},
  dirty    = false,
  dirtyT   = 0
}

function PRO.mxaResetDefaults()
  PRO.MXA.typeIdx = 1
  PRO.MXA.cfg = {
    [1] = { srcIdx = 1, chA = 1, chB = 5, chC = 6, chD = 7, chComp = 2, w1 = 45,  w2 = -75, compW = -12, swId = 0, fmMask = 0 },
    [2] = { chA = 3, w1 = 35, swId = 0, fmMask = 0 },
    [3] = { chA = 2, chB = 3, w1 = 60, w2 = 50, fmMask = 0 },
    [4] = { chA = 1, chB = 2, w1 = 60, w2 = 50, fmMask = 0 },
    [5] = { chA = 6, chB = 7, w1 = 25, swId = 0, fmMask = 0 },
    [6] = { chA = 1, chB = 2, w1 = 100, w2 = 45, swId = 0, fmMask = 0 },
    [7] = { chA = 1, chB = 5, w1 = 100, w2 = 35, mir = true, swId = 0, fmMask = 0 },
    [8] = { chA = 1, chB = 5, mode = 1, w1 = 100, mir = false, copyOut = true, swId = 0, fmMask = 0 },
    [9]  = { chA = 1, chB = 2, steerIdx = 1, w1 = 100, w2 = 100, revB = false, swId = 0, fmMask = 0 },
    [10] = { srcIdx = 1, trimIdx = 1, chA = 3, chB = 5, w1 = 90, w2 = 30, gustW = 20, swId = 0, fmMask = 0, sailMode = 1, cPos = { -85, -25, 35, 90 }, cIdx = 1, jibOff = 0, gustRet10 = 15, gustPulse = false },
    [11] = { chA = 6, steerIdx = 1, w1 = 80, thrCut = 20, swId = 0, fmMask = 0 },
    [12] = { srcA = 1, srcB = 7, chA = 7, chB = 8, w1 = 80, w2 = 70, slow10 = 15, swId = 0, fmMask = 0 }
  }
end

PRO.mxaResetDefaults()

function PRO.mxaCur()
  local idx = math.max(1, math.min(#PRO.MXA.TYPES, PRO.MXA.typeIdx or 1))
  if not PRO.MXA.cfg[idx] then PRO.mxaResetDefaults() end
  return PRO.MXA.cfg[idx]
end

function PRO.mxaMarkDirty()
  PRO.MXA.dirty = true
  PRO.MXA.dirtyT = getTime()
end

function PRO.mxaSetType(tIdx)
  PRO.MXA.typeIdx = math.max(1, math.min(#PRO.MXA.TYPES, tIdx or 1))
  PRO.mxaMarkDirty()
end

function PRO.mxaSyncDiffFromEdgeTx()
  local c = PRO.MXA.cfg[7]
  if not (c and model and model.getMixesCount and model.getMix) then return false end
  local found = {}
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = 0, n - 1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx and mx.name == "MA_DF" and (mx.multiplex or 0) == 2 then
        found[#found + 1] = { ch = ch + 1, mx = mx }
      end
    end
  end
  if #found >= 1 then
    local a = found[1]
    c.chA    = a.ch
    c.w1     = a.mx.weight or 100
    c.w2     = ((a.mx.curveType or 0) == 0) and (a.mx.curveValue or 0) or 0
    c.swId   = a.mx.switch or 0
    c.fmMask = (a.mx.flightModes or 0) % 512
    if #found >= 2 then
      local b = found[2]
      c.chB = b.ch
      local wA = a.mx.weight or 100
      local wB = b.mx.weight or -100
      c.mir = (wB == GV.invertWeight(wA))
    end
    return true
  end
  return false
end

function PRO.mxaLoadConfig(modelName)
  PRO.mxaResetDefaults()
  PRO.MXA.dirty = false
  local raw = readSdFile("PTX16_MXA.cfg")
  local loaded = false
  if raw then
    local key = sanitizeModelKey(modelName or tx.etxModelName)
    for line in string.gmatch(raw, "[^\r\n]+") do
      local k, body = string.match(line, "^M:([%w_%-]+)=(.*)$")
      if k == key and body then
        local segs = {}
        for part in string.gmatch(body, "[^|]+") do segs[#segs + 1] = part end
        local function nums(s)
          local a = {}
          for v in string.gmatch(s or "", "[^,]+") do a[#a + 1] = tonumber(v) end
          return a
        end
        local t = tonumber(segs[1])
        if t and t >= 1 and t <= #PRO.MXA.TYPES then PRO.MXA.typeIdx = math.floor(t) end
        local n1 = nums(segs[2])
        if #n1 >= 11 then
          local c = PRO.MXA.cfg[1]
          c.srcIdx = math.max(1, math.min(#PRO.MXA.BF_SRCS, math.floor(n1[1] or 1)))
          c.chA    = math.max(1, math.min(16, math.floor(n1[2] or 1)))
          c.chB    = math.max(1, math.min(16, math.floor(n1[3] or 5)))
          c.chC    = math.max(1, math.min(16, math.floor(n1[4] or 6)))
          c.chD    = math.max(1, math.min(16, math.floor(n1[5] or 7)))
          c.chComp = math.max(0, math.min(16, math.floor(n1[6] or 2)))
          c.w1     = math.max(-100, math.min(100, math.floor(n1[7] or 45)))
          c.w2     = math.max(-100, math.min(100, math.floor(n1[8] or -75)))
          c.compW  = math.max(-50, math.min(50, math.floor(n1[9] or -12)))
          c.swId   = math.floor(n1[10] or 0)
          c.fmMask = math.floor(n1[11] or 0) % 512
        end
        local n2 = nums(segs[3])
        if #n2 >= 4 then
          local c = PRO.MXA.cfg[2]
          c.chA    = math.max(1, math.min(16, math.floor(n2[1] or 3)))
          c.w1     = math.max(-100, math.min(100, math.floor(n2[2] or 35)))
          c.swId   = math.floor(n2[3] or 0)
          c.fmMask = math.floor(n2[4] or 0) % 512
        end
        local n3 = nums(segs[4])
        if #n3 >= 5 then
          local c = PRO.MXA.cfg[3]
          c.chA    = math.max(1, math.min(16, math.floor(n3[1] or 2)))
          c.chB    = math.max(1, math.min(16, math.floor(n3[2] or 3)))
          c.w1     = math.max(-100, math.min(100, math.floor(n3[3] or 60)))
          c.w2     = math.max(-100, math.min(100, math.floor(n3[4] or 50)))
          c.fmMask = math.floor(n3[5] or 0) % 512
        end
        local n4 = nums(segs[5])
        if #n4 >= 5 then
          local c = PRO.MXA.cfg[4]
          c.chA    = math.max(1, math.min(16, math.floor(n4[1] or 1)))
          c.chB    = math.max(1, math.min(16, math.floor(n4[2] or 2)))
          c.w1     = math.max(-100, math.min(100, math.floor(n4[3] or 60)))
          c.w2     = math.max(-100, math.min(100, math.floor(n4[4] or 50)))
          c.fmMask = math.floor(n4[5] or 0) % 512
        end
        local n5 = nums(segs[6])
        if #n5 >= 5 then
          local c = PRO.MXA.cfg[5]
          c.chA    = math.max(1, math.min(16, math.floor(n5[1] or 6)))
          c.chB    = math.max(1, math.min(16, math.floor(n5[2] or 7)))
          c.w1     = math.max(-100, math.min(100, math.floor(n5[3] or 25)))
          c.swId   = math.floor(n5[4] or 0)
          c.fmMask = math.floor(n5[5] or 0) % 512
        end
        local n6 = nums(segs[7])
        if #n6 >= 6 then
          local c = PRO.MXA.cfg[6]
          c.chA    = math.max(1, math.min(16, math.floor(n6[1] or 1)))
          c.chB    = math.max(1, math.min(16, math.floor(n6[2] or 2)))
          c.w1     = math.max(-100, math.min(100, math.floor(n6[3] or 100)))
          c.w2     = math.max(-100, math.min(100, math.floor(n6[4] or 45)))
          c.swId   = math.floor(n6[5] or 0)
          c.fmMask = math.floor(n6[6] or 0) % 512
        end
        local n7 = nums(segs[8])
        if #n7 >= 7 then
          local c = PRO.MXA.cfg[7]
          c.chA    = math.max(1, math.min(16, math.floor(n7[1] or 1)))
          c.chB    = math.max(1, math.min(16, math.floor(n7[2] or 5)))
          c.w1     = math.floor(n7[3] or 100)
          c.w2     = math.floor(n7[4] or 35)
          c.mir    = (n7[5] == 1)
          c.swId   = math.floor(n7[6] or 0)
          c.fmMask = math.floor(n7[7] or 0) % 512
        end
        local n8 = nums(segs[9])
        if #n8 >= 8 then
          local c = PRO.MXA.cfg[8]
          c.chA     = math.max(1, math.min(16, math.floor(n8[1] or 1)))
          c.chB     = math.max(1, math.min(16, math.floor(n8[2] or 5)))
          c.mode    = math.max(1, math.min(2, math.floor(n8[3] or 1)))
          c.w1      = math.floor(n8[4] or 100)
          c.mir     = (n8[5] == 1)
          c.copyOut = (n8[6] == 1)
          c.swId    = math.floor(n8[7] or 0)
          c.fmMask  = math.floor(n8[8] or 0) % 512
        end
        local n9 = nums(segs[10])
        if #n9 >= 8 then
          local c = PRO.MXA.cfg[9]
          c.chA      = math.max(1, math.min(16, math.floor(n9[1] or 1)))
          c.chB      = math.max(1, math.min(16, math.floor(n9[2] or 2)))
          c.steerIdx = math.max(1, math.min(2, math.floor(n9[3] or 1)))
          c.w1       = math.max(20, math.min(100, math.floor(n9[4] or 100)))
          c.w2       = math.max(10, math.min(100, math.floor(n9[5] or 100)))
          c.revB     = (n9[6] == 1)
          c.swId     = math.floor(n9[7] or 0)
          c.fmMask   = math.floor(n9[8] or 0) % 512
        end
        local n10 = nums(segs[11])
        if #n10 >= 9 then
          local c = PRO.MXA.cfg[10]
          c.srcIdx  = math.max(1, math.min(#PRO.MXA.SW_SRCS, math.floor(n10[1] or 1)))
          c.trimIdx = math.max(1, math.min(#PRO.MXA.SW_TRIMS, math.floor(n10[2] or 1)))
          c.chA     = math.max(1, math.min(16, math.floor(n10[3] or 3)))
          c.chB     = math.max(1, math.min(16, math.floor(n10[4] or 5)))
          c.w1      = math.max(50, math.min(100, math.floor(n10[5] or 90)))
          c.w2      = math.max(0, math.min(50, math.floor(n10[6] or 30)))
          c.gustW   = math.max(0, math.min(40, math.floor(n10[7] or 20)))
          c.swId    = math.floor(n10[8] or 0)
          c.fmMask  = math.floor(n10[9] or 0) % 512
          if #n10 >= 16 then
            c.sailMode  = math.max(1, math.min(3, math.floor(n10[10] or 1)))
            c.cPos      = {
              math.max(-100, math.min(100, math.floor(n10[11] or -85))),
              math.max(-100, math.min(100, math.floor(n10[12] or -25))),
              math.max(-100, math.min(100, math.floor(n10[13] or 35))),
              math.max(-100, math.min(100, math.floor(n10[14] or 90)))
            }
            c.jibOff    = math.max(-30, math.min(30, math.floor(n10[15] or 0)))
            c.gustRet10 = math.max(0, math.min(30, math.floor(n10[16] or 15)))
          end
        end
        local n11 = nums(segs[12])
        if #n11 >= 6 then
          local c = PRO.MXA.cfg[11]
          c.chA      = math.max(1, math.min(16, math.floor(n11[1] or 6)))
          c.steerIdx = math.max(1, math.min(#PRO.MXA.BT_AXES, math.floor(n11[2] or 1)))
          c.w1       = math.max(20, math.min(100, math.floor(n11[3] or 80)))
          c.thrCut   = math.max(0, math.min(60, math.floor(n11[4] or 20)))
          c.swId     = math.floor(n11[5] or 0)
          c.fmMask   = math.floor(n11[6] or 0) % 512
        end
        local n12 = nums(segs[13])
        if #n12 >= 9 then
          local c = PRO.MXA.cfg[12]
          c.srcA   = math.max(1, math.min(#PRO.MXA.TR_SRCS, math.floor(n12[1] or 1)))
          c.srcB   = math.max(1, math.min(#PRO.MXA.TR_SRCS, math.floor(n12[2] or 7)))
          c.chA    = math.max(1, math.min(16, math.floor(n12[3] or 7)))
          c.chB    = math.max(1, math.min(16, math.floor(n12[4] or 8)))
          c.w1     = math.max(20, math.min(100, math.floor(n12[5] or 80)))
          c.w2     = math.max(20, math.min(100, math.floor(n12[6] or 70)))
          c.slow10 = math.max(0, math.min(60, math.floor(n12[7] or 15)))
          c.swId   = math.floor(n12[8] or 0)
          c.fmMask = math.floor(n12[9] or 0) % 512
        end
        loaded = true
        break
      end
    end
  end
  if not loaded then
    PRO.mxaSyncDiffFromEdgeTx()
  end
  return loaded
end

function PRO.mxaSaveConfig()
  local key = sanitizeModelKey(tx.etxModelName)
  local c1, c2, c3, c4 = PRO.MXA.cfg[1], PRO.MXA.cfg[2], PRO.MXA.cfg[3], PRO.MXA.cfg[4]
  local c5, c6, c7 = PRO.MXA.cfg[5], PRO.MXA.cfg[6], PRO.MXA.cfg[7]
  local c8, c9 = PRO.MXA.cfg[8], PRO.MXA.cfg[9]
  local c10, c11, c12 = PRO.MXA.cfg[10], PRO.MXA.cfg[11], PRO.MXA.cfg[12]
  local s1 = string.format("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d",
    c1.srcIdx, c1.chA, c1.chB, c1.chC, c1.chD, c1.chComp, c1.w1, c1.w2, c1.compW, c1.swId, c1.fmMask % 512)
  local s2 = string.format("%d,%d,%d,%d", c2.chA, c2.w1, c2.swId, c2.fmMask % 512)
  local s3 = string.format("%d,%d,%d,%d,%d", c3.chA, c3.chB, c3.w1, c3.w2, c3.fmMask % 512)
  local s4 = string.format("%d,%d,%d,%d,%d", c4.chA, c4.chB, c4.w1, c4.w2, c4.fmMask % 512)
  local s5 = string.format("%d,%d,%d,%d,%d", c5.chA, c5.chB, c5.w1, c5.swId, c5.fmMask % 512)
  local s6 = string.format("%d,%d,%d,%d,%d,%d", c6.chA, c6.chB, c6.w1, c6.w2, c6.swId, c6.fmMask % 512)
  local s7 = string.format("%d,%d,%d,%d,%d,%d,%d", c7.chA, c7.chB, math.floor(c7.w1), math.floor(c7.w2), c7.mir and 1 or 0, c7.swId, c7.fmMask % 512)
  local s8 = string.format("%d,%d,%d,%d,%d,%d,%d,%d", c8.chA, c8.chB, c8.mode or 1, math.floor(c8.w1), c8.mir and 1 or 0, c8.copyOut and 1 or 0, c8.swId, c8.fmMask % 512)
  local s9 = string.format("%d,%d,%d,%d,%d,%d,%d,%d", c9.chA, c9.chB, c9.steerIdx or 1, math.floor(c9.w1), math.floor(c9.w2), c9.revB and 1 or 0, c9.swId, c9.fmMask % 512)
  local cp = c10.cPos or { -85, -25, 35, 90 }
  local s10 = string.format("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d", c10.srcIdx or 1, c10.trimIdx or 1, c10.chA, c10.chB, c10.w1, c10.w2, c10.gustW or 0, c10.swId or 0, (c10.fmMask or 0) % 512, c10.sailMode or 1, cp[1] or -85, cp[2] or -25, cp[3] or 35, cp[4] or 90, c10.jibOff or 0, c10.gustRet10 or 15)
  local s11 = string.format("%d,%d,%d,%d,%d,%d", c11.chA, c11.steerIdx or 1, c11.w1, c11.thrCut or 20, c11.swId or 0, (c11.fmMask or 0) % 512)
  local s12 = string.format("%d,%d,%d,%d,%d,%d,%d,%d,%d", c12.srcA or 1, c12.srcB or 7, c12.chA, c12.chB, c12.w1, c12.w2, c12.slow10 or 15, c12.swId or 0, (c12.fmMask or 0) % 512)
  local newLine = string.format("M:%s=%d|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s", key, PRO.MXA.typeIdx, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11, s12)

  local outLines = {}
  local replaced = false
  local raw = readSdFile("PTX16_MXA.cfg")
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
  if writeSdFile("PTX16_MXA.cfg", table.concat(outLines, "\n") .. "\n") then
    PRO.MXA.dirty = false
    tx.sdBadgeTick = getTime()
    return true
  end
  return false
end

function PRO.mxaFindSrcId(lblOrKey)
  local up = string.upper(lblOrKey or "")
  for _, s in ipairs(E.getMixSources()) do
    if s.label == up then return s.id end
  end
  if getFieldInfo then
    local ok, fi = pcall(getFieldInfo, string.lower(lblOrKey or ""))
    if ok and fi and fi.id then return fi.id end
  end
  return nil
end

function PRO.mxaCountLines(onlyTag)
  local cnt = 0
  if not (model and model.getMixesCount and model.getMix) then return 0 end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = 0, n - 1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx then
        if onlyTag then
          if mx.name == onlyTag then cnt = cnt + 1 end
        elseif PRO.MXA.TAGS[mx.name] then
          cnt = cnt + 1
        end
      end
    end
  end
  return cnt
end

function PRO.mxaSummary()
  local n = PRO.mxaCountLines(nil)
  return (n > 0) and (tostring(n) .. " L") or "12x"
end

function PRO.mxaRemoveLines(onlyTag)
  if not (model and model.deleteMix and model.getMix) then return end
  for ch = 0, 15 do
    local n = MIXOP.channelCount(ch)
    for ln = n - 1, 0, -1 do
      local okm, mx = pcall(model.getMix, ch, ln)
      if okm and mx then
        local match = onlyTag and (mx.name == onlyTag) or (PRO.MXA.TAGS[mx.name] == true)
        if match then pcall(model.deleteMix, ch, ln) end
      end
    end
  end
  tx.etxSyncTick = getTime()
end

function PRO.mxaApplyToEdgeTx()
  local m = PRO.MXA
  local tIdx = m.typeIdx
  local c = PRO.mxaCur()
  local tag = m.TAG_BY[tIdx] or "MA_BF"
  local fmM = (c.fmMask or 0) % 512
  PRO.mxaRemoveLines(tag)

  local added = 0
  local function addLn(chNum, srcLbl, w, mpx, sw, fmArg, cType, cVal)
    if not chNum or chNum < 1 or chNum > 16 then return end
    local sid = PRO.mxaFindSrcId(srcLbl)
    if not sid then return end
    if MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return end
    local wFinal = w or 100
    if not GV.decodeParam(wFinal, 100, false) then
      wFinal = math.max(-125, math.min(125, math.floor(wFinal)))
    end
    local cvFinal = cVal or 0
    if (cType or 0) == 0 and (not GV.decodeParam(cvFinal, 0, true)) then
      cvFinal = math.max(-100, math.min(100, math.floor(cvFinal)))
    end
    if etxInsertCustomMix(chNum - 1, sid, wFinal, mpx or 0, sw or 0, tag, (fmArg or 0) % 512, cType or 0, cvFinal) then
      added = added + 1
    end
  end

  if tIdx == 1 then
    local sLbl = m.BF_SRCS[c.srcIdx] or "LS"
    addLn(c.chA, sLbl, c.w1, 0, c.swId, fmM)
    addLn(c.chB, sLbl, c.w1, 0, c.swId, fmM)
    addLn(c.chC, sLbl, c.w2, 0, c.swId, fmM)
    addLn(c.chD, sLbl, c.w2, 0, c.swId, fmM)
    if c.chComp >= 1 and c.compW ~= 0 then
      addLn(c.chComp, sLbl, c.compW, 0, c.swId, fmM)
    end
  elseif tIdx == 2 then
    addLn(c.chA, "AIL", c.w1, 0, c.swId, fmM)
  elseif tIdx == 3 then
    addLn(c.chA, "ELE", c.w1, 2, 0, fmM)
    addLn(c.chA, "RUD", c.w2, 0, 0, fmM)
    addLn(c.chB, "ELE", c.w1, 2, 0, fmM)
    addLn(c.chB, "RUD", -c.w2, 0, 0, fmM)
  elseif tIdx == 4 then
    addLn(c.chA, "ELE", c.w1, 2, 0, fmM)
    addLn(c.chA, "AIL", c.w2, 0, 0, fmM)
    addLn(c.chB, "ELE", c.w1, 2, 0, fmM)
    addLn(c.chB, "AIL", -c.w2, 0, 0, fmM)
  elseif tIdx == 5 then
    addLn(c.chA, "ELE", c.w1, 0, c.swId, fmM)
    addLn(c.chB, "ELE", c.w1, 0, c.swId, fmM)
  elseif tIdx == 6 then
    -- 2x SILNIK: gaz bazowy dziala zawsze (FM=WSZ), a roznicowanie kierunkiem ma przelacznik + maske FM0..8
    addLn(c.chA, "THR", c.w1, 2, 0, 0)
    addLn(c.chA, "RUD", c.w2, 0, c.swId, fmM)
    addLn(c.chB, "THR", c.w1, 2, 0, 0)
    addLn(c.chB, "RUD", -c.w2, 0, c.swId, fmM)
  elseif tIdx == 7 then
    -- ROZNICOWANIE LOTEK (DIFFERENZIERUNG) Z OBSLUGA GV1..9, PRZELACZNIKA I FAZ LOTU FM0..8
    local wA = c.w1
    local dA = c.w2
    local wB = c.mir and GV.invertWeight(wA) or wA
    local dB = c.mir and dA or GV.invertParam(dA, 0, true)
    -- Jesli aktywny jest przelacznik lub filtr faz FM0..8, a kanal jest pusty, dodaj bazowe AIL (0% Diff)
    if (c.swId ~= 0 or fmM ~= 0) then
      if MIXOP.channelCount(c.chA - 1) == 0 then
        addLn(c.chA, "AIL", wA, 0, 0, 0, 0, 0)
      end
      if c.chB ~= c.chA and MIXOP.channelCount(c.chB - 1) == 0 then
        addLn(c.chB, "AIL", wB, 0, 0, 0, 0, 0)
      end
    end
    addLn(c.chA, "AIL", wA, 2, c.swId, fmM, 0, dA)
    if c.chB ~= c.chA then
      addLn(c.chB, "AIL", wB, 2, c.swId, fmM, 0, dB)
    end
  elseif tIdx == 8 then
    -- KLON KANALU (CH CLONE): tryb SLAVE (zywe powiazanie CH_SRC->CH_DST) lub KOPIA (klon linii mikserow)
    if c.chA ~= c.chB then
      local wUse = c.mir and GV.invertWeight(c.w1) or c.w1
      local chSrcId = PRO.mxaFindSrcId("ch" .. tostring(c.chA)) or PRO.mxaFindSrcId("CH" .. tostring(c.chA))
      if (c.mode or 1) == 1 and chSrcId then
        if MIXOP.countTotal() < MIXOP.MAX_TOTAL then
          if etxInsertCustomMix(c.chB - 1, chSrcId, wUse, 2, c.swId or 0, tag, fmM, 0, 0) then
            added = added + 1
          end
        end
      else
        -- Pelna kopia wszystkich linii miksera z CH_SRC na CH_DST
        local srcCnt = MIXOP.channelCount(c.chA - 1)
        local scaleRatio = GV.resolveParam(c.w1, 100, false, 10, 125) / 100.0
        for ln = 0, srcCnt - 1 do
          local okm, mx = pcall(model.getMix, c.chA - 1, ln)
          if okm and mx and mx.name ~= "_PTX_" and MIXOP.countTotal() < MIXOP.MAX_TOTAL then
            local cl = MIXOP.clone(mx)
            cl.name = tag
            if c.swId and c.swId ~= 0 then cl.switch = c.swId end
            if fmM ~= 0 then cl.flightModes = fmM end
            local isGvW = GV.decodeParam(cl.weight, 100, false)
            if isGvW then
              if c.mir then cl.weight = GV.invertWeight(cl.weight) end
            else
              local nw = math.floor((cl.weight or 100) * scaleRatio + 0.5)
              if c.mir then nw = -nw end
              cl.weight = math.max(-125, math.min(125, nw))
            end
            local pos = MIXOP.channelCount(c.chB - 1)
            if pcall(model.insertMix, c.chB - 1, pos, cl) then
              tx.etxSyncTick = getTime()
              added = added + 1
            end
          end
        end
      end
      if c.copyOut then
        local oSrc = etxGetOutput(c.chA)
        local oDst = etxGetOutput(c.chB)
        oDst.min        = oSrc.min
        oDst.max        = oSrc.max
        oDst.offset     = oSrc.offset
        oDst.ppmCenter  = oSrc.ppmCenter
        oDst.symetrical = oSrc.symetrical
        oDst.curve      = oSrc.curve
        if (not oDst.name or #oDst.name == 0) and oSrc.name and #oSrc.name > 0 then
          oDst.name = string.sub(oSrc.name, 1, 5) .. "2"
        end
        etxSetOutput(c.chB, oDst)
      end
    end
  elseif tIdx == 9 then
    -- ZERO-TURN (2x NAPED ROZNICOWY: HOLOWNIK / OKRET / CZOLG Z OBROTEM W MIEJSCU)
    local stLbl = m.ZT_AXES[c.steerIdx or 1] or "RUD"
    local wThrA = c.w1
    local wTrnA = c.w2
    local wThrB = c.revB and -c.w1 or c.w1
    local wTrnB = c.revB and c.w2 or -c.w2
    addLn(c.chA, "THR", wThrA, 2, 0, 0)
    addLn(c.chA, stLbl, wTrnA, 0, c.swId or 0, fmM)
    if c.chB ~= c.chA then
      addLn(c.chB, "THR", wThrB, 2, 0, 0)
      addLn(c.chB, stLbl, wTrnB, 0, c.swId or 0, fmM)
    end
    SEQ.setChNameIfEmpty(c.chA, "MotL")
    SEQ.setChNameIfEmpty(c.chB, "MotR")
  elseif tIdx == 10 then
    -- #10 WINDA ZAGLOWA NSS v30.0 (DRAZEK / KURSY 4P GV7 / HYBRYDA + FOK GV6 + PLYNNY SZKWAL)
    local sLbl = m.SW_SRCS[c.srcIdx or 1] or "THR"
    local tLbl = m.SW_TRIMS[c.trimIdx or 1] or "S1"
    local sMode = c.sailMode or 1
    local maxId = SRVOPS.getMaxSourceId()
    local fm = tx.etxFmIdx or 0
    local cp = c.cPos or { -85, -25, 35, 90 }
    local curPos = cp[c.cIdx or 1] or -85
    GV.set(7, 0, curPos); if fm ~= 0 then GV.set(7, fm, curPos) end
    GV.set(6, 0, c.jibOff or 0); if fm ~= 0 then GV.set(6, fm, c.jibOff or 0) end

    local function addGustLn(chNum)
      if not ((c.gustW or 0) > 0 and (c.swId or 0) ~= 0 and maxId) then return end
      if MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return end
      local cnt = MIXOP.channelCount(chNum - 1)
      local tbl = {
        source = maxId, weight = -math.abs(c.gustW), offset = 0,
        curveType = 0, curveValue = 0, multiplex = 0,
        switch = c.swId, flightModes = fmM,
        slowUp = 0, slowDown = math.max(0, math.min(30, math.floor(c.gustRet10 or 15))),
        delayUp = 0, delayDown = 0, name = tag
      }
      if pcall(model.insertMix, chNum - 1, cnt, tbl) then
        tx.etxSyncTick = getTime(); added = added + 1
      end
    end

    local function addSailDrive(chNum)
      if sMode == 1 then
        addLn(chNum, sLbl, c.w1, 2, 0, fmM)
      elseif maxId then
        if MIXOP.countTotal() < MIXOP.MAX_TOTAL then
          if etxInsertCustomMix(chNum - 1, maxId, GV.encodeWeight(7, false), 2, 0, tag, fmM, 0, 0) then added = added + 1 end
        end
        if sMode == 3 then
          addLn(chNum, sLbl, 20, 0, 0, fmM)
        end
      end
    end

    addSailDrive(c.chA)
    addGustLn(c.chA)
    if c.chB ~= c.chA then
      addSailDrive(c.chB)
      if (c.w2 or 0) > 0 then addLn(c.chB, tLbl, c.w2, 0, 0, fmM) end
      if maxId and MIXOP.countTotal() < MIXOP.MAX_TOTAL then
        if etxInsertCustomMix(c.chB - 1, maxId, GV.encodeWeight(6, false), 0, 0, tag, fmM, 0, 0) then added = added + 1 end
      end
      addGustLn(c.chB)
    end
    SEQ.setChNameIfEmpty(c.chA, "Grot")
    SEQ.setChNameIfEmpty(c.chB, "Fok")
  elseif tIdx == 11 then
    -- #11 STER STRUMIENIOWY (BOW THRUSTER Z ODCIECIEM POWYZEJ PROGU GAZU NA L09)
    local axLbl = m.BT_AXES[c.steerIdx or 1] or "RUD"
    local gateSw = c.swId or 0
    if (c.thrCut or 0) > 0 then
      local thrId = PRO.mxaFindSrcId("THR")
      if thrId and etxSetLogicalSwitch then
        local ls9 = {
          func = LS_FUNC_ANEG or 6,
          v1 = thrId,
          v2 = math.max(5, math.min(60, math.floor(c.thrCut))),
          ["and"] = c.swId or 0,
          delay = 0,
          duration = 0
        }
        etxSetLogicalSwitch(9, ls9)
        local l9Sw = getSwitchIndex and getSwitchIndex("L09") or nil
        if not l9Sw then
          for _, sw in ipairs(E.getMixSwitches()) do
            if sw.label == "L09" then l9Sw = sw.id; break end
          end
        end
        if l9Sw and l9Sw ~= 0 then gateSw = l9Sw end
      end
    end
    -- Baza neutralna 0% (ESC dwukierunkowy w spoczynku gdy ster zablokowany)
    local maxId = SRVOPS.getMaxSourceId()
    if maxId and MIXOP.countTotal() < MIXOP.MAX_TOTAL then
      if etxInsertCustomMix(c.chA - 1, maxId, 0, 2, 0, tag, 0, 0, 0) then added = added + 1 end
    end
    addLn(c.chA, axLbl, c.w1, 2, gateSw, fmM)
    SEQ.setChNameIfEmpty(c.chA, "BowThr")
  elseif tIdx == 12 then
    -- #12 DZWIG / ARMATKA 2D (OBROT + ELEWACJA Z PLYNNYM SLOW UP/DN)
    local sA = m.TR_SRCS[c.srcA or 1] or "RUD"
    local sB = m.TR_SRCS[c.srcB or 7] or "ELE"
    local sl = math.max(0, math.min(60, math.floor(c.slow10 or 15)))
    local function addSlowLn(chNum, srcLbl, w)
      local sid = PRO.mxaFindSrcId(srcLbl)
      if not sid or MIXOP.countTotal() >= MIXOP.MAX_TOTAL then return end
      local cnt = MIXOP.channelCount(chNum - 1)
      local tbl = {
        source = sid, weight = math.max(-125, math.min(125, math.floor(w))),
        offset = 0, curveType = 0, curveValue = 0,
        multiplex = 2, switch = c.swId or 0, flightModes = fmM,
        slowUp = sl, slowDown = sl, delayUp = 0, delayDown = 0,
        name = tag
      }
      if pcall(model.insertMix, chNum - 1, cnt, tbl) then
        tx.etxSyncTick = getTime()
        added = added + 1
      end
    end
    addSlowLn(c.chA, sA, c.w1)
    if c.chB ~= c.chA then addSlowLn(c.chB, sB, c.w2) end
    SEQ.setChNameIfEmpty(c.chA, "Obrot")
    SEQ.setChNameIfEmpty(c.chB, "Elew.")
  end
  if added > 0 then PRO.mxaSaveConfig() end
  return added > 0
end

function PRO.mxaGetRowList()
  local m = PRO.MXA
  local tIdx = m.typeIdx
  local c = PRO.mxaCur()
  local swId = c.swId or 0
  local swDisp = (swId ~= 0) and (etxGetSwitchLabel(swId) .. (etxIsSwitchActive(swId) and (" [" .. tr("on") .. "]") or "")) or "---"
  local fmDisp = etxFormatFmMask(c.fmMask or 0, true)
  local rows = {
    { key = "exit", lbl = tr("exit"),   val = "" },
    { key = "type", lbl = tr("maType"), val = L10N.get(L10N.mxaTypes, tIdx) or m.TYPES[tIdx] }
  }
  if tIdx == 1 then
    rows[#rows + 1] = { key = "src",    lbl = tr("maSrc"),    val = m.BF_SRCS[c.srcIdx] or "LS" }
    rows[#rows + 1] = { key = "chA",    lbl = tr("maChA"),    val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "chB",    lbl = tr("maChB"),    val = "CH" .. c.chB }
    rows[#rows + 1] = { key = "chC",    lbl = tr("maChC"),    val = "CH" .. c.chC }
    rows[#rows + 1] = { key = "chD",    lbl = tr("maChD"),    val = "CH" .. c.chD }
    rows[#rows + 1] = { key = "chComp", lbl = tr("maChComp"), val = (c.chComp == 0) and tr("off") or ("CH" .. c.chComp) }
    rows[#rows + 1] = { key = "w1",     lbl = tr("maW1"),     val = string.format("%+d%%", c.w1) }
    rows[#rows + 1] = { key = "w2",     lbl = tr("maW2"),     val = string.format("%+d%%", c.w2) }
    rows[#rows + 1] = { key = "compW",  lbl = tr("maCompW"),  val = string.format("%+d%%", c.compW) }
    rows[#rows + 1] = { key = "sw",     lbl = tr("maSw"),     val = swDisp }
    rows[#rows + 1] = { key = "fm",     lbl = tr("mxFModes"), val = fmDisp }
  elseif tIdx == 2 then
    rows[#rows + 1] = { key = "chA", lbl = tr("maChA"),    val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "w1",  lbl = tr("maW1"),     val = string.format("%+d%%", c.w1) }
    rows[#rows + 1] = { key = "sw",  lbl = tr("maSw"),     val = swDisp }
    rows[#rows + 1] = { key = "fm",  lbl = tr("mxFModes"), val = fmDisp }
  elseif tIdx == 3 or tIdx == 4 then
    rows[#rows + 1] = { key = "chA", lbl = tr("maChA"),    val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "chB", lbl = tr("maChB"),    val = "CH" .. c.chB }
    rows[#rows + 1] = { key = "w1",  lbl = tr("maW1"),     val = string.format("%+d%%", c.w1) }
    rows[#rows + 1] = { key = "w2",  lbl = tr("maW2"),     val = string.format("%+d%%", c.w2) }
    rows[#rows + 1] = { key = "fm",  lbl = tr("mxFModes"), val = fmDisp }
  elseif tIdx == 5 then
    rows[#rows + 1] = { key = "chA", lbl = tr("maChA"),    val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "chB", lbl = tr("maChB"),    val = "CH" .. c.chB }
    rows[#rows + 1] = { key = "w1",  lbl = tr("maW1"),     val = string.format("%+d%%", c.w1) }
    rows[#rows + 1] = { key = "sw",  lbl = tr("maSw"),     val = swDisp }
    rows[#rows + 1] = { key = "fm",  lbl = tr("mxFModes"), val = fmDisp }
  elseif tIdx == 6 then
    rows[#rows + 1] = { key = "chA", lbl = tr("maChA"),    val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "chB", lbl = tr("maChB"),    val = "CH" .. c.chB }
    rows[#rows + 1] = { key = "w1",  lbl = tr("maW1"),     val = string.format("%+d%%", c.w1) }
    rows[#rows + 1] = { key = "w2",  lbl = tr("maW2"),     val = string.format("%+d%%", c.w2) }
    rows[#rows + 1] = { key = "sw",  lbl = tr("maSw"),     val = swDisp }
    rows[#rows + 1] = { key = "fm",  lbl = tr("mxFModes"), val = fmDisp }
  elseif tIdx == 7 then
    local oA = etxGetOutput(c.chA)
    local oB = etxGetOutput(c.chB)
    local nA = (oA.name and #oA.name > 0) and (" " .. string.sub(oA.name, 1, 5)) or ""
    local nB = (oB.name and #oB.name > 0) and (" " .. string.sub(oB.name, 1, 5)) or ""
    local dfSwDisp = (swId ~= 0) and (etxGetSwitchLabel(swId) .. (etxIsSwitchActive(swId) and (" [" .. tr("on") .. "]") or "")) or tr("maDfAlways")
    local isGvD, gvD = GV.decodeParam(c.w2, 0, true)
    local isGvW, gvW = GV.decodeParam(c.w1, 100, false)
    local gvTag = isGvD and ("GV" .. gvD) or (isGvW and ("GV" .. gvW) or (GV.countNonZero(tx.etxFmIdx) .. "/9"))
    rows[#rows + 1] = { key = "dfChA",  lbl = tr("maDfChA"),  val = "CH" .. c.chA .. nA }
    rows[#rows + 1] = { key = "dfChB",  lbl = tr("maDfChB"),  val = "CH" .. c.chB .. nB }
    rows[#rows + 1] = { key = "dfW",    lbl = tr("maDfW"),    val = GV.formatWeight(c.w1, true) }
    rows[#rows + 1] = { key = "dfDiff", lbl = tr("maDfDiff"), val = GV.formatParam(c.w2, 0, true, true) }
    rows[#rows + 1] = { key = "dfPol",  lbl = tr("maDfPol"),  val = c.mir and tr("maDfPolMir") or tr("maDfPolRev") }
    rows[#rows + 1] = { key = "dfSw",   lbl = tr("maSw"),     val = dfSwDisp }
    rows[#rows + 1] = { key = "fm",     lbl = tr("mxFModes"), val = fmDisp }
    rows[#rows + 1] = { key = "dfGvEd", lbl = tr("maDfGvEd"), val = gvTag }
  elseif tIdx == 8 then
    local oA = etxGetOutput(c.chA)
    local oB = etxGetOutput(c.chB)
    local nA = (oA.name and #oA.name > 0) and (" " .. string.sub(oA.name, 1, 5)) or ""
    local nB = (oB.name and #oB.name > 0) and (" " .. string.sub(oB.name, 1, 5)) or ""
    rows[#rows + 1] = { key = "chA",       lbl = tr("maClSrc"),     val = "CH" .. c.chA .. nA }
    rows[#rows + 1] = { key = "chB",       lbl = tr("maClDst"),     val = "CH" .. c.chB .. nB }
    rows[#rows + 1] = { key = "clMode",    lbl = tr("maClMode"),    val = L10N.get(L10N.clModes, c.mode or 1) or "SLAVE" }
    rows[#rows + 1] = { key = "dfW",       lbl = tr("maClScale"),   val = GV.formatWeight(c.w1, true) }
    rows[#rows + 1] = { key = "dfPol",     lbl = tr("maClPol"),     val = c.mir and "REV (-)" or "NOR (+)" }
    rows[#rows + 1] = { key = "clCopyOut", lbl = tr("maClCopyOut"), val = onOff(c.copyOut) }
    rows[#rows + 1] = { key = "sw",        lbl = tr("maSw"),        val = swDisp }
    rows[#rows + 1] = { key = "fm",        lbl = tr("mxFModes"),    val = fmDisp }
  elseif tIdx == 9 then
    local oA = etxGetOutput(c.chA)
    local oB = etxGetOutput(c.chB)
    local nA = (oA.name and #oA.name > 0) and (" " .. string.sub(oA.name, 1, 5)) or ""
    local nB = (oB.name and #oB.name > 0) and (" " .. string.sub(oB.name, 1, 5)) or ""
    rows[#rows + 1] = { key = "chA",     lbl = tr("maZtChL"),   val = "CH" .. c.chA .. nA }
    rows[#rows + 1] = { key = "chB",     lbl = tr("maZtChR"),   val = "CH" .. c.chB .. nB }
    rows[#rows + 1] = { key = "ztAxis",  lbl = tr("maZtAxis"),  val = m.ZT_AXES[c.steerIdx or 1] or "RUD" }
    rows[#rows + 1] = { key = "ztW1",    lbl = tr("maZtThrW"),  val = tostring(c.w1) .. "%" }
    rows[#rows + 1] = { key = "ztW2",    lbl = tr("maZtTurnW"), val = tostring(c.w2) .. "%" }
    rows[#rows + 1] = { key = "ztRevB",  lbl = tr("maZtRevR"),  val = onOff(c.revB) }
    rows[#rows + 1] = { key = "sw",      lbl = tr("maSw"),      val = swDisp }
    rows[#rows + 1] = { key = "fm",      lbl = tr("mxFModes"),  val = fmDisp }
  elseif tIdx == 10 then
    local cp = c.cPos or { -85, -25, 35, 90 }
    rows[#rows + 1] = { key = "swOpen",  lbl = tr("maSwOpen"),    val = "INFO 14" }
    rows[#rows + 1] = { key = "swMode",  lbl = tr("maSwMode"),    val = L10N.get(L10N.sailModes, c.sailMode or 1) or "4P" }
    rows[#rows + 1] = { key = "swSrc",   lbl = tr("maSwSrc"),     val = m.SW_SRCS[c.srcIdx or 1] or "THR" }
    rows[#rows + 1] = { key = "swTrim",  lbl = tr("maSwTrim"),    val = m.SW_TRIMS[c.trimIdx or 1] or "S1" }
    rows[#rows + 1] = { key = "chA",     lbl = tr("maSwChMain"),  val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "chB",     lbl = tr("maSwChJib"),   val = "CH" .. c.chB }
    rows[#rows + 1] = { key = "swW1",    lbl = tr("maSwRange"),   val = tostring(c.w1) .. "%" }
    rows[#rows + 1] = { key = "swW2",    lbl = tr("maSwTrimW"),   val = tostring(c.w2) .. "%" }
    rows[#rows + 1] = { key = "swP1",    lbl = tr("maSwP1"),      val = string.format("%+d%%", cp[1] or -85) }
    rows[#rows + 1] = { key = "swP2",    lbl = tr("maSwP2"),      val = string.format("%+d%%", cp[2] or -25) }
    rows[#rows + 1] = { key = "swP3",    lbl = tr("maSwP3"),      val = string.format("%+d%%", cp[3] or 35) }
    rows[#rows + 1] = { key = "swP4",    lbl = tr("maSwP4"),      val = string.format("%+d%%", cp[4] or 90) }
    rows[#rows + 1] = { key = "swJib",   lbl = tr("maSwJibOff"),  val = string.format("%+d%%", c.jibOff or 0) }
    rows[#rows + 1] = { key = "swGust",  lbl = tr("maSwGustW"),   val = tostring(c.gustW or 0) .. "%" }
    rows[#rows + 1] = { key = "swGRet",  lbl = tr("maSwGustRet"), val = string.format("%.1fs", (c.gustRet10 or 15) / 10.0) }
    rows[#rows + 1] = { key = "sw",      lbl = tr("maSw"),        val = swDisp }
    rows[#rows + 1] = { key = "fm",      lbl = tr("mxFModes"),    val = fmDisp }
  elseif tIdx == 11 then
    rows[#rows + 1] = { key = "chA",     lbl = tr("maBtCh"),    val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "btAxis",  lbl = tr("maBtAxis"),  val = m.BT_AXES[c.steerIdx or 1] or "RUD" }
    rows[#rows + 1] = { key = "ztW1",    lbl = tr("maBtPower"), val = tostring(c.w1) .. "%" }
    rows[#rows + 1] = { key = "btCut",   lbl = tr("maBtCut"),   val = ((c.thrCut or 0) > 0) and (tostring(c.thrCut) .. "% (L09)") or tr("off") }
    rows[#rows + 1] = { key = "sw",      lbl = tr("maSw"),      val = swDisp }
    rows[#rows + 1] = { key = "fm",      lbl = tr("mxFModes"),  val = fmDisp }
  elseif tIdx == 12 then
    rows[#rows + 1] = { key = "trSrcA",  lbl = tr("maTrSrcA"),  val = m.TR_SRCS[c.srcA or 1] or "RUD" }
    rows[#rows + 1] = { key = "trSrcB",  lbl = tr("maTrSrcB"),  val = m.TR_SRCS[c.srcB or 7] or "ELE" }
    rows[#rows + 1] = { key = "chA",     lbl = tr("maTrChA"),   val = "CH" .. c.chA }
    rows[#rows + 1] = { key = "chB",     lbl = tr("maTrChB"),   val = "CH" .. c.chB }
    rows[#rows + 1] = { key = "ztW1",    lbl = tr("maTrW1"),    val = tostring(c.w1) .. "%" }
    rows[#rows + 1] = { key = "trW2",    lbl = tr("maTrW2"),    val = tostring(c.w2) .. "%" }
    rows[#rows + 1] = { key = "trSlow",  lbl = tr("maTrSlow"),  val = string.format("%.1fs", (c.slow10 or 15) / 10.0) }
    rows[#rows + 1] = { key = "sw",      lbl = tr("maSw"),      val = swDisp }
    rows[#rows + 1] = { key = "fm",      lbl = tr("mxFModes"),  val = fmDisp }
  end
  rows[#rows + 1] = { key = "apply", lbl = tr("maApply"), val = "ETX" }
  rows[#rows + 1] = { key = "clear", lbl = tr("maClear"), val = tr("btnDel") }
  return rows
end

function PRO.drawMxaPanel(cBg, cPx, out)
  local m = PRO.MXA
  local tIdx = m.typeIdx
  local c = PRO.mxaCur()
  local gx, gy, gw, gh = LCD_X + 278, LCD_Y + 25, 168, 134
  lcd.drawRectangle(gx, gy, gw, gh, cPx)
  local tLbl = L10N.get(L10N.mxaTypes, tIdx) or m.TYPES[tIdx]
  lcd.drawFilledRectangle(gx + 2, gy + 2, gw - 4, 16, cPx)
  lcd.drawText(gx + math.floor(gw / 2), gy + 3, tLbl, cBg + GFX.fTinyB + A_CENTER)

  local function drawOutBar(y, chNum)
    local v = out[chNum] or 0
    lcd.drawText(gx + 6, y, string.format("C%02d", chNum), cPx + GFX.fTinyB)
    local bx, bw, bh = gx + 36, 86, 10
    local mid = bx + math.floor(bw / 2)
    lcd.drawRectangle(bx, y + 2, bw, bh, cPx)
    lcd.drawLine(mid, y + 1, mid, y + 12, SOLID, cPx)
    local cl = math.max(-100, math.min(100, v))
    local fw = math.floor((math.abs(cl) / 100.0) * (bw / 2 - 2))
    if cl >= 0 then
      if fw > 0 then lcd.drawFilledRectangle(mid, y + 4, fw, bh - 4, cPx) end
    else
      if fw > 0 then lcd.drawFilledRectangle(mid - fw, y + 4, fw, bh - 4, cPx) end
    end
    lcd.drawText(gx + gw - 4, y, string.format("%+d%%", v), cPx + GFX.fTiny + A_RIGHT)
  end

  if tIdx == 1 then
    lcd.drawText(gx + 6, gy + 22, string.format("%s -> A:%+d F:%+d", m.BF_SRCS[c.srcIdx] or "LS", c.w1, c.w2), cPx + GFX.fTiny)
    drawOutBar(gy + 40, c.chA)
    drawOutBar(gy + 58, c.chB)
    drawOutBar(gy + 76, c.chC)
    drawOutBar(gy + 94, c.chD)
  elseif tIdx == 2 then
    lcd.drawText(gx + 6, gy + 26, string.format("AIL -> CH%d (%+d%%)", c.chA, c.w1), cPx + GFX.fTinyB)
    drawOutBar(gy + 54, c.chA)
  elseif tIdx == 3 then
    lcd.drawText(gx + 6, gy + 24, string.format("ELE%+d +/- RUD%+d", c.w1, c.w2), cPx + GFX.fTiny)
    drawOutBar(gy + 48, c.chA)
    drawOutBar(gy + 72, c.chB)
  elseif tIdx == 4 then
    lcd.drawText(gx + 6, gy + 24, string.format("ELE%+d +/- AIL%+d", c.w1, c.w2), cPx + GFX.fTiny)
    drawOutBar(gy + 48, c.chA)
    drawOutBar(gy + 72, c.chB)
  elseif tIdx == 5 then
    lcd.drawText(gx + 6, gy + 24, string.format("ELE -> C%d/C%d (%+d%%)", c.chA, c.chB, c.w1), cPx + GFX.fTiny)
    drawOutBar(gy + 48, c.chA)
    drawOutBar(gy + 72, c.chB)
  elseif tIdx == 6 then
    lcd.drawText(gx + 6, gy + 24, string.format("THR%+d +/- RUD%+d", c.w1, c.w2), cPx + GFX.fTiny)
    drawOutBar(gy + 48, c.chA)
    drawOutBar(gy + 72, c.chB)
  elseif tIdx == 7 then
    local effD = GV.resolveParam(c.w2, 0, true, -100, 100)
    local upP  = (effD >= 0) and 100 or (100 + effD)
    local dnP  = (effD >= 0) and (100 - effD) or 100
    local swTag = (c.swId == 0) and tr("maDfAlways") or (etxGetSwitchLabel(c.swId) .. (etxIsSwitchActive(c.swId) and "*" or ""))
    lcd.drawText(gx + 6, gy + 21, "D:" .. GV.formatParam(c.w2, 0, false, true) .. " [" .. swTag .. "]", cPx + GFX.fTinyB)
    lcd.drawText(gx + 6, gy + 36, string.format(tr("maDfUpDn"), upP, dnP), cPx + GFX.fTiny)
    drawOutBar(gy + 54, c.chA)
    drawOutBar(gy + 74, c.chB)
    local pTxt = c.mir and tr("maDfPolMir") or tr("maDfPolRev")
    lcd.drawText(gx + 6, gy + 94, "W:" .. GV.formatWeight(c.w1, false) .. " " .. pTxt, cPx + GFX.fTiny)
  elseif tIdx == 8 then
    local mdTag = ((c.mode or 1) == 1) and "SLAVE" or "COPY"
    local polTag = c.mir and "REV" or "NOR"
    lcd.drawText(gx + 6, gy + 22, string.format("CH%d -> CH%d [%s %s]", c.chA, c.chB, mdTag, polTag), cPx + GFX.fTinyB)
    drawOutBar(gy + 46, c.chA)
    drawOutBar(gy + 68, c.chB)
    lcd.drawText(gx + 6, gy + 92, "W:" .. GV.formatWeight(c.w1, false) .. (c.copyOut and " +OUT" or ""), cPx + GFX.fTiny)
  elseif tIdx == 9 then
    local stLbl = m.ZT_AXES[c.steerIdx or 1] or "RUD"
    local thrPct = math.floor(((getValue("thr") or 0) / 1024.0) * 100 + 0.5)
    local stPct  = math.floor(((getValue(string.lower(stLbl)) or 0) / 1024.0) * 100 + 0.5)
    local isPivot = (math.abs(thrPct) <= 12 and math.abs(stPct) >= 15)
    if isPivot then
      lcd.drawFilledRectangle(gx + 6, gy + 21, gw - 12, 15, cPx)
      lcd.drawText(gx + math.floor(gw / 2), gy + 22, tr("maZtPivot"), cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawText(gx + 6, gy + 22, string.format("THR:%d%%  %s:%d%%", c.w1, stLbl, c.w2), cPx + GFX.fTinyB)
    end
    drawOutBar(gy + 46, c.chA)
    drawOutBar(gy + 68, c.chB)
    lcd.drawText(gx + 6, gy + 92, string.format("L:%+d%%  R:%+d%%", out[c.chA] or 0, out[c.chB] or 0), cPx + GFX.fTiny)
  elseif tIdx == 10 then
    local sLbl = m.SW_SRCS[c.srcIdx or 1] or "THR"
    local tLbl = m.SW_TRIMS[c.trimIdx or 1] or "S1"
    lcd.drawText(gx + 6, gy + 22, string.format("%s:%d%% %s:+%d%%", sLbl, c.w1, tLbl, c.w2), cPx + GFX.fTinyB)
    drawOutBar(gy + 46, c.chA)
    drawOutBar(gy + 68, c.chB)
    local gustOn = ((c.swId or 0) ~= 0 and etxIsSwitchActive(c.swId))
    lcd.drawText(gx + 6, gy + 92, string.format("Gust:-%d%% %s", c.gustW or 0, gustOn and "[ACT!]" or ""), cPx + GFX.fTiny)
  elseif tIdx == 11 then
    local thrPct = math.floor(((getValue("thr") or 0) / 1024.0) * 100 + 0.5)
    local blocked = ((c.thrCut or 0) > 0 and math.abs(thrPct) >= (c.thrCut or 20))
    if not blocked then
      lcd.drawFilledRectangle(gx + 6, gy + 21, gw - 12, 15, cPx)
      lcd.drawText(gx + math.floor(gw / 2), gy + 22, tr("maBtOk"), cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawRectangle(gx + 6, gy + 21, gw - 12, 15, cPx)
      lcd.drawText(gx + math.floor(gw / 2), gy + 22, tr("maBtBlocked"), cPx + GFX.fTinyB + A_CENTER)
    end
    drawOutBar(gy + 52, c.chA)
    lcd.drawText(gx + 6, gy + 78, string.format("THR: %+d%% / Cut: %d%%", thrPct, c.thrCut or 0), cPx + GFX.fTiny)
    lcd.drawText(gx + 6, gy + 94, string.format("Axis:%s  Pwr:%d%%", m.BT_AXES[c.steerIdx or 1] or "RUD", c.w1), cPx + GFX.fTiny)
  elseif tIdx == 12 then
    local sA = m.TR_SRCS[c.srcA or 1] or "RUD"
    local sB = m.TR_SRCS[c.srcB or 7] or "ELE"
    lcd.drawText(gx + 6, gy + 22, string.format("%s:%d%%  %s:%d%%", sA, c.w1, sB, c.w2), cPx + GFX.fTinyB)
    drawOutBar(gy + 46, c.chA)
    drawOutBar(gy + 68, c.chB)
    lcd.drawText(gx + 6, gy + 92, string.format("Slow: %.1fs", (c.slow10 or 15) / 10.0), cPx + GFX.fTiny)
  end

  lcd.drawLine(gx + 6, gy + 112, gx + gw - 6, gy + 112, DOTTED, cPx)
  local tag = m.TAG_BY[tIdx] or "MA_BF"
  local fmTag = etxFormatFmRootTag(c.fmMask or 0)
  lcd.drawText(gx + math.floor(gw / 2), gy + 117, tr("maLinesLbl") .. tostring(PRO.mxaCountLines(tag)) .. " (" .. tag .. ")" .. fmTag, cPx + GFX.fTiny + A_CENTER)
end
  -- ==========================================================================
  -- PAMIEC KURSOW ZAGLA 4P + EKRAN INFO 14 (PRO.sail*)
  -- ==========================================================================
  function PRO.sailHasActive()
    local c = PRO.MXA.cfg[10]
    return (PRO.mxaCountLines("MA_SW") > 0) or (c and (c.sailMode or 1) >= 2)
  end

  function PRO.sailSelectCourse(idx)
    local c = PRO.MXA.cfg[10]
    if not c then return end
    local i = math.max(1, math.min(4, math.floor(idx or 1)))
    c.cIdx = i
    local cp = c.cPos or { -85, -25, 35, 90 }
    local val = cp[i] or 0
    local fm = tx.etxFmIdx or 0
    GV.set(7, 0, val); if fm ~= 0 then GV.set(7, fm, val) end
    if tx.sounds and tx.sounds.tastatur then playTone(1200 + i * 160, 35, 0) end
  end

  function PRO.sailStepJib(delta)
    local c = PRO.MXA.cfg[10]
    if not c then return end
    c.jibOff = math.max(-30, math.min(30, math.floor((c.jibOff or 0) + delta)))
    local fm = tx.etxFmIdx or 0
    GV.set(6, 0, c.jibOff); if fm ~= 0 then GV.set(6, fm, c.jibOff) end
    PRO.mxaMarkDirty()
    if tx.sounds and tx.sounds.tastatur then playTone(1450, 22, 0) end
  end

  function PRO.sailToggleGust()
    local c = PRO.MXA.cfg[10]
    if not c then return end
    c.gustPulse = not c.gustPulse
    local cp = c.cPos or { -85, -25, 35, 90 }
    local base = cp[c.cIdx or 1] or 0
    local tgt = c.gustPulse and math.max(-100, math.min(100, base - math.abs(c.gustW or 20))) or base
    local fm = tx.etxFmIdx or 0
    GV.set(7, 0, tgt); if fm ~= 0 then GV.set(7, fm, tgt) end
    if tx.sounds and tx.sounds.tastatur then playTone(c.gustPulse and 950 or 1650, 40, 0) end
  end

  function PRO.drawInfoSail(cBg, cPx, out)
    local c = PRO.MXA.cfg[10]
    local cp = (c and c.cPos) or { -85, -25, 35, 90 }
    local cIdx = (c and c.cIdx) or 1
    local names = { "BEJD", "POLW", "BAKS", "FORD" }
    local boomDx = { 6, 15, 22, 26 }
    local boomDy = { 16, 12, 5, -2 }

    lcd.drawText(LCD_X + 7, LCD_Y + 4, "<", cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + 20, LCD_Y + 4, "ZAGLE [KURSY 4P]", cPx + GFX.fTinyB)
    lcd.drawText(LCD_X + LCD_W - 20, LCD_Y + 4, string.format("FOK:%+d%%", (c and c.jibOff) or 0), cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawText(LCD_X + LCD_W - 7, LCD_Y + 4, ">", cPx + GFX.fTinyB + A_RIGHT)
    lcd.drawLine(LCD_X + 10, LCD_Y + 20, LCD_X + LCD_W - 10, LCD_Y + 20, SOLID, cPx)

    -- 4 kafelki kursow z piktogramem kadluba i kata bomu
    local gx0, gy0, tw, th, gapX = LCD_X + 12, LCD_Y + 25, 104, 52, 5
    for i = 1, 4 do
      local x = gx0 + (i - 1) * (tw + gapX)
      local sel = (i == cIdx)
      if sel then lcd.drawFilledRectangle(x, gy0, tw, th, cPx)
      else lcd.drawRectangle(x, gy0, tw, th, cPx) end
      local fg = sel and cBg or cPx
      lcd.drawText(x + 6, gy0 + 3, names[i], fg + GFX.fTinyB)
      lcd.drawText(x + 6, gy0 + 34, string.format("%+d%%", cp[i] or 0), fg + GFX.fTiny)
      -- Kadlub + bom
      local hx, hy = x + tw - 30, gy0 + 20
      lcd.drawLine(hx, hy - 12, hx - 7, hy + 12, SOLID, fg)
      lcd.drawLine(hx, hy - 12, hx + 7, hy + 12, SOLID, fg)
      lcd.drawLine(hx - 7, hy + 12, hx + 7, hy + 12, SOLID, fg)
      lcd.drawLine(hx, hy - 3, hx + boomDx[i], hy - 3 + boomDy[i], SOLID, fg)
    end

    -- Paski wyjsc Grot / Fok
    local vG = out[c.chA] or 0
    local vF = out[c.chB] or 0
    local function bar(y, lbl, val)
      lcd.drawText(LCD_X + 14, y, lbl, cPx + GFX.fTinyB)
      local bx, bw, bh = LCD_X + 68, 224, 11
      local mid = bx + math.floor(bw / 2)
      lcd.drawRectangle(bx, y + 1, bw, bh, cPx)
      lcd.drawLine(mid, y, mid, y + bh + 1, SOLID, cPx)
      local cl = math.max(-100, math.min(100, val))
      local fw = math.floor((math.abs(cl) / 100.0) * (bw / 2 - 2))
      if cl >= 0 then if fw > 0 then lcd.drawFilledRectangle(mid, y + 3, fw, bh - 4, cPx) end
      else if fw > 0 then lcd.drawFilledRectangle(mid - fw, y + 3, fw, bh - 4, cPx) end end
      lcd.drawText(LCD_X + 300, y, string.format("%+d%%", val), cPx + GFX.fTiny)
    end
    bar(LCD_Y + 84,  "GROT", vG)
    bar(LCD_Y + 101, "FOK",  vF)

    -- Przyciski dotykowe na dole: [- FOK] [+ FOK] [SZKWAL]
    local by, bh = LCD_Y + 118, 24
    lcd.drawRectangle(LCD_X + 12,  by, 96, bh, cPx)
    lcd.drawText(LCD_X + 60,       by + 5, "- FOK", cPx + GFX.fTinyB + A_CENTER)
    lcd.drawRectangle(LCD_X + 114, by, 96, bh, cPx)
    lcd.drawText(LCD_X + 162,      by + 5, "+ FOK", cPx + GFX.fTinyB + A_CENTER)
    if c.gustPulse then
      lcd.drawFilledRectangle(LCD_X + 218, by, 226, bh, cPx)
      lcd.drawText(LCD_X + 331, by + 5, string.format("SZKWAL AKTYWNY (-%d%%)", c.gustW or 20), cBg + GFX.fTinyB + A_CENTER)
    else
      lcd.drawRectangle(LCD_X + 218, by, 226, bh, cPx)
      lcd.drawText(LCD_X + 331, by + 5, string.format("SZKWAL -%d%% (%.1fs)", c.gustW or 20, (c.gustRet10 or 15) / 10.0), cPx + GFX.fTinyB + A_CENTER)
    end

    lcd.drawLine(LCD_X + 10, LCD_Y + 146, LCD_X + LCD_W - 10, LCD_Y + 146, DOTTED, cPx)
    lcd.drawText(LCD_CX, LCD_Y + 150, "Dotyk:Kurs/Fok/Szkwal  ENT:Nast.  REV:Fok 0", cPx + GFX.fTiny + A_CENTER)
  end

end
