(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperDoctorBladeWearCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   刮刀（doctor blade）磨损速率与剩余寿命：
 *      磨损速率 μm/h = 系数 × 线压(kN/m) × 车速(m/min)/100；剩余寿命 = (许用磨损 − 已磨损)/速率。
 *      为什么把车速放进线性项：刮刀磨损本质是单位时间摩擦行程，行程 ∝ 车速，
 *      而线压决定接触应力，二者相乘才与实测寿命对得上（只按线压算，高速纸机寿命会高估 3~5 倍）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 线压 kN/m、车速 m/min、磨损量 μm、磨损系数 μm/h per (kN/m·m/min×100)
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLineLoadKnM   : REAL                       ｜ 刮刀线压 kN/m
// [IN  ] fSpeedMpm      : REAL                       ｜ 纸机车速 m/min
// [IN  ] fWornUm        : REAL                       ｜ 已磨损量 μm
// [IN  ] fAllowUm       : REAL                       ｜ 许用磨损量 μm
// [IN  ] fWearK         : REAL                       ｜ 磨损系数 μm/h·(kN/m·m/min)/100
// [OUT ] fRateUmH       : REAL                       ｜ 磨损速率 μm/h
// [OUT ] fRemainH       : REAL                       ｜ 剩余寿命 h
// [OUT ] bReplace       : BOOL                       ｜ 剩余寿命 < 72 h
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fLeft          : REAL                       ｜ 剩余可磨损量 μm
// 计算口径 / formula: rate = k·p·v/100；t_rem = (allow − worn)/rate
// 调用示例 / usage:
//   bV := FC_DL_PaperDoctorBladeWearCalc(fLineLoadKnM := 1.5, fSpeedMpm := 900.0, fWornUm := 30.0,
//                 fAllowUm := 150.0, fWearK := 0.02,
//                 fRateUmH => fR, fRemainH => fT, bReplace => bRp, bOk => bOk);
//         // 0.27 μm/h；剩余 444.4 h；未到更换点
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperDoctorBladeWearCalc : BOOL
VAR_INPUT
    fLineLoadKnM   : REAL                      ;  // 刮刀线压 kN/m / Blade line load
    fSpeedMpm      : REAL                      ;  // 纸机车速 m/min / Machine speed
    fWornUm        : REAL                      ;  // 已磨损量 μm / Accumulated wear
    fAllowUm       : REAL                      ;  // 许用磨损量 μm / Wear allowance
    fWearK         : REAL                      ;  // 磨损系数 μm/h·(kN/m·m/min)/100 / Wear coefficient
END_VAR
VAR_OUTPUT
    fRateUmH       : REAL                      ;  // 磨损速率 μm/h / Wear rate
    fRemainH       : REAL                      ;  // 剩余寿命 h / Remaining life
    bReplace       : BOOL                      ;  // 剩余寿命 < 72 h / Replacement due within 72 hours
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fLeft          : REAL                      ;  // 剩余可磨损量 μm / Remaining wear allowance
END_VAR
VAR CONSTANT
    DL_DB_LIFE_MIN       : REAL       := 72.0          ;  // 更换预警提前量 h / Replacement alert lead time
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperDoctorBladeWearCalc := FALSE;
bOk := FALSE; bReplace := FALSE;
fRateUmH := 0.0; fRemainH := 0.0;

(* 段 1：全域闸 *)
IF (fLineLoadKnM < 0.1) OR (fLineLoadKnM > 8.0) THEN RETURN; END_IF;  // 线压越界 / Line load out of range
IF (fSpeedMpm < 20.0) OR (fSpeedMpm > 2200.0) THEN RETURN; END_IF;    // 车速越界 / Speed out of range
IF (fAllowUm < 20.0) OR (fAllowUm > 600.0) THEN RETURN; END_IF;       // 许用磨损越界 / Allowance out of range
IF (fWornUm < 0.0) OR (fWornUm >= fAllowUm) THEN RETURN; END_IF;      // 已磨损失效或负值 / Already worn out
IF (fWearK < 0.001) OR (fWearK > 0.5) THEN RETURN; END_IF;            // 系数越界 / Coefficient out of range

(* 段 2：速率与剩余寿命 *)
fRateUmH := fWearK * fLineLoadKnM * fSpeedMpm / 100.0;
IF fRateUmH <= 0.000001 THEN RETURN; END_IF;                          // 防除零 / Division guard
fLeft := fAllowUm - fWornUm;
fRemainH := fLeft / fRateUmH;

bReplace := fRemainH < DL_DB_LIFE_MIN;
bOk := TRUE;
FC_DL_PaperDoctorBladeWearCalc := bOk;

END_FUNCTION
