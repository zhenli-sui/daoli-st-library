(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FaultRuntimeAccum
 * 类型 (Type)           : FB（时间累加，跨周期保持）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 故障态运行时长累计：分别累计「设备运行总时长」与「带故障运行时
 *                         长」，并给出故障运行占比与故障次数。用于可靠性评估（MTBF 分母）、
 *                         保修争议判定、「这台泵带病跑了多久」这类现场必答问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60050-191（可靠性与维修性术语）
 *                         中 MTBF/MTTR 与运行小时（operating hours）定义、SEMI E10 设备
 *                         状态时长分类惯例，以及 IEC 61131-3 第 3 版 TIME 运算语义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         不使用平台取时 API，扫描增量由调用方以 tDelta 传入，跨平台一致。
 * 接口约定 (Contract)   : tDelta 必须是「本块调用周期」的真实增量（如任务周期常数），
 *                         传错会让累计值系统性偏大或偏小；本块不做周期测量（避免与任务
 *                         周期配置重复记账）。bFault 只在 bRun=TRUE 时计入故障时长，
 *                         停机时的故障不计（停机已由「未运行」体现）。有符号溢出由平台
 *                         TIME(32 位 ms, 约 49.7 天) 决定，长时间累计须定期转存到 DINT 秒。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn      : BOOL ｜ 使能；FALSE 时停止累计（不清零）
// [IN   ] bRun     : BOOL ｜ 设备运行状态（主接触器反馈/运行字 bit，非指令）
// [IN   ] bFault   : BOOL ｜ 故障状态（已确认的故障位，非瞬时抖动）
// [IN   ] tDelta   : TIME ｜ 本次调用对应的时长增量，通常等于任务周期（如 T#20MS）
// [OUT  ] tRunTotal   : TIME  ｜ 累计运行时长
// [OUT  ] tFaultRun   : TIME  ｜ 累计「带故障运行」时长
// [OUT  ] fFaultRatio : LREAL ｜ 故障运行占比 %，运行时长为 0 时为 0
// [OUT  ] nEpisodes   : INT   ｜ 故障次数（bFault 上升沿计数）
// 判定口径 / rule: bRun=TRUE 才累加 tRunTotal；bRun 且 bFault 才累加 tFaultRun；
//   nEpisodes 在 bFault 上升沿 +1（与是否运行无关，故障本身发生了就要记）
// 调用示例 / usage: fbAcc(bEn := TRUE, bRun := bPumpRunning, bFault := bPumpFault,
//   tDelta := T#20MS); IF fbAcc.fFaultRatio > 5.0 THEN bNeedService := TRUE; END_IF;
// 扫描周期 / scan:  必须每扫描调用一次，且 tDelta 与实际调用周期一致；勿放在条件分支内
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FaultRuntimeAccum
VAR_INPUT
    bEn    : BOOL;
    bRun   : BOOL;
    bFault : BOOL;
    tDelta : TIME;
END_VAR
VAR_OUTPUT
    tRunTotal   : TIME;
    tFaultRun   : TIME;
    fFaultRatio : LREAL;
    nEpisodes   : INT;
END_VAR
VAR
    bPrevFault : BOOL;
    tRun       : TIME;
    tFlt       : TIME;
    nEpi       : INT;
    fRunMs     : LREAL;
    fFltMs     : LREAL;
END_VAR

IF NOT bEn THEN
    bPrevFault := bFault;
    tRunTotal := tRun;
    tFaultRun := tFlt;
    nEpisodes := nEpi;
    IF tRun > T#0S THEN
        fFaultRatio := (TIME_TO_LREAL(tFlt) / TIME_TO_LREAL(tRun)) * 100.0;
    ELSE
        fFaultRatio := 0.0;
    END_IF;
    RETURN;
END_IF;

IF bFault AND (NOT bPrevFault) THEN
    nEpi := nEpi + 1;
END_IF;
bPrevFault := bFault;

IF tDelta > T#0S THEN
    IF bRun THEN
        tRun := tRun + tDelta;
        IF bFault THEN
            tFlt := tFlt + tDelta;
        END_IF;
    END_IF;
END_IF;

tRunTotal := tRun;
tFaultRun := tFlt;
nEpisodes := nEpi;

fRunMs := TIME_TO_LREAL(tRun);
fFltMs := TIME_TO_LREAL(tFlt);
IF fRunMs > 0.0 THEN
    fFaultRatio := (fFltMs / fRunMs) * 100.0;
ELSE
    fFaultRatio := 0.0;
END_IF;

END_FUNCTION_BLOCK
