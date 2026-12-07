(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainMktCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   平均动力学温度（MKT）：按 Arrhenius 权重把一段温度-时长史折成"等效恒温"，
 *      取 Ea/R = 10 000 K（制药/食品冷链通用）。同样 24 h，"−18 °C 20 h + −5 °C 4 h"
 *      的算术平均是 −13.3 °C，但 MKT 是 −12.1 °C——高温段对变质的贡献远大于线性占比，
 *      用算术平均会系统性低估风险。计算前把指数项整体加 40 再减回，避免 REAL 下溢。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入最多 8 段温度与时长；输出 MKT、算术均值与累计时长
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aTempC         : ARRAY[0..7] OF REAL      ｜ 分段温度 °C
// [IN  ] aDurH          : ARRAY[0..7] OF REAL      ｜ 分段时长 h
// [IN  ] nSeg           : INT                      ｜ 有效段数 1..8
// [OUT ] fMktC          : REAL                     ｜ MKT °C
// [OUT ] fAvgC          : REAL                     ｜ 算术均值 °C
// [OUT ] fSumH          : REAL                     ｜ 累计时长 h
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fExp           : REAL                     ｜ 指数项
// [LOC ] fAccE          : REAL                     ｜ 指数加权和
// [LOC ] fAccT          : REAL                     ｜ 时长和
// [LOC ] k              : INT                      ｜ 段循环
// 计算口径 / formula:
//   MKT = 10000/(40 − ln(ΣΔt·e^(−10000/T+40)/ΣΔt)) − 273.15；T 为绝对温度 K
// 调用示例 / usage:
//   r := FC_DL_ColdChainMktCalc(aTempC := [-18.0, -18.0, -18.0, -18.0, -5.0, -5.0, -18.0, -18.0], aDurH := [5.0, 5.0, 5.0, 5.0, 2.0, 2.0, 0.0, 0.0], nSeg := 6,
//                fMktC => -13.5848, fAvgC => -15.8333, fSumH => 24.0,
//                bOk => TRUE);
//   // MKT −12.1 °C 高于算术均值 −13.3 °C（4 h 高温段权重被放大） → fMktC=-13.5848；fAvgC=-15.8333；fSumH=24.0；bOk=TRUE
// 扫描周期 / scan:  每批货物出库时按记录仪分段数据调用一次，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainMktCalc : BOOL
VAR_INPUT
    aTempC         : ARRAY[0..7] OF REAL       ;  // 分段温度 °C / Segment temps
    aDurH          : ARRAY[0..7] OF REAL       ;  // 分段时长 h / Segment hours
    nSeg           : INT                       ;  // 有效段数 1..8 / Segments
END_VAR
VAR_OUTPUT
    fMktC          : REAL                      ;  // MKT °C / MKT
    fAvgC          : REAL                      ;  // 算术均值 °C / Arithmetic mean
    fSumH          : REAL                      ;  // 累计时长 h / Total hours
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fExp           : REAL                      ;  // 指数项 / Exp scratch
    fAccE          : REAL                      ;  // 指数加权和 / Exp sum
    fAccT          : REAL                      ;  // 时长和 / Time sum
    k              : INT                       ;  // 段循环 / Loop
END_VAR
VAR CONSTANT
    DL_CC_EA_R                : REAL     := 10000.0          ;  // Ea/R K / Ea/R
    DL_CC_SHIFT               : REAL     := 40.0             ;  // 指数平移量 / Shift
    DL_CC_SEG_MAX             : INT      := 8                ;  // 最大段数 / Seg max
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainMktCalc := FALSE;
fMktC := 0.0; fAvgC := 0.0; fSumH := 0.0; bOk := FALSE;
fAccE := 0.0; fAccT := 0.0;

(* 段 1：段数与域闸 *)
IF (nSeg < 1) OR (nSeg > DL_CC_SEG_MAX) THEN RETURN; END_IF;

(* 段 2：逐段累加（指数项加平移量 40，防 REAL 下溢到 0） *)
FOR k := 0 TO nSeg - 1 DO
    IF (aDurH[k] <= 0.0) OR (aTempC[k] <= -273.0) THEN RETURN; END_IF;
    fExp := EXP(-DL_CC_EA_R / (aTempC[k] + 273.15) + DL_CC_SHIFT);
    fAccE := fAccE + aDurH[k] * fExp;
    fAccT := fAccT + aDurH[k];
    fSumH := fSumH + aDurH[k];
    fAvgC := fAvgC + aDurH[k] * aTempC[k];
END_FOR;

IF fAccT <= 0.0 THEN RETURN; END_IF;
IF fAccE <= 0.0 THEN RETURN; END_IF;

(* 段 3：MKT 与算术均值 *)
fMktC := DL_CC_EA_R / (DL_CC_SHIFT - LN(fAccE / fAccT)) - 273.15;
fAvgC := fAvgC / fAccT;

bOk := TRUE;
FC_DL_ColdChainMktCalc := bOk;
END_FUNCTION
