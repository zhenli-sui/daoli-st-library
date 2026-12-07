(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperVacuumPumpLoadCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   纸机真空系统（水环/透平泵）等温压缩功率与电功率：
 *      P = p1·Q·ln(p1/p2)/η，p1 为大气压 101.325 kPa，p2 = 101.325 − 真空度。
 *      为什么用等温而不是绝热：纸机真空泵的压缩比小（1.2~3），级间喷水冷却接近等温，
 *      按绝热算会把功率高估 15%~20%，选型偏大、长期低负荷运行。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 真空度 kPa（表压）、抽气量 m³/min（吸入状态）、泵效率与电机效率 0~1
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fVacKpa        : REAL                       ｜ 真空度 kPa（表压）
// [IN  ] fFlowM3min     : REAL                       ｜ 抽气量 m³/min
// [IN  ] fPumpEff       : REAL                       ｜ 泵等温效率 0~1
// [IN  ] fMotorEff      : REAL                       ｜ 电机效率 0~1
// [OUT ] fShaftKw       : REAL                       ｜ 轴功率 kW
// [OUT ] fElecKw        : REAL                       ｜ 电功率 kW
// [OUT ] fCompRatio     : REAL                       ｜ 压缩比 p1/p2
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fP2            : REAL                       ｜ 绝对排气压力 kPa
// [LOC ] fQ             : REAL                       ｜ 抽气量 m³/s
// 计算口径 / formula: p2=101.325−vac；P=101.325·(Q/60)·ln(101.325/p2)/η_p；P_e=P/η_m
// 调用示例 / usage:
//   bV := FC_DL_PaperVacuumPumpLoadCalc(fVacKpa := 40.0, fFlowM3min := 60.0,
//                 fPumpEff := 0.60, fMotorEff := 0.93,
//                 fShaftKw => fP, fElecKw => fE, fCompRatio => fR, bOk => bOk);
//         // p2=61.325；ln≈0.502；轴功率 84.8 kW；电功率 91.2 kW
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperVacuumPumpLoadCalc : BOOL
VAR_INPUT
    fVacKpa        : REAL                      ;  // 真空度 kPa（表压） / Vacuum level in kPa gauge
    fFlowM3min     : REAL                      ;  // 抽气量 m³/min / Air extraction rate
    fPumpEff       : REAL                      ;  // 泵等温效率 0~1 / Isothermal pump efficiency
    fMotorEff      : REAL                      ;  // 电机效率 0~1 / Motor efficiency
END_VAR
VAR_OUTPUT
    fShaftKw       : REAL                      ;  // 轴功率 kW / Shaft power
    fElecKw        : REAL                      ;  // 电功率 kW / Electrical input power
    fCompRatio     : REAL                      ;  // 压缩比 p1/p2 / Compression ratio
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fP2            : REAL                      ;  // 绝对排气压力 kPa / Absolute discharge pressure
    fQ             : REAL                      ;  // 抽气量 m³/s / Extraction rate in cubic metres per second
END_VAR
VAR CONSTANT
    DL_ATM_KPA           : REAL       := 101.325       ;  // 标准大气压 kPa / Standard atmosphere
    DL_VAC_MIN           : REAL       := 5.0           ;  // 最小有效真空度 kPa / Minimum meaningful vacuum
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperVacuumPumpLoadCalc := FALSE;
bOk := FALSE;
fShaftKw := 0.0; fElecKw := 0.0; fCompRatio := 1.0;

(* 段 1：全域闸 *)
IF (fVacKpa < DL_VAC_MIN) OR (fVacKpa > 85.0) THEN RETURN; END_IF;   // 真空度越界 / Vacuum out of range
IF (fFlowM3min < 0.5) OR (fFlowM3min > 3000.0) THEN RETURN; END_IF;  // 抽气量越界 / Flow out of range
IF (fPumpEff < 0.20) OR (fPumpEff > 0.95) THEN RETURN; END_IF;       // 泵效率越界 / Pump efficiency out of range
IF (fMotorEff < 0.70) OR (fMotorEff > 1.0) THEN RETURN; END_IF;      // 电机效率越界 / Motor efficiency out of range

(* 段 2：绝对压力与压缩比 *)
fP2 := DL_ATM_KPA - fVacKpa;
IF fP2 < 15.0 THEN RETURN; END_IF;                                   // 残余压力过低（接近极限真空）/ Too close to ultimate vacuum
fCompRatio := DL_ATM_KPA / fP2;

(* 段 3：等温压缩功率 *)
fQ := fFlowM3min / 60.0;                                             // m³/s / Cubic metres per second
fShaftKw := DL_ATM_KPA * fQ * LN(fCompRatio) / fPumpEff;             // kPa·m³/s = kW / Kilowatts
fElecKw := fShaftKw / fMotorEff;

bOk := TRUE;
FC_DL_PaperVacuumPumpLoadCalc := bOk;

END_FUNCTION
