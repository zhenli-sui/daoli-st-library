(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumTabUltrasonicWeldEnergy
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   极耳超声波焊接能量与面能量密度窗口校核：
 *      E = P·t/1000（J）；面能量密度 = E/焊区面积（J/mm²）。
 *      为什么用面能量密度而不是总能量：同一能量打在小焊区会过焊（极耳断裂）、打在焊区以外，
 *      只有面密度才能跨机台、跨焊头尺寸比较，是判定焊接窗口的统一量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 功率 W、焊接时间 ms、焊区面积 mm²、窗口上下限 J/mm²
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPowerW        : REAL                       ｜ 超声功率 W
// [IN  ] fWeldMs        : REAL                       ｜ 焊接时间 ms
// [IN  ] fAreaMm2       : REAL                       ｜ 焊区面积 mm²
// [IN  ] fMinJmm2       : REAL                       ｜ 窗口下限 J/mm²
// [IN  ] fMaxJmm2       : REAL                       ｜ 窗口上限 J/mm²
// [OUT ] fEnergyJ       : REAL                       ｜ 焊接能量 J
// [OUT ] fDensityJmm2   : REAL                       ｜ 面能量密度 J/mm²
// [OUT ] bLow           : BOOL                       ｜ 低于下限（虚焊风险）
// [OUT ] bHigh          : BOOL                       ｜ 高于上限（过焊风险）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fMsToS         : REAL                       ｜ ms→s 换算
// 计算口径 / formula: E=P·t/1000；ρ_E=E/A
// 调用示例 / usage:
//   bV := FC_DL_LithiumTabUltrasonicWeldEnergy(fPowerW := 1200.0, fWeldMs := 350.0, fAreaMm2 := 30.0,
//                 fMinJmm2 := 8.0, fMaxJmm2 := 20.0,
//                 fEnergyJ => fE, fDensityJmm2 => fD, bLow => bL, bHigh => bH, bOk => bOk);
//         // 420 J；14.0 J/mm²；窗口内
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumTabUltrasonicWeldEnergy : BOOL
VAR_INPUT
    fPowerW        : REAL                      ;  // 超声功率 W / Ultrasonic power
    fWeldMs        : REAL                      ;  // 焊接时间 ms / Weld duration
    fAreaMm2       : REAL                      ;  // 焊区面积 mm² / Weld area
    fMinJmm2       : REAL                      ;  // 窗口下限 J/mm² / Lower window bound
    fMaxJmm2       : REAL                      ;  // 窗口上限 J/mm² / Upper window bound
END_VAR
VAR_OUTPUT
    fEnergyJ       : REAL                      ;  // 焊接能量 J / Weld energy
    fDensityJmm2   : REAL                      ;  // 面能量密度 J/mm² / Areal energy density
    bLow           : BOOL                      ;  // 低于下限（虚焊风险） / Below window
    bHigh          : BOOL                      ;  // 高于上限（过焊风险） / Above window
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fMsToS         : REAL                      ;  // ms→s 换算 / Millisecond to second
END_VAR
VAR CONSTANT
    DL_UW_MS             : REAL       := 1000.0        ;  // ms per s / Milliseconds per second
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumTabUltrasonicWeldEnergy := FALSE;
bOk := FALSE; bLow := FALSE; bHigh := FALSE;
fEnergyJ := 0.0; fDensityJmm2 := 0.0;

(* 段 1：全域闸 *)
IF (fPowerW < 100.0) OR (fPowerW > 6000.0) THEN RETURN; END_IF;        // 功率越界 / Power out of range
IF (fWeldMs < 20.0) OR (fWeldMs > 2000.0) THEN RETURN; END_IF;         // 时间越界 / Duration out of range
IF (fAreaMm2 < 1.0) OR (fAreaMm2 > 500.0) THEN RETURN; END_IF;         // 面积越界 / Area out of range
IF (fMinJmm2 < 0.5) OR (fMaxJmm2 <= fMinJmm2) OR (fMaxJmm2 > 100.0) THEN RETURN; END_IF; // 窗口非法 / Invalid window

(* 段 2：能量与面密度 *)
fMsToS := fWeldMs / DL_UW_MS;
fEnergyJ := fPowerW * fMsToS;
fDensityJmm2 := fEnergyJ / fAreaMm2;

bLow := fDensityJmm2 < fMinJmm2;
bHigh := fDensityJmm2 > fMaxJmm2;
bOk := TRUE;
FC_DL_LithiumTabUltrasonicWeldEnergy := bOk;

END_FUNCTION
