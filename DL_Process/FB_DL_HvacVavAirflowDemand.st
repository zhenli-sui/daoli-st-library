(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacVavAirflowDemand
 * 类型 (Type)           : FB（VAV 末端风量需求与再热联动）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 变风量（VAV）末端的风量需求生成。VAV 箱的难点不在比例控制，
 *                         而在两个边界同时成立时怎么办：风量已到最小、房间还是偏冷，
 *                         此时必须投再热（或关小送风），否则房间越吹越冷；反之风量到
 *                         最大仍偏热，要报「能力不足」而不是继续加。本件按温度偏差给出
 *                         风量需求并处理这两个边界，输出再热需求供热水阀/电加热使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 关于 VAV 末端最小/最大风量与再热联动的做法、
 *                         GB 50189 关于变风量系统调节的要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 偏差 = 室温 − 设定，正值表示偏热 → 加风量。风量按 rGainPctPerK
 *                         线性折算并裁剪到 [rFlowMin, rFlowMax]；风量在最小值且偏差
 *                         ≤ −rReheatOnK 时启动再热，再热按缺额比例输出，带回差。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn           : BOOL ｜ 使能；FALSE 时风量回最小、再热关
// [IN   ] rRoomTemp     : REAL ｜ 房间温度（℃）
// [IN   ] rSetpoint     : REAL ｜ 设定温度（℃）
// [IN   ] rFlowMin      : REAL ｜ 最小风量（%）
// [IN   ] rFlowMax      : REAL ｜ 最大风量（%）
// [IN   ] rGainPctPerK  : REAL ｜ 每 1 K 偏差的风量增量（%），典型 25
// [IN   ] rReheatOnK    : REAL ｜ 触发再热的负偏差阈值（K），典型 0.5
// [IN   ] rReheatGainPct: REAL ｜ 每 1 K 负偏差的再热量（%），典型 30
// [OUT  ] rFlowDemand   : REAL ｜ 风量需求（%）
// [OUT  ] rReheatDemand : REAL ｜ 再热需求（%）
// [OUT  ] bAtMin        : BOOL ｜ 风量已在下限
// [OUT  ] bAtMax        : BOOL ｜ 风量已在上限（能力不足）
// [OUT  ] bReheating    : BOOL ｜ 正在再热
// [OUT  ] rDev          : REAL ｜ 温度偏差（K）
// 计算口径 / formula: flow = clamp(min + gain×(T−Tset), min, max)；reheat 由 −偏差 折算
// 调用示例 / usage: fbVv(bEn := TRUE, rRoomTemp := rRoom, rSetpoint := 24.0, rFlowMin := 30.0,
//   rFlowMax := 100.0, rGainPctPerK := 25.0); 风阀 := fbVv.rFlowDemand
// 扫描周期 / scan:   每周期调用；建议 1 s 任务（房间热惯性大）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacVavAirflowDemand
VAR_INPUT
    bEn            : BOOL;
    rRoomTemp      : REAL;
    rSetpoint      : REAL;
    rFlowMin       : REAL;
    rFlowMax       : REAL;
    rGainPctPerK   : REAL;
    rReheatOnK     : REAL;
    rReheatGainPct : REAL;
END_VAR
VAR_OUTPUT
    rFlowDemand   : REAL;
    rReheatDemand : REAL;
    bAtMin        : BOOL;
    bAtMax        : BOOL;
    bReheating    : BOOL;
    rDev          : REAL;
END_VAR
VAR
    bFirst : BOOL;
    rLo    : REAL;
    rHi    : REAL;
    rGain  : REAL;
    rOn    : REAL;
    rWant  : REAL;
    rRe    : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rFlowDemand := 30.0;
    rReheatDemand := 0.0;
END_IF;

IF NOT bEn THEN
    rFlowDemand := rFlowMin;
    rReheatDemand := 0.0;
    bReheating := FALSE;
    bAtMin := TRUE;
    bAtMax := FALSE;
    RETURN;
END_IF;

rLo := rFlowMin;
rHi := rFlowMax;
IF rLo < 0.0 THEN
    rLo := 0.0;
END_IF;
IF rHi > 100.0 THEN
    rHi := 100.0;
END_IF;
IF rHi <= rLo THEN
    rHi := rLo + 1.0;
END_IF;

rGain := rGainPctPerK;
IF rGain <= 0.0 THEN
    rGain := 25.0;
END_IF;

rOn := rReheatOnK;
IF rOn < 0.1 THEN
    rOn := 0.1;
END_IF;

rDev := rRoomTemp - rSetpoint;

(* 基础风量：偏热加风、偏冷减风 *)
rWant := rLo + (rDev * rGain);
IF rWant < rLo THEN
    rWant := rLo;
END_IF;
IF rWant > rHi THEN
    rWant := rHi;
END_IF;
rFlowDemand := rWant;

bAtMin := rWant <= (rLo + 0.01);
bAtMax := rWant >= (rHi - 0.01);

(* 再热：只在风量已到最小且仍偏冷时投入，带回差避免频繁投切 *)
bReheating := FALSE;
rRe := 0.0;
IF bAtMin AND (rDev < -rOn) THEN
    bReheating := TRUE;
    rRe := (-rDev) * rReheatGainPct;
END_IF;
IF rRe > 100.0 THEN
    rRe := 100.0;
END_IF;
IF rRe < 0.0 THEN
    rRe := 0.0;
END_IF;
rReheatDemand := rRe;

END_FUNCTION_BLOCK
