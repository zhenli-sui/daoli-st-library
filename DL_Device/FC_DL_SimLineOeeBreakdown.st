(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLineOeeBreakdown
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（OEE 分解）
 * 功能 (Function)       : OEE 三因子分解。可用率 =（计划时间−停机）/计划时间；性能 =
 *                         理论产出/（运行时间/节拍）；质量 = 良品/总产出。三因子相乘
 *                         得 OEE。必须分开报：只看 OEE 总值无法定位改善方向，而三因子
 *                         分别对应维护、工艺节拍、质量三条完全不同的战线。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI E79 与 Nakajima OEE 三因子
 *                         定义；时间基准与除零处理为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 时间 min，节拍 s，件数为整数；比率以百分数输出。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPlannedMin : REAL ｜ 计划生产时间 min
// [IN   ] rDownMin    : REAL ｜ 停机时间 min（故障+换型，不含计划停机）
// [IN   ] rIdealCtS   : REAL ｜ 理论节拍 s
// [IN   ] nTotal      : INT  ｜ 总产出 件
// [IN   ] nGood       : INT  ｜ 良品 件
// [OUT  ] rAvailPct   : REAL ｜ 可用率 %
// [OUT  ] rPerfPct    : REAL ｜ 性能率 %
// [OUT  ] rQualPct    : REAL ｜ 质量率 %
// [OUT  ] rOeePct     : REAL ｜ OEE %
// [OUT  ] nWorst      : INT  ｜ 最弱因子 1 可用 2 性能 3 质量 0 均衡
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] OEE        : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: A=(计划−停机)/计划；P=(总产出·节拍/60)/(计划−停机)；Q=良品/总产出
// 调用示例 / usage:
//   rO := FC_DL_SimLineOeeBreakdown(rPlannedMin := 480.0, rDownMin := 52.0, rIdealCtS := 42.0,
//           nTotal := 560, nGood := 542,
//           rAvailPct => rA, rPerfPct => rP, rQualPct => rQ, rOeePct => rO,
//           nWorst => nW, bBad => bB);
// 扫描周期 / 1 min 周期（班次级累计，按班结算）
// 运行环境 / env:   IEC 61131-3 标准 ST；计划停机须已从计划时间中扣除，否则 A 偏低
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimLineOeeBreakdown : REAL
VAR_INPUT
    rPlannedMin : REAL;   // 计划时间 [min] / Planned time [min]
    rDownMin    : REAL;   // 停机 [min] / Downtime [min]
    rIdealCtS   : REAL;   // 理论节拍 [s] / Ideal cycle time [s]
    nTotal      : INT;    // 总产出 [件] / Total output [-]
    nGood       : INT;    // 良品 [件] / Good output [-]
END_VAR
VAR_OUTPUT
    rAvailPct   : REAL;   // 可用率 [%] / Availability [%]
    rPerfPct    : REAL;   // 性能率 [%] / Performance [%]
    rQualPct    : REAL;   // 质量率 [%] / Quality [%]
    rOeePct     : REAL;   // OEE [%] / OEE [%]
    nWorst      : INT;    // 最弱因子 [-] / Weakest factor [-]
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rRunMin     : REAL;   // 运行时间 [min] / Run time [min]
    rTheoryMin  : REAL;   // 理论耗时 [min] / Theoretical run time [min]
    rTotalR     : REAL;   // 总产出实数化 / Total as real
    rGoodR      : REAL;   // 良品实数化 / Good as real
    rMinFactor  : REAL;   // 最小因子 [%] / Min factor [%]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;
    DL_EPS : REAL := 1.0E-6;
END_VAR

// 段 1｜预置
FC_DL_SimLineOeeBreakdown := -1.0;
rAvailPct := 0.0;
rPerfPct := 0.0;
rQualPct := 0.0;
rOeePct := 0.0;
nWorst := 0;
bBad := FALSE;
rRunMin := 0.0;
rTheoryMin := 0.0;
rTotalR := 0.0;
rGoodR := 0.0;
rMinFactor := 1.0E12;

// 段 2｜非有限拦截
IF NOT (rPlannedMin > -DL_BIG AND rPlannedMin < DL_BIG)
   OR NOT (rDownMin > -DL_BIG AND rDownMin < DL_BIG)
   OR NOT (rIdealCtS > -DL_BIG AND rIdealCtS < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：计划时间与节拍为正；停机非负且不得大于计划时间；件数域
IF rPlannedMin <= DL_EPS OR rIdealCtS <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDownMin < 0.0 OR rDownMin >= rPlannedMin THEN
    bBad := TRUE;   // 停机占满或超过计划时间：无运行窗口，性能率无定义
    RETURN;
END_IF;
IF nTotal <= 0 OR nGood < 0 OR nGood > nTotal THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜三因子
rRunMin := rPlannedMin - rDownMin;
rAvailPct := (rRunMin / rPlannedMin) * 100.0;
rTotalR := INT_TO_REAL(nTotal);
rGoodR := INT_TO_REAL(nGood);
rTheoryMin := (rTotalR * rIdealCtS) / 60.0;
rPerfPct := (rTheoryMin / rRunMin) * 100.0;
rQualPct := (rGoodR / rTotalR) * 100.0;

// 段 5｜OEE 与最弱因子（乘后除以万，避免三次除法的舍入累积）
rOeePct := (rAvailPct * rPerfPct * rQualPct) / 10000.0;
IF NOT (rOeePct > -DL_BIG AND rOeePct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
nWorst := 1;
rMinFactor := rAvailPct;
IF rPerfPct < rMinFactor THEN
    nWorst := 2;
    rMinFactor := rPerfPct;
END_IF;
IF rQualPct < rMinFactor THEN
    nWorst := 3;
    rMinFactor := rQualPct;
END_IF;
IF rMinFactor >= 85.0 THEN
    nWorst := 0;   // 三因子均 ≥85% 视为均衡，不指方向
END_IF;

FC_DL_SimLineOeeBreakdown := rOeePct;
END_FUNCTION
