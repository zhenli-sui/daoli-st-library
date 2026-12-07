(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibResonanceBandDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   共振带识别：机组做转速扫描时，若各转速下的峰值频率几乎不随转速移动（相对散差
 *      ≤ 5 %），说明这个峰由结构固有频率决定，而不是由转速决定——这就是共振。
 *      共振与不平衡的处理方式完全不同（一个改结构/避开转速区，一个做动平衡），
 *      判错方向会把配重加到共振点上，越配越差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入 3~6 个转速点的峰值频率与幅值、散差门限；输出峰值频率均值、散差与共振判定
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aPeakHz        : ARRAY[0..5] OF REAL      ｜ 各转速点峰值频率 Hz
// [IN  ] aPeakAmp       : ARRAY[0..5] OF REAL      ｜ 各转速点峰值幅值
// [IN  ] nPts           : INT                      ｜ 有效点数 3..6
// [IN  ] fSpreadLimitPct : REAL                     ｜ 散差门限 %
// [OUT ] fMeanHz        : REAL                     ｜ 峰值频率均值 Hz
// [OUT ] fSpreadPct     : REAL                     ｜ 频率散差 %
// [OUT ] fMinAmp        : REAL                     ｜ 最小峰值幅值
// [OUT ] bResonance     : BOOL                     ｜ 判为共振
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fSum           : REAL                     ｜ 频率和
// [LOC ] fLo            : REAL                     ｜ 最小频率
// [LOC ] fHi            : REAL                     ｜ 最大频率
// [LOC ] k              : INT                      ｜ 点循环
// 计算口径 / formula:
//   散差 % = (f最大 − f最小)/f均值 × 100；≤ 门限且各点幅值均为正判共振
// 调用示例 / usage:
//   r := FC_DL_VibResonanceBandDiag(aPeakHz := [148.2, 150.1, 149.4, 0.0, 0.0, 0.0], aPeakAmp := [1.1, 1.3, 1.2, 0.0, 0.0, 0.0], nPts := 3,
//                fSpreadLimitPct := 5.0, fMeanHz => 149.2333, fSpreadPct => 1.2732,
//                fMinAmp => 1.1, bResonance => TRUE, bOk => TRUE);
//   // 均值 149.2 Hz、散差 1.27 % ≤ 5 % → 判共振带 → fMeanHz=149.2333；fSpreadPct=1.2732；fMinAmp=1.1；bResonance=TRUE；bOk=TRUE
// 扫描周期 / scan:  转速扫描试验结束后调用一次，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibResonanceBandDiag : BOOL
VAR_INPUT
    aPeakHz        : ARRAY[0..5] OF REAL       ;  // 各转速点峰值频率 Hz / Peak freq
    aPeakAmp       : ARRAY[0..5] OF REAL       ;  // 各转速点峰值幅值 / Peak amp
    nPts           : INT                       ;  // 有效点数 3..6 / Points
    fSpreadLimitPct: REAL                      ;  // 散差门限 % / Spread limit
END_VAR
VAR_OUTPUT
    fMeanHz        : REAL                      ;  // 峰值频率均值 Hz / Mean freq
    fSpreadPct     : REAL                      ;  // 频率散差 % / Spread
    fMinAmp        : REAL                      ;  // 最小峰值幅值 / Min amp
    bResonance     : BOOL                      ;  // 判为共振 / Resonance
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fSum           : REAL                      ;  // 频率和 / Sum
    fLo            : REAL                      ;  // 最小频率 / Min
    fHi            : REAL                      ;  // 最大频率 / Max
    k              : INT                       ;  // 点循环 / Loop
END_VAR
VAR CONSTANT
    DL_VB_PTS_MIN             : INT      := 3                ;  // 最少点数 / Pts min
    DL_VB_SPREAD_MAX          : REAL     := 20.0             ;  // 散差上限 % / Spread cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibResonanceBandDiag := FALSE;
fMeanHz := 0.0; fSpreadPct := 0.0; fMinAmp := 0.0; bResonance := FALSE; bOk := FALSE;
fSum := 0.0; fLo := 1.0E9; fHi := 0.0;

(* 段 1：域闸 *)
IF (nPts < DL_VB_PTS_MIN) OR (nPts > 6) THEN RETURN; END_IF;
IF (fSpreadLimitPct <= 0.0) OR (fSpreadLimitPct > DL_VB_SPREAD_MAX) THEN RETURN; END_IF;

(* 段 2：均值与极值 *)
FOR k := 0 TO nPts - 1 DO
    IF aPeakHz[k] <= 0.0 THEN RETURN; END_IF;
    IF aPeakAmp[k] < 0.0 THEN RETURN; END_IF;
    fSum := fSum + aPeakHz[k];
    IF aPeakHz[k] < fLo THEN fLo := aPeakHz[k]; END_IF;
    IF aPeakHz[k] > fHi THEN fHi := aPeakHz[k]; END_IF;
    IF (k = 0) OR (aPeakAmp[k] < fMinAmp) THEN fMinAmp := aPeakAmp[k]; END_IF;
END_FOR;

fMeanHz := fSum / INT_TO_REAL(nPts);

(* 段 3：散差与判定 *)
fSpreadPct := (fHi - fLo) / fMeanHz * 100.0;
bResonance := (fSpreadPct <= fSpreadLimitPct) AND (fMinAmp > 0.0);

bOk := TRUE;
FC_DL_VibResonanceBandDiag := bResonance;
END_FUNCTION
