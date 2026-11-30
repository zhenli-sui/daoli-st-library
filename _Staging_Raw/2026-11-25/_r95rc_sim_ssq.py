# -*- coding: utf-8 -*-
"""FB_DL_SevenSegMultiplexSeq 逐拍时序仿真（复裁取证，非交付物）。
忠实翻译 ST 的段 0~9 执行顺序与 IEC TON 语义（IN=FALSE 时 ET 复位），
用于验证 S6 的帧窗锁存修复：① 正常组态连续 >=10 帧不得出现 uErrId=3；
② 帧首置位/回卷清位是否真有单拍清位；③ 位序是否漏扫；
④ 看门狗是否被修「废」（构造物理不可能完成的组态，必须仍能报码 3）。
"""
IDLE, BLANK, SELECT, FAULT = 0, 10, 20, 90
C_NONE, C_DIGIT, C_CFG, C_TMO, C_GLYPH, C_ILL = 0, 1, 2, 3, 4, 5
MAXDIG, ONE = 8, 1

GLYPH = {0: 0x3F, 1: 0x06, 2: 0x5B, 3: 0x4F, 4: 0x66, 5: 0x6D, 6: 0x7D, 7: 0x07,
         8: 0x7F, 9: 0x6F, 10: 0x77, 11: 0x7C, 12: 0x39, 13: 0x5E, 14: 0x79, 15: 0x71}


class TON:
    def __init__(self):
        self.et = 0.0
        self.q = False
        self.pt = 0.0

    def call(self, IN, PT, dt):
        self.pt = PT
        if IN:
            if self.et < self.pt:
                self.et = min(self.et + dt, self.pt)
            self.q = self.et >= self.pt
        else:
            self.et = 0.0
            self.q = False


class FB:
    def __init__(self, tScan=10, uDigitCnt=4, bFastMode=True):
        self.bEnable = False
        self.uDigitCnt = uDigitCnt
        self.tScan = tScan          # ms
        self.uGlyphVal = 8
        self.bFastMode = bFastMode
        self.tonBlank, self.tonSlot, self.tonFrame = TON(), TON(), TON()
        self.eState = IDLE
        self.bInit = False
        self.bFault = False
        self.uFault = 0
        self.nIdx = 0
        self.nCnt = 0
        self.nScanMs = 0
        self.nSlotMs = 0
        self.nBlankMs = 0
        self.tSlotPT = 0.0
        self.tBlankPT = 0.0
        self.tFramePT = 0.0
        self.uRaw = 0
        self.bFrameWin = False
        # outputs
        self.uSegCode = 0
        self.uDigitIdx = 0
        self.bScanOk = False
        self.uErrId = 0
        self.trace_err3 = 0

    def scan(self, dt):
        # 段 0：定时器无条件刷新（用上一拍算出的 PT）
        self.tonBlank.call((self.eState == BLANK) and not self.bFault, self.tBlankPT, dt)
        self.tonSlot.call((self.eState == SELECT) and not self.bFault, self.tSlotPT, dt)
        self.tonFrame.call(self.bFrameWin and (not self.bFault), self.tFramePT, dt)

        # 段 1：单拍量
        bCfgBad = bDigitMiss = bGlyphBad = False
        uErrSnap = C_NONE

        # 段 2：首扫
        if not self.bInit:
            self.bInit = True
            self.bFault = False
            self.uFault = C_NONE
            self.nIdx = 0
            self.bFrameWin = False
            self.eState = IDLE

        # 段 3：撤使能
        if not self.bEnable:
            self.bFault = False
            self.uFault = C_NONE
            self.nIdx = 0
            self.bFrameWin = False
            self.eState = IDLE

        # 段 4：组态闸
        if self.uDigitCnt == 0:
            bDigitMiss = True
            bCfgBad = True
        elif self.uDigitCnt > MAXDIG:
            bCfgBad = True
        if self.tScan <= 0:
            bCfgBad = True
        if self.uGlyphVal > 15:
            bGlyphBad = True

        # 段 5：时序钳定
        self.nScanMs = int(self.tScan)
        self.nCnt = max(ONE, min(int(self.uDigitCnt), MAXDIG))
        self.nSlotMs = self.nScanMs // self.nCnt
        if self.nSlotMs < ONE:
            self.nSlotMs = ONE
        self.nBlankMs = 1 if self.bFastMode else 2
        if self.nBlankMs >= self.nSlotMs:
            self.nBlankMs = self.nSlotMs // 2
        if self.nBlankMs < 0:
            self.nBlankMs = 0
        self.tBlankPT = float(self.nBlankMs)
        self.tSlotPT = float(self.nSlotMs - self.nBlankMs)
        self.tFramePT = float(self.nScanMs * 2)

        # 段 6：字形
        self.uRaw = GLYPH.get(int(self.uGlyphVal), 0x00)

        # 段 7：状态机
        if self.eState == IDLE:
            if self.bEnable:
                if bDigitMiss:
                    self.bFault, self.uFault, self.eState = True, C_DIGIT, FAULT
                elif bCfgBad:
                    self.bFault, self.uFault, self.eState = True, C_CFG, FAULT
                else:
                    self.nIdx = 0
                    self.eState = BLANK
        elif self.eState == BLANK:
            if bGlyphBad:
                uErrSnap = C_GLYPH
            if self.nIdx == 0:
                self.bFrameWin = True
            if self.tonBlank.q:
                self.eState = SELECT
        elif self.eState == SELECT:
            if bGlyphBad:
                uErrSnap = C_GLYPH
            if self.tonSlot.q:
                if self.nIdx >= (self.nCnt - ONE):
                    self.nIdx = 0
                    self.bFrameWin = False
                else:
                    self.nIdx += 1
                self.eState = BLANK
            elif self.tonFrame.q:
                self.bFault, self.uFault = True, C_TMO
                self.bFrameWin = False
                self.eState = FAULT
        elif self.eState == FAULT:
            self.bFault = True
            self.nIdx = 0
            self.bFrameWin = False
        else:
            self.bFault, self.uFault, self.eState = True, C_ILL, FAULT

        # 段 8
        if self.bFault and self.eState != FAULT:
            self.eState = FAULT

        # 段 9：出口
        self.uDigitIdx = self.nIdx
        if (self.eState == SELECT) and (not self.bFault) and (not bGlyphBad):
            self.uSegCode = self.uRaw
        else:
            self.uSegCode = 0x00
        self.bScanOk = (not self.bFault) and (not bCfgBad)
        self.uErrId = uErrSnap if uErrSnap != C_NONE else self.uFault
        if self.uErrId == C_TMO:
            self.trace_err3 += 1


def run(tScan, cnt, scans, dt=1.0, label=""):
    fb = FB(tScan=tScan, uDigitCnt=cnt)
    fb.bEnable = True
    digits, arms, tmo_scans = [], 0, 0
    prev_win = False
    for _ in range(scans):
        fb.scan(dt)
        if fb.bFrameWin and not prev_win:
            arms += 1
        prev_win = fb.bFrameWin
        if fb.eState == SELECT and fb.uSegCode != 0:
            if not digits or digits[-1] != fb.uDigitIdx:
                digits.append(fb.uDigitIdx)
        if fb.uErrId == C_TMO:
            tmo_scans += 1
    print("[%s] tScan=%dms cnt=%d scans=%d dt=%.1fms" % (label, tScan, cnt, scans, dt))
    print("   帧窗置位次数=%d ｜ 选位序(前16)=%s ｜ uErrId==3 扫描数=%d ｜ 终态=%s ｜ bScanOk=%s"
          % (arms, digits[:16], tmo_scans, fb.eState, fb.bScanOk))
    return fb, arms, digits, tmo_scans


print("== A1 正常组态：tScan=10ms、4 位、1ms/拍，跑 40 帧 ==")
run(10, 4, 400, 1.0, "A1")
print("== A1' 更慢时钟 5ms/拍：单拍清位是否仍成立 ==")
run(10, 4, 120, 5.0, "A1-slow")
print("== A2 单帧极长组合：tScan=200ms、8 位（每槽 25ms） ==")
run(200, 8, 600, 1.0, "A2")
print("== A3 位数为 1：末位即首位，回卷不误判 ==")
run(10, 1, 200, 1.0, "A3")
print("== A4 物理不可能组态：tScan=1ms、8 位（帧 8ms > 看门狗 2ms）必须仍能报码 3 ==")
run(1, 8, 60, 1.0, "A4")
print("== A5 撤使能复位：帧窗应清位、码应归 0 ==")
fb = FB(tScan=10, uDigitCnt=4)
fb.bEnable = True
for _ in range(50):
    fb.scan(1.0)
fb.bEnable = False
for _ in range(5):
    fb.scan(1.0)
print("   撤使能后: state=%s bFrameWin=%s uErrId=%s uSegCode=0x%02X bScanOk=%s"
      % (fb.eState, fb.bFrameWin, fb.uErrId, fb.uSegCode, fb.bScanOk))
