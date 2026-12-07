(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TailingCriticalVelocityCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   尾矿浆管道临界（不淤）流速与沉积风险：
 *      Durand 式 V_c=F_L·sqrt(2gD(S−1))；实际流速 V=Q/(πD²/4)。
 *      判据 V ≥ 1.1·V_c（10% 余量）才判不淤。这是"泵选了多大、管径够不够"的唯一硬约束：
 *      流速不足时粗颗粒沉底、形成"滑动床"，泵压升高、管道磨穿都在下游几十米处先发生。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 管径 m、固体比重、Durand 系数 F_L（1.1~1.5）、浆体流量 m³/h
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPipeDiaM        : REAL                       ｜ 管道内径 m
// [IN  ] fSolidSg         : REAL                       ｜ 固体比重（水=1）
// [IN  ] fFlCoeff         : REAL                       ｜ Durand 系数 F_L
// [IN  ] fSlurryFlowM3h   : REAL                       ｜ 浆体流量 m³/h
// [OUT ] fCritVelMs       : REAL                       ｜ 临界流速 m/s
// [OUT ] fActVelMs        : REAL                       ｜ 实际流速 m/s
// [OUT ] fVelMarginPct    : REAL                       ｜ 流速余量 %
// [OUT ] bDepositRisk     : BOOL                       ｜ 沉积风险（余量<10%）
// [LOC ] nArea            : REAL                       ｜ 管道截面积 m²
// 计算口径 / formula: Vc=FL·sqrt(2gD(S−1))；V=Q/(πD²/4)/3600；V≥1.1Vc
// 调用示例 / usage:
//   bOk := FC_DL_TailingCriticalVelocityCalc(fPipeDiaM := 0.25, fSolidSg := 2.7,
//           fFlCoeff := 1.34, fSlurryFlowM3h := 250.0, fCritVelMs => fVc,
//           fActVelMs => fVa, fVelMarginPct => fMg);
//   // 期望输出: fVc=3.869 fVa=1.415 fMg=-63.4
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TailingCriticalVelocityCalc : BOOL
VAR_INPUT
    fPipeDiaM        : REAL                      ;  // 管道内径 m / Pipe inner diameter
    fSolidSg         : REAL                      ;  // 固体比重（水=1） / Solids specific gravity
    fFlCoeff         : REAL                      ;  // Durand 系数 F_L / Durand coefficient
    fSlurryFlowM3h   : REAL                      ;  // 浆体流量 m³/h / Slurry flow rate
END_VAR
VAR_OUTPUT
    fCritVelMs       : REAL                      ;  // 临界流速 m/s / Critical velocity
    fActVelMs        : REAL                      ;  // 实际流速 m/s / Actual velocity
    fVelMarginPct    : REAL                      ;  // 流速余量 % / Velocity margin
    bDepositRisk     : BOOL                      ;  // 沉积风险（余量<10%） / Deposition risk
END_VAR
VAR
    nArea            : REAL                      ;  // 管道截面积 m² / Pipe cross-section
END_VAR

IF (fPipeDiaM <= 0.0) OR (fSolidSg <= 1.0) OR (fFlCoeff <= 0.0) THEN
    fCritVelMs := 0.0; fActVelMs := 0.0; fVelMarginPct := 0.0; bDepositRisk := TRUE;
    FC_DL_TailingCriticalVelocityCalc := FALSE;
    RETURN;
END_IF;

fCritVelMs := fFlCoeff * SQRT(2.0 * 9.81 * fPipeDiaM * (fSolidSg - 1.0));

nArea := 3.14159265 / 4.0 * fPipeDiaM * fPipeDiaM;
IF (nArea <= 0.0) OR (fSlurryFlowM3h <= 0.0) THEN
    bDepositRisk := TRUE;
    FC_DL_TailingCriticalVelocityCalc := FALSE;
    RETURN;
END_IF;

fActVelMs := fSlurryFlowM3h / 3600.0 / nArea;

IF fCritVelMs > 0.0 THEN
    fVelMarginPct := (fActVelMs / fCritVelMs - 1.0) * 100.0;
ELSE
    fVelMarginPct := 0.0;
END_IF;

bDepositRisk := fActVelMs < 1.1 * fCritVelMs;

FC_DL_TailingCriticalVelocityCalc := bDepositRisk = FALSE;

END_FUNCTION
