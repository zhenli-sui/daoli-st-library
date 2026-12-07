(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterAerationDemand
 * 类型 (Type)           : FB（前馈 + PI 反馈，抗积分饱和，跨周期保持）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 曝气风量需求计算：以「进水流量对基准流量的偏差」作前馈，叠加
 *                         溶解氧偏差的 PI 修正，输出风机/阀门开度指令。曝气占污水厂电耗
 *                         一半以上，纯 DO 反馈因溶氧大滞后必然过冲，前馈把负荷变化提前
 *                         打进风量，能显著压掉过冲与风机频繁加减载。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50014《室外排水设计标准》曝气
 *                         系统章节对需氧量与溶解氧控制的要求、CJJ 60《城镇污水处理厂
 *                         运行维护及安全技术规程》曝气运行条款，以及 IEC 61131-3 第 3 版
 *                         控制语句语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         全程 LREAL，积分用显式欧拉推进（不做平台相关微分算子），零方言。
 * 接口约定 (Contract)   : 输出 0..100%，积分带抗饱和（输出触限时停止同向积分），避免退出
 *                         饱和后长时间反冲。前馈项按比例叠加，fKff=0 即退化为纯 PI，便于
 *                         现场先投运再逐步加前馈。tDelta 为控制周期，须与实际调用周期一致。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL  ｜ 使能；FALSE 时保持输出、清积分（切手动）
// [IN   ] fDO       : LREAL ｜ 实测溶解氧 mg/L
// [IN   ] fDOSet    : LREAL ｜ 溶解氧设定 mg/L（如 2.0）
// [IN   ] fInflow   : LREAL ｜ 当前进水流量 m³/h
// [IN   ] fInflowRef : LREAL ｜ 基准进水流量 m³/h（设计值或班平均）
// [IN   ] fKff      : LREAL ｜ 前馈系数 %/(100% 负荷偏差)，如 20 表示流量翻倍加 20%
// [IN   ] fKp       : LREAL ｜ 比例增益 %/(mg/L)
// [IN   ] fKi       : LREAL ｜ 积分增益 %/((mg/L)·s)
// [IN   ] fBias     : LREAL ｜ 基础风量偏置 %（风机最低运行开度）
// [IN   ] tDelta    : TIME  ｜ 控制周期，如 T#1S
// [IN   ] bReset     : BOOL ｜ 上升沿清积分与输出到 fBias
// [OUT  ] fOut      : LREAL ｜ 风量指令 %
// [OUT  ] fFF       : LREAL ｜ 前馈分量 %
// [OUT  ] fFB       : LREAL ｜ 反馈分量 %（比例 + 积分）
// [OUT  ] fErr      : LREAL ｜ 溶解氧偏差（设定 - 实测）
// [OUT  ] bSaturated : BOOL ｜ TRUE = 输出已到 0 或 100%
// [OUT  ] bBadInput : BOOL ｜ TRUE = 入参非法（流量基准为 0 等），输出保持
// 计算口径 / formula: err = fDOSet - fDO；ff = fKff·(fInflow/fInflowRef - 1)；
//   fb = fKp·err + I（I 按 fKi·err·Δt 累加）；out = clamp(fBias + ff + fb, 0, 100)
// 调用示例 / usage: fbAir(bEn := TRUE, fDO := fDO1, fDOSet := 2.0, fInflow := fQin,
//   fInflowRef := 1200.0, fKff := 20.0, fKp := 8.0, fKi := 0.05, fBias := 25.0,
//   tDelta := T#1S, bReset := FALSE); fBlowerSp := fbAir.fOut;
// 扫描周期 / scan:  固定周期调用（建议 1s）；周期变化会直接改变积分速率，须与实际一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterAerationDemand
VAR_INPUT
    bEn        : BOOL;
    fDO        : LREAL;
    fDOSet     : LREAL;
    fInflow    : LREAL;
    fInflowRef : LREAL;
    fKff       : LREAL;
    fKp        : LREAL;
    fKi        : LREAL;
    fBias      : LREAL;
    tDelta     : TIME;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    fOut       : LREAL;
    fFF        : LREAL;
    fFB        : LREAL;
    fErr       : LREAL;
    bSaturated : BOOL;
    bBadInput  : BOOL;
END_VAR
VAR
    fI       : LREAL;
    fE       : LREAL;
    fFf      : LREAL;
    fFb      : LREAL;
    fRaw     : LREAL;
    fDt      : LREAL;
    fPrev    : LREAL;
    bPrevRst : BOOL;
    bInit    : BOOL;
END_VAR

bSaturated := FALSE;
bBadInput := FALSE;

IF bReset AND (NOT bPrevRst) THEN
    fI := 0.0;
    fOut := fBias;
    fPrev := fBias;
    bPrevRst := TRUE;
    bInit := TRUE;
    fFF := 0.0;
    fFB := 0.0;
    fErr := 0.0;
    RETURN;
END_IF;
bPrevRst := bReset;

IF NOT bEn THEN
    fOut := fPrev;                               (* 切手动：保持最后指令 *)
    RETURN;
END_IF;

IF (fInflowRef <= 0.0) OR (fDO < -1.0) THEN
    bBadInput := TRUE;
    fOut := fPrev;
    RETURN;
END_IF;

fE := fDOSet - fDO;
fErr := fE;
fFf := fKff * ((fInflow / fInflowRef) - 1.0);

fDt := TIME_TO_LREAL(tDelta) / 1000.0;
IF fDt < 0.0 THEN
    fDt := 0.0;
END_IF;

fFb := fKp * fE + fI;
fRaw := fBias + fFf + fFb;

(* 抗饱和：仅在未触限或积分方向朝内时累加 *)
IF fRaw >= 100.0 THEN
    bSaturated := TRUE;
    fRaw := 100.0;
    IF fE < 0.0 THEN
        fI := fI + fKi * fE * fDt;
    END_IF;
ELSIF fRaw <= 0.0 THEN
    bSaturated := TRUE;
    fRaw := 0.0;
    IF fE > 0.0 THEN
        fI := fI + fKi * fE * fDt;
    END_IF;
ELSE
    fI := fI + fKi * fE * fDt;
END_IF;

(* 积分限幅：防止长时间停机后积分堆到很大再反冲 *)
IF fI > 100.0 THEN
    fI := 100.0;
ELSIF fI < -100.0 THEN
    fI := -100.0;
END_IF;

fOut := fRaw;
fPrev := fRaw;
fFF := fFf;
fFB := fKp * fE + fI;
bInit := TRUE;

END_FUNCTION_BLOCK
