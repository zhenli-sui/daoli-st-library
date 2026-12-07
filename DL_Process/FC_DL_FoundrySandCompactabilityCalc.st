(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundrySandCompactabilityCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   型砂紧实率与含水量的联动换算：紧实率对含水量近似线性（同一膨润土牌号下灵敏度
 *      约 10~14 %CB / %H2O），据此把"紧实率偏差"折成"应补/应减水量"，并折算成
 *      该批砂量的加水量（kg）。目标窗口 ±2 %CB 直接判合格，避免每个班重复取样。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入实测/目标紧实率、灵敏度、砂处理量；输出含水量调整量与补水量（kg）
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCompactMeas   : REAL                     ｜ 实测紧实率 %CB
// [IN  ] fCompactTarget : REAL                     ｜ 目标紧实率 %CB
// [IN  ] fSens          : REAL                     ｜ 灵敏度 %CB/(%H2O)
// [IN  ] fSandTons      : REAL                     ｜ 本批砂量 t
// [OUT ] fWaterDeltaPct : REAL                     ｜ 含水量调整 %
// [OUT ] fWaterKg       : REAL                     ｜ 补水量 kg
// [OUT ] bInWindow      : BOOL                     ｜ 紧实率在窗口内
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fRaw           : REAL                     ｜ 偏差中间量
// 计算口径 / formula:
//   dW = (CB目标 − CB实测) / K；补水 kg = dW/100 × 砂量(t) × 1000；|CB实测−CB目标| ≤ 2 判窗口内
// 调用示例 / usage:
//   r := FC_DL_FoundrySandCompactabilityCalc(fCompactMeas := 34.0, fCompactTarget := 38.0, fSens := 12.0,
//                fSandTons := 20.0, fWaterDeltaPct => 0.3333, fWaterKg => 66.6667,
//                bInWindow => FALSE, bOk => TRUE);
//   // 含水量需上调 0.333 %，20 t 砂补水 66.7 kg；紧实率偏离 4 %CB 判窗口外 → fWaterDeltaPct=0.3333；fWaterKg=66.6667；bInWindow=FALSE；bOk=TRUE
// 扫描周期 / scan:  每批型砂检测后调用一次（约 30 min 一次），纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundrySandCompactabilityCalc : BOOL
VAR_INPUT
    fCompactMeas   : REAL                      ;  // 实测紧实率 %CB / Measured compactability
    fCompactTarget : REAL                      ;  // 目标紧实率 %CB / Target
    fSens          : REAL                      ;  // 灵敏度 %CB/(%H2O) / Sensitivity
    fSandTons      : REAL                      ;  // 本批砂量 t / Sand batch tons
END_VAR
VAR_OUTPUT
    fWaterDeltaPct : REAL                      ;  // 含水量调整 % / Water delta
    fWaterKg       : REAL                      ;  // 补水量 kg / Water kg
    bInWindow      : BOOL                      ;  // 紧实率在窗口内 / In window
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fRaw           : REAL                      ;  // 偏差中间量 / Scratch
END_VAR
VAR CONSTANT
    DL_FD_CB_MIN              : REAL     := 10.0             ;  // 紧实率下限 % / CB min
    DL_FD_CB_MAX              : REAL     := 70.0             ;  // 紧实率上限 % / CB max
    DL_FD_CB_WIN              : REAL     := 2.0              ;  // 窗口半宽 % / Window
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundrySandCompactabilityCalc := FALSE;
fWaterDeltaPct := 0.0; fWaterKg := 0.0; bInWindow := FALSE; bOk := FALSE;

(* 段 1：域闸（灵敏度为 0 会除零；砂量为 0 无意义） *)
IF (fSens <= 0.0) OR (fSens > 50.0) THEN RETURN; END_IF;
IF (fCompactTarget < DL_FD_CB_MIN) OR (fCompactTarget > DL_FD_CB_MAX) THEN RETURN; END_IF;
IF (fCompactMeas < 0.0) OR (fCompactMeas > 100.0) THEN RETURN; END_IF;
IF fSandTons <= 0.0 THEN RETURN; END_IF;

(* 段 2：灵敏度反演含水量偏差 *)
fRaw := (fCompactTarget - fCompactMeas) / fSens;
fWaterDeltaPct := fRaw;

(* 段 3：折成质量（1 % × 1 t = 10 kg） *)
fWaterKg := fWaterDeltaPct / 100.0 * fSandTons * 1000.0;

(* 段 4：窗口判定 *)
bInWindow := ABS(fCompactMeas - fCompactTarget) <= DL_FD_CB_WIN;
bOk := TRUE;
FC_DL_FoundrySandCompactabilityCalc := bOk;
END_FUNCTION
