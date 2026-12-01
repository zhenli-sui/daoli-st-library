import io, os, sys

p = r'C:\Library\DL_Process\FB_DL_AsuColdBoxCooldownSeq.st'
s = io.open(p, encoding='utf-8').read()
orig = s

reps = []

reps.append(("    _afTempPrev : ARRAY[1..6] OF REAL;   // 上一拍六点温度 [℃] / Previous-scan temperatures [degC]\n", ""))

reps.append(("    _fSumTmp    : REAL := 0.0;     // 温度累加 [℃] / Accumulated temperature [degC]",
             "    _fAvgPrev   : REAL := 0.0;     // 上一拍平均温度 [℃] / Previous-scan mean temperature [degC]\n    _fSumTmp    : REAL := 0.0;     // 温度累加 [℃] / Accumulated temperature [degC]"))

reps.append(("    _fRateTmp   : REAL := 0.0;     // 本拍降温速率 [K/h] / Instantaneous cooling rate [K/h]",
             "    _fRateTmp   : REAL := 0.0;     // 单拍温度变化量绝对值 [K/拍] / Absolute per-scan temperature change [K/scan]"))

reps.append(("""    _fAvgTmp   := DL_CB_TSTART;                     // 平均温度安全初值 / Safe initial mean
    FOR _nIdx := 1 TO DL_CB_POINTS DO
        IF _nIdx <= DL_CB_POINTS THEN
            _afTempPrev[_nIdx] := DL_CB_TSTART;     // 上一拍温度安全初值 / Safe initial previous temperature
        END_IF
    END_FOR
""",
             """    _fAvgTmp   := DL_CB_TSTART;                     // 平均温度安全初值 / Safe initial mean
    _fAvgPrev  := DL_CB_TSTART;                     // 上一拍平均温度安全初值 / Safe initial previous mean
"""))

reps.append(("""    _fRiseTmp := _fAvgTmp - _afTempPrev[1];                 // 相对上一拍首点的回升量 [K]
    _fRateTmp := (0.0 - _fRiseTmp) / DL_CB_TICK_S * DL_CB_CYC;   // 降温速率 [K/h]""",
             """    _fRiseTmp := _fAvgTmp - _fAvgPrev;                      // 相对上一拍平均温度的回升量 [K]
    _fRateTmp := ABS(_fRiseTmp);                            // 单拍温度变化量绝对值 [K/拍]"""))

reps.append(("    DL_CB_RATE_MAX : REAL := 8.0;     // 降温速率上限 [K/h] / Cooling rate ceiling [K/h]",
             "    DL_CB_RATE_MAX : REAL := 2.0;     // 单拍温度跳变上限 [K/拍] / Per-scan temperature jump ceiling [K/scan]"))

reps.append(("    DL_CB_TICK_S   : REAL := 0.1;     // 标称任务周期 [s] / Nominal task cycle [s]\n", ""))

reps.append(("""IF _bFin AND _bDom THEN
    FOR _nIdx := 1 TO DL_CB_POINTS DO
        IF _nIdx <= DL_CB_POINTS THEN
            _afTempPrev[_nIdx] := afTempC[_nIdx];   // 逐点刷新上一拍温度 / Refresh the previous-scan temperatures
        END_IF
    END_FOR
END_IF""",
             """IF _bFin AND _bDom THEN
    _fAvgPrev := _fAvgTmp;                          // 刷新上一拍平均温度 / Refresh the previous-scan mean
END_IF"""))

reps.append(("8279 故障级 降温速率超限", "8279 故障级 单拍温度跳变超限"))
reps.append(("_nCode     := 8279;                     // 故障级：降温速率超限",
             "_nCode     := 8279;                     // 故障级：单拍温度跳变超限"))
reps.append(("         用六点温度梯度与降温速率做双重约束。", "         用六点温度梯度与单拍跳变量做双重约束。"))
reps.append(("相步长 [s] ｜ 温度梯度 [K] ｜ 降温速率 [K/h]", "相步长 [s] ｜ 温度梯度 [K] ｜ 单拍跳变 [K/拍]"))
reps.append(("         AND (DL_CB_TICK_S > DL_CB_EPS);", "         AND (DL_CB_RATE_MAX > DL_CB_EPS);"))

for a, b in reps:
    if a not in s:
        print("MISS:", a[:60].replace("\n", "\\n"))
    s = s.replace(a, b)

io.open(p, 'w', encoding='utf-8').write(s)
print("changed", s != orig)
print("leftover _afTempPrev:", "_afTempPrev" in s)
print("leftover TICK_S:", "TICK_S" in s)
