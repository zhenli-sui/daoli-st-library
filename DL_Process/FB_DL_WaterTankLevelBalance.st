(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterTankLevelBalance
 * 类型 (Type)           : FB（进出水平衡与调蓄预测，跨周期无状态）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 清水池/调节池进出水平衡计算与调蓄时间预测：由进水、出水流量与
 *                         池体面积算出净流量、当前存量、以及「几小时满池 / 几小时抽空」。
 *                         调度员据此决定先开哪台送水泵、是否启动溢流预警，比只看液位
 *                         百分比提前一步。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50013《室外给水设计标准》清水池
 *                         调节容积章节与 CJJ 58 对水池水位运行管理的要求，以及连续性
 *                         方程 dV/dt = Qin - Qout 的工程应用；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         输出用 LREAL 小时数而非 TIME，避免各平台 TIME 上限差异，零方言。
 * 接口约定 (Contract)   : 净流量为 0 时「到满/到空」时间无定义，返回 -1（不是 0，0 会被
 *                         误读成「马上满」）。液位与池高单位须一致（m），面积须为有效
 *                         水面面积 m²；对变截面水池（锥底、斜壁）本块按当前水面面积近似，
 *                         误差大时须上层分段建模。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn      : BOOL  ｜ 使能；FALSE 时输出 0
// [IN   ] fLevel   : LREAL ｜ 当前液位 m
// [IN   ] fLevelMax : LREAL ｜ 池体设计最高液位 m（溢流堰标高）
// [IN   ] fArea    : LREAL ｜ 有效水面面积 m²
// [IN   ] fInflow  : LREAL ｜ 进水流量 m³/h
// [IN   ] fOutflow : LREAL ｜ 出水流量 m³/h（含送水泵与自用）
// [OUT  ] fNetFlow : LREAL ｜ 净流量 m³/h（正=涨，负=降）
// [OUT  ] fVolume  : LREAL ｜ 当前存量 m³
// [OUT  ] fHeadroom : LREAL ｜ 距满池剩余容积 m³
// [OUT  ] fHoursToFull : LREAL ｜ 按当前净流量到达满池所需小时；净流量≤0 时为 -1
// [OUT  ] fHoursToEmpty : LREAL ｜ 按当前净流量抽空所需小时；净流量≥0 时为 -1
// [OUT  ] bOverflowRisk : BOOL ｜ TRUE = 2 小时内将满池（可按需改判据）
// [OUT  ] bDryRisk : BOOL  ｜ TRUE = 2 小时内将抽空
// [OUT  ] bErr     : BOOL  ｜ TRUE = 几何参数非法（面积/池高 ≤0）
// 计算口径 / formula: V = level·area；net = Qin - Qout；
//   到满 h = (levelMax - level)·area / net（net>0）；到空 h = -level·area / net（net<0）
// 调用示例 / usage: fbBal(bEn := TRUE, fLevel := 3.2, fLevelMax := 5.0, fArea := 1200.0,
//   fInflow := 980.0, fOutflow := 1040.0);
//   IF fbBal.bOverflowRisk THEN bStartDrain := TRUE; END_IF;
// 扫描周期 / scan:  建议 1~5s 调用一次；流量计本身有阻尼，过高频刷新无意义
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterTankLevelBalance
VAR_INPUT
    bEn       : BOOL;
    fLevel    : LREAL;
    fLevelMax : LREAL;
    fArea     : LREAL;
    fInflow   : LREAL;
    fOutflow  : LREAL;
END_VAR
VAR_OUTPUT
    fNetFlow      : LREAL;
    fVolume       : LREAL;
    fHeadroom     : LREAL;
    fHoursToFull  : LREAL;
    fHoursToEmpty : LREAL;
    bOverflowRisk : BOOL;
    bDryRisk      : BOOL;
    bErr          : BOOL;
END_VAR
VAR
    fNet  : LREAL;
    fRoom : LREAL;
END_VAR

fNetFlow := 0.0;
fVolume := 0.0;
fHeadroom := 0.0;
fHoursToFull := -1.0;
fHoursToEmpty := -1.0;
bOverflowRisk := FALSE;
bDryRisk := FALSE;
bErr := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (fArea <= 0.0) OR (fLevelMax <= 0.0) THEN
    bErr := TRUE;
    RETURN;
END_IF;

fNet := fInflow - fOutflow;
fVolume := fLevel * fArea;
fRoom := (fLevelMax - fLevel) * fArea;
IF fRoom < 0.0 THEN
    fRoom := 0.0;                                (* 已超设计液位：剩余容积记 0 *)
END_IF;

fNetFlow := fNet;
fHeadroom := fRoom;

IF fNet > 0.000001 THEN
    fHoursToFull := fRoom / fNet;
    IF fHoursToFull <= 2.0 THEN
        bOverflowRisk := TRUE;
    END_IF;
ELSIF fNet < -0.000001 THEN
    fHoursToEmpty := fVolume / (-fNet);
    IF fHoursToEmpty <= 2.0 THEN
        bDryRisk := TRUE;
    END_IF;
ELSE
    ;                                            (* 平衡：两个预测时间保持 -1 *)
END_IF;

END_FUNCTION_BLOCK
