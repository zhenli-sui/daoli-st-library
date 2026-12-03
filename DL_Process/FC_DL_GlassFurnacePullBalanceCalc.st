(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassFurnacePullBalanceCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（熔窑拉引平衡）
 * 功能 (Function)       : 熔窑出料平衡双指标：① 熔化率 = 拉引量/熔化面积（t/m²·d），
 *                         这是窑炉负荷的唯一可比指标——同样 400t/d，池窑熔化面积从 160m²
 *                         增到 200m² 就是完全不同的工况，只报吨位没有意义；② 投料与拉引
 *                         的净差决定液位走向，正差液位涨、负差液位落，是操作工最直接的
 *                         调节依据。液位偏差与熔化率分别判级，避免"液位正常就以为负荷正常"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《玻璃工艺学》熔窑熔化率与液位控制
 *                         章、GB/T 1347 日用玻璃池窑能耗限额；双指标判级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 吨位 t/d，面积 m²，液位 mm。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPullTpd       : REAL ｜ 拉引量 t/d
// [IN   ] rMeltAreaM2    : REAL ｜ 熔化面积 m²
// [IN   ] rBatchTpd      : REAL ｜ 投料量 t/d（湿基折算为干基后）
// [IN   ] rLevelMm       : REAL ｜ 玻璃液位实测 mm
// [IN   ] rLevelTargetMm : REAL ｜ 液位设定 mm
// [OUT  ] rMeltRate      : REAL ｜ 熔化率 t/(m2*d)
// [OUT  ] rNetTpd        : REAL ｜ 投料−拉引 t/d（正=液位涨）
// [OUT  ] rLevelDevMm    : REAL ｜ 液位偏差 mm（正=偏高）
// [OUT  ] nLevel         : INT  ｜ 0 正常 1 关注 2 超限
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 熔化率         : REAL ｜ t/(m2*d)，非法时返回 -1.0
// 计算口径 / formula: 熔化率=拉引/熔化面积；净差=投料−拉引；偏差=实测−设定
// 调用示例 / usage:
//   rR := FC_DL_GlassFurnacePullBalanceCalc(rPullTpd := 420.0, rMeltAreaM2 := 180.0,
//           rBatchTpd := 424.0, rLevelMm := 12.0, rLevelTargetMm := 10.0,
//           rMeltRate => rMr, rNetTpd => rNt, rLevelDevMm => rLd,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（5~10 s；液位有波动，取样过密会被噪声带偏）
// 运行环境 / env:   IEC 61131-3 标准 ST；浮法/器皿池窑通用，全电熔窑另配功率平衡件
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassFurnacePullBalanceCalc : REAL
VAR_INPUT
    rPullTpd       : REAL;   // 拉引量 [t/d] / Pull rate [t/d]
    rMeltAreaM2    : REAL;   // 熔化面积 [m2] / Melting area [m2]
    rBatchTpd      : REAL;   // 投料量 [t/d] / Batch charged [t/d]
    rLevelMm       : REAL;   // 液位实测 [mm] / Glass level [mm]
    rLevelTargetMm : REAL;   // 液位设定 [mm] / Level setpoint [mm]
END_VAR
VAR_OUTPUT
    rMeltRate   : REAL;   // 熔化率 [t/(m2*d)] / Melting rate [t/(m2*d)]
    rNetTpd     : REAL;   // 净差 [t/d] / Net balance [t/d]
    rLevelDevMm : REAL;   // 液位偏差 [mm] / Level deviation [mm]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAbsDev : REAL;   // 液位偏差绝对值 [mm] / Absolute level deviation [mm]
END_VAR
VAR CONSTANT
    DL_BIG        : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS        : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_RATE_WARN  : REAL := 2.2;      // 熔化率关注 [t/(m2*d)] / Rate watch
    DL_RATE_MAX   : REAL := 2.5;      // 熔化率上限 [t/(m2*d)] / Rate limit
    DL_LVL_WARN   : REAL := 1.5;      // 液位关注偏差 [mm] / Level watch [mm]
    DL_LVL_MAX    : REAL := 3.0;      // 液位上限偏差 [mm] / Level limit [mm]
END_VAR

// 段 1｜预置
FC_DL_GlassFurnacePullBalanceCalc := -1.0;
rMeltRate := 0.0;
rNetTpd := 0.0;
rLevelDevMm := 0.0;
nLevel := 0;
bBad := FALSE;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rPullTpd > -DL_BIG AND rPullTpd < DL_BIG)
   OR NOT (rMeltAreaM2 > -DL_BIG AND rMeltAreaM2 < DL_BIG)
   OR NOT (rBatchTpd > -DL_BIG AND rBatchTpd < DL_BIG)
   OR NOT (rLevelMm > -DL_BIG AND rLevelMm < DL_BIG)
   OR NOT (rLevelTargetMm > -DL_BIG AND rLevelTargetMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：面积为分母；拉引与投料不得为负；面积为 0 说明配置缺失
IF rMeltAreaM2 <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rPullTpd < 0.0) OR (rBatchTpd < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜三项指标
rMeltRate := rPullTpd / rMeltAreaM2;
rNetTpd := rBatchTpd - rPullTpd;
rLevelDevMm := rLevelMm - rLevelTargetMm;

// 段 5｜分级：熔化率超限优先（伤窑），其次液位偏差（伤板）
IF rMeltRate > DL_RATE_MAX THEN
    nLevel := 2;
ELSIF rMeltRate > DL_RATE_WARN THEN
    nLevel := 1;
END_IF;

rAbsDev := rLevelDevMm;
IF rAbsDev < 0.0 THEN
    rAbsDev := 0.0 - rAbsDev;
END_IF;
IF rAbsDev > DL_LVL_MAX THEN
    nLevel := 2;
ELSIF (rAbsDev > DL_LVL_WARN) AND (nLevel < 1) THEN
    nLevel := 1;
END_IF;

FC_DL_GlassFurnacePullBalanceCalc := rMeltRate;
END_FUNCTION
