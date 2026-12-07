(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileDraftRatioCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（纺纱牵伸）
 * 功能 (Function)       : 环锭纺/粗纱机牵伸比核算与牵伸效率判定。机械牵伸由前后罗拉表面速度
 *                         比决定，实际牵伸由喂入/输出线密度比决定；两者之比即牵伸效率，
 *                         效率明显偏离 100% 说明有纤维散失、须条打滑或罗拉握持不良。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据棉纺手册（环锭纺）牵伸效率 95~102% 惯例
 *                         与 GB/T 6097 线密度试验方法；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准实数运算。
 * 接口约定 (Contract)   : 线密度单位 tex（g/km）；速度 m/min；效率偏差带符号，正=实际牵伸偏大。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rInTex      : REAL ｜ 喂入须条线密度 tex
// [IN   ] rOutTex     : REAL ｜ 输出须条线密度 tex
// [IN   ] rFeedMpm    : REAL ｜ 后罗拉表面速度 m/min
// [IN   ] rDelivMpm   : REAL ｜ 前罗拉表面速度 m/min
// [IN   ] rTolPct     : REAL ｜ 牵伸效率允许偏差 %
// [OUT  ] rDraftMech  : REAL ｜ 机械牵伸（前/后速度比）
// [OUT  ] rDraftActual: REAL ｜ 实际牵伸（入/出线密度比）
// [OUT  ] rDraftEffPct: REAL ｜ 牵伸效率 %
// [OUT  ] rDevPct     : REAL ｜ 效率偏差 %
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 预警 2 报警
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] nLevel      : INT
// 计算口径 / formula: mech = vDeliv/vFeed；actual = TexIn/TexOut；eff = actual/mech*100
// 调用示例 / usage:
//   nLv := FC_DL_TextileDraftRatioCalc(rInTex := 4000.0, rOutTex := 500.0,
//   rFeedMpm := 1.2, rDelivMpm := 9.6, rTolPct := 3.0, rDraftMech => rM,
//   rDraftActual => rA, rDraftEffPct => rE, rDevPct => rD, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  100 ms 周期；纯代数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；分母零闸与非有限值闸均内置
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileDraftRatioCalc : INT
VAR_INPUT
    rInTex       : REAL;   // 喂入线密度 [tex] / Feed linear density [tex]
    rOutTex      : REAL;   // 输出线密度 [tex] / Delivered linear density [tex]
    rFeedMpm     : REAL;   // 后罗拉速度 [m/min] / Back roller speed [m/min]
    rDelivMpm    : REAL;   // 前罗拉速度 [m/min] / Front roller speed [m/min]
    rTolPct      : REAL;   // 效率允许偏差 [%] / Allowed efficiency deviation [%]
END_VAR
VAR_OUTPUT
    rDraftMech   : REAL;   // 机械牵伸 [-] / Mechanical draft [-]
    rDraftActual : REAL;   // 实际牵伸 [-] / Actual draft [-]
    rDraftEffPct : REAL;   // 牵伸效率 [%] / Drafting efficiency [%]
    rDevPct      : REAL;   // 效率偏差 [%] / Efficiency deviation [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rEff   : REAL;         // 效率中间量 [%] / Efficiency intermediate [%]
    rDev   : REAL;         // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_EPS  : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate [-]
    DL_BIG  : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate [-]
END_VAR

FC_DL_TextileDraftRatioCalc := 0;
rDraftMech := 0.0;
rDraftActual := 0.0;
rDraftEffPct := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;

// 非有限值闸：NaN 与 Inf 均不满足双侧比较，一次拦全
IF NOT (rInTex > -DL_BIG AND rInTex < DL_BIG)
   OR NOT (rOutTex > -DL_BIG AND rOutTex < DL_BIG)
   OR NOT (rFeedMpm > -DL_BIG AND rFeedMpm < DL_BIG)
   OR NOT (rDelivMpm > -DL_BIG AND rDelivMpm < DL_BIG)
   OR NOT (rTolPct > -DL_BIG AND rTolPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 正定闸：线密度与速度都必须为正，零速意味着机器未运转，不做除零外推
IF (rInTex <= DL_EPS) OR (rOutTex <= DL_EPS)
   OR (rFeedMpm <= DL_EPS) OR (rDelivMpm <= DL_EPS) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTolPct <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDraftMech := rDelivMpm / rFeedMpm;         // 速度比，无因次
rDraftActual := rInTex / rOutTex;           // 线密度比，无因次
rEff := rDraftActual / rDraftMech * 100.0;  // 效率 %

// 饱和：效率在物理上不可能超过 200%，超出视为测量错，钳到边界并置报警
IF rEff > 200.0 THEN
    rEff := 200.0;
    nLevel := 2;
ELSIF rEff < 0.0 THEN
    rEff := 0.0;
    nLevel := 2;
END_IF;
rDraftEffPct := rEff;

rDevPct := rEff - 100.0;
rDev := rDevPct;
IF rDev < 0.0 THEN
    rDev := -rDev;
END_IF;

// 分级：两倍容差为报警，一倍为预警；已判 2 的不回退
IF nLevel < 2 THEN
    IF rDev >= 2.0 * rTolPct THEN
        nLevel := 2;
    ELSIF rDev >= rTolPct THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF;
END_IF;

FC_DL_TextileDraftRatioCalc := nLevel;
END_FUNCTION
