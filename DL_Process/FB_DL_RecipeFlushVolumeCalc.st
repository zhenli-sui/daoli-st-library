(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RecipeFlushVolumeCalc
 * 类型 (Type)           : FB（食品饮料：配方切换冲洗量与时间核算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料换产
 * 功能 (Function)       : 换配方时"冲多少水"不能凭手感：冲少了上一批的残留混进
 *                         新品（过敏原、色素、香精最典型），冲多了是纯水耗与产能
 *                         损失。本件按"管路死体积 × 倍数"核算，倍数随过敏原等级
 *                         阶跃（同族 1.5 倍、含过敏原 3 倍、强致敏 5 倍），并把
 *                         过滤器与换热器的滞留体积单独计入——现场最常见的错误是
 *                         只按管道长度算，忘掉板换里那几十升。输出所需体积、
 *                         冲洗时间，以及"本班剩余时间是否够冲完"的可行性判断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据食品生产线换产冲洗
 *                         （changeover flush）死体积倍数法与过敏原交叉接触
 *                         控制要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 体积单位 L，流量 L/min，时间 min。nAllergenClass 超出
 *                         1..3 时按 3 处理（宁可多冲）。bFeasible 依赖调用方
 *                         给出的 nAvailableMin，未给出时视为不可行。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable        : BOOL ｜ 使能计算
// [IN   ] rPipeVolL      : REAL ｜ 管路容积（L，含阀组）
// [IN   ] rHxVolL        : REAL ｜ 换热器/过滤器滞留容积（L）
// [IN   ] nAllergenClass : INT  ｜ 过敏原等级 1/2/3
// [IN   ] rFlowLpm       : REAL ｜ 冲洗流量（L/min）
// [IN   ] nAvailableMin  : INT  ｜ 本班剩余可用时间（min，0 表示未知）
// [OUT  ] rDeadVolL     : REAL ｜ 总死体积（L）
// [OUT  ] rMultiplier   : REAL ｜ 采用倍数
// [OUT  ] rFlushVolL    : REAL ｜ 所需冲洗体积（L）
// [OUT  ] rFlushTimeMin : REAL ｜ 所需冲洗时间（min）
// [OUT  ] bFeasible     : BOOL ｜ 时间够用
// [OUT  ] rShortfallMin : REAL ｜ 时间缺口（min，正为不足）
// 调用示例 / usage:
//   fbFl(bEnable := TRUE, rPipeVolL := 42.0, rHxVolL := 18.0,
//        nAllergenClass := 2, rFlowLpm := 300.0, nAvailableMin := 25);
//   rNeedL := fbFl.rFlushVolL;
// 扫描周期 / scan:   换产开始时调用一次；参数变化后需重新调用（无内部状态）
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_RecipeFlushVolumeCalc
VAR_INPUT
    bEnable        : BOOL;
    rPipeVolL      : REAL;
    rHxVolL        : REAL;
    nAllergenClass : INT := 1;
    rFlowLpm       : REAL := 300.0;
    nAvailableMin  : INT := 0;
END_VAR
VAR_OUTPUT
    rDeadVolL     : REAL;
    rMultiplier   : REAL;
    rFlushVolL    : REAL;
    rFlushTimeMin : REAL;
    bFeasible     : BOOL;
    rShortfallMin : REAL;
END_VAR
VAR
    nCls : INT;
END_VAR

rDeadVolL := 0.0;
rMultiplier := 1.5;
rFlushVolL := 0.0;
rFlushTimeMin := 0.0;
bFeasible := FALSE;
rShortfallMin := 0.0;

IF NOT bEnable THEN
    RETURN;
END_IF

// 等级越界按最严处理：少冲的代价是召回，多冲的代价只是水
nCls := nAllergenClass;
IF nCls < 1 THEN
    nCls := 1;
ELSIF nCls > 3 THEN
    nCls := 3;
END_IF
CASE nCls OF
1:
    rMultiplier := 1.5;
2:
    rMultiplier := 3.0;
3:
    rMultiplier := 5.0;
ELSE
    rMultiplier := 5.0;
END_CASE

rDeadVolL := rPipeVolL + rHxVolL;
IF rDeadVolL < 0.0 THEN
    rDeadVolL := 0.0;
END_IF

rFlushVolL := rDeadVolL * rMultiplier;

IF rFlowLpm > 0.0 THEN
    rFlushTimeMin := rFlushVolL / rFlowLpm;
END_IF

IF nAvailableMin > 0 THEN
    rShortfallMin := rFlushTimeMin - INT_TO_REAL(nAvailableMin);
    bFeasible := rShortfallMin <= 0.0;
    IF rShortfallMin < 0.0 THEN
        rShortfallMin := 0.0;
    END_IF
ELSE
    bFeasible := FALSE;                        // 时间未知，不下"可行"结论
END_IF

END_FUNCTION_BLOCK
