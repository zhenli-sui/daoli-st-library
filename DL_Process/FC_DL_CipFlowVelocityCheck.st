(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CipFlowVelocityCheck
 * 类型 (Type)           : FC（食品饮料：CIP 清洗流速与流态判据）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料清洗
 * 功能 (Function)       : CIP 洗得干净与否，主要看"管壁剪切"够不够，而剪切由流速
 *                         决定：行业通行的下限是 1.5 m/s（对应水在常见管径下进入
 *                         湍流）。同样是 20 m³/h，DN50 是 2.8 m/s 合格，DN80 只有
 *                         1.1 m/s 不合格——很多"洗不干净"的根因就是管径选大了而
 *                         泵流量按老管线配的。本件由流量与内径算流速、雷诺数，
 *                         并反算达到下限所需的流量，直接给出"还差多少"。
 *                         粘度用运动粘度（mm²/s），温度影响由调用方折算后传入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CIP 清洗流速下限 1.5 m/s
 *                         通行准则与圆管流动连续性方程、雷诺数定义独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 流量单位 m³/h，内径 mm，粘度 mm²/s。rDensity 仅用于
 *                         输出参考，不参与判据（判据用运动粘度）。bAdequate 同时
 *                         要求 v ≥ rMinVel 且 Re ≥ rMinRe，二者缺一即不合格。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFlowM3h   : REAL ｜ 清洗液流量（m³/h）
// [IN   ] rPipeIdMm  : REAL ｜ 管道内径（mm）
// [IN   ] rViscMm2s  : REAL ｜ 运动粘度（mm²/s，20 ℃ 水约 1.0）
// [IN   ] rMinVel    : REAL ｜ 最小流速（m/s，通行值 1.5）
// [IN   ] rMinRe     : REAL ｜ 最小雷诺数（湍流门槛，通行值 10000）
// [OUT  ] rVelocity  : REAL ｜ 实际流速（m/s）
// [OUT  ] rReynolds  : REAL ｜ 雷诺数
// [OUT  ] rFlowNeedM3h : REAL｜ 达到最小流速所需流量（m³/h）
// [OUT  ] rDeficitPct : REAL ｜ 流量缺口（%，正为不足）
// [OUT  ] bAdequate  : BOOL ｜ 流速与流态均达标
// [OUT  ] bParamOk   : BOOL ｜ 参数合法
// 调用示例 / usage:
//   bOk := FC_DL_CipFlowVelocityCheck(rFlowM3h := rFlow, rPipeIdMm := 76.0,
//       rViscMm2s := 1.0, rMinVel := 1.5, rMinRe := 10000.0,
//       rVelocity => rV, rReynolds => rRe, rFlowNeedM3h => rQn,
//       rDeficitPct => rDef, bAdequate => bA, bParamOk => bP);
// 扫描周期 / scan:   纯函数；清洗启动前校核一次，运行中按 5 s 复算即可
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_CipFlowVelocityCheck : BOOL
VAR_INPUT
    rFlowM3h  : REAL;
    rPipeIdMm : REAL := 76.0;
    rViscMm2s : REAL := 1.0;
    rMinVel   : REAL := 1.5;
    rMinRe    : REAL := 10000.0;
END_VAR
VAR_OUTPUT
    rVelocity    : REAL;
    rReynolds    : REAL;
    rFlowNeedM3h : REAL;
    rDeficitPct  : REAL;
    bAdequate    : BOOL;
    bParamOk     : BOOL;
END_VAR
VAR
    rDm   : REAL;
    rArea : REAL;
    rQ    : REAL;
    rNu   : REAL;
END_VAR

FC_DL_CipFlowVelocityCheck := FALSE;
rVelocity := 0.0;
rReynolds := 0.0;
rFlowNeedM3h := 0.0;
rDeficitPct := 0.0;
bAdequate := FALSE;
bParamOk := (rPipeIdMm > 0.0) AND (rMinVel > 0.0);

IF NOT bParamOk THEN
    RETURN;
END_IF

rDm := rPipeIdMm / 1000.0;
rArea := 3.14159265 * rDm * rDm / 4.0;
IF rArea <= 0.0 THEN
    bParamOk := FALSE;
    RETURN;
END_IF

// 流速：Q(m³/h) → m³/s → /面积
rQ := rFlowM3h / 3600.0;
IF rQ < 0.0 THEN
    rQ := 0.0;
END_IF
rVelocity := rQ / rArea;

// 到达最小流速所需流量
rFlowNeedM3h := rMinVel * rArea * 3600.0;
IF rFlowNeedM3h > 0.0 THEN
    rDeficitPct := (rFlowNeedM3h - rFlowM3h) / rFlowNeedM3h * 100.0;
END_IF

// 雷诺数：粘度必须为正，否则不给结论
rNu := rViscMm2s / 1000000.0;
IF rNu > 0.0 THEN
    rReynolds := rVelocity * rDm / rNu;
END_IF

bAdequate := (rVelocity >= rMinVel) AND (rReynolds >= rMinRe);
FC_DL_CipFlowVelocityCheck := bAdequate;

END_FUNCTION
