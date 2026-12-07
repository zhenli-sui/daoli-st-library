(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagTestIntervalOpt
 * 类型 (Type)           : FB（周期计算 · 慢环）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   诊断测试间隔优化：在"测得太勤费钱"和"测得太稀测不出来"之间给一个可解释的间隔。
 *     输入：要求的安全可用性 PFDavg 目标、单次测试造成的过程风险 rTest、
 *           未检出故障的平均停留时间上限（检测延迟要求）。
 *     输出：建议测试间隔秒数 tInt、按该间隔得到的 PFDavg 估计、是否可接受。
 *   基本关系（IEC 61508-6 简化式）：PFDavg ≈ λDU × TI / 2。
 *   由此 TI ≤ 2 × PFDavg_target / λDU。再叠加检测延迟上限 TI ≤ 2 × tDetMax。
 *   两式取**小**者，最后按现场可执行性向上取整到分钟。
 *   λDU 由调用方按每小时失效率传入（FIT 换算在外部完成，本件不做单位换算，
 *   避免"每 10^9 小时"与"每小时"混用这一常见事故）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-6:2010 附录 B
 *                         （PFDavg 与 proof test interval 关系式）、IEC 61511-1 第 11.9 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；REAL/DINT
 * 接口约定 (Contract)   : 每 10 s 或按需调用一次（慢环）；不做持久化，参数由配方/组态传入。
 *                         λDU 与 PFD 目标为 0 或负值时返回 bValid=FALSE，不出建议值。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rLamDuHr   : REAL｜ 未检出危险失效率 λDU（每小时，>0）
// [IN ] rPfdTarget : REAL｜ PFDavg 目标（1E-5 .. 1E-1）
// [IN ] rTestRisk  : REAL｜ 单次测试引入的过程风险 0..1（>0.05 时应提示改用部分行程测试）
// [IN ] nDetMaxSec : DINT｜ 允许的检测延迟上限（秒，>0）
// [IN ] bCalc      : BOOL｜ 上升沿触发一次计算
// [OUT] dIntSec    : DINT｜ 建议测试间隔（秒，已取整到分钟）
// [OUT] rPfdActual : REAL｜ 按建议间隔估算的 PFDavg
// [OUT] bAccept    : BOOL｜ 估算值 ≤ 目标
// [OUT] bValid     : BOOL｜ 输入合法
// [OUT] bRiskHigh  : BOOL｜ 单次测试风险 >5%，建议改部分行程测试
// 计算口径 / formula: TI = min(2*PFD/λDU, 2*tDetMax) 小时→秒；PFD ≈ λDU*TI/2
// 调用示例 / usage:
//   fbOpt(rLamDuHr := 2.0E-6, rPfdTarget := 1.0E-3, rTestRisk := 0.01,
//         nDetMaxSec := 86400, bCalc := bGo);
//   dTI := fbOpt.dIntSec;   // 2*1e-3/2e-6 = 1000 h → 3.6e6 s；检测延迟 2*86400=172800 s 更小 → 取后者
// 扫描周期 / scan:  慢环，10 s 或组态变更时调用；内部无 TON，纯计算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；REAL 精度足够
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagTestIntervalOpt
VAR_INPUT
    rLamDuHr   : REAL;
    rPfdTarget : REAL;
    rTestRisk  : REAL;
    nDetMaxSec : DINT;
    bCalc      : BOOL;
END_VAR
VAR_OUTPUT
    dIntSec    : DINT;
    rPfdActual : REAL;
    bAccept    : BOOL;
    bValid     : BOOL;
    bRiskHigh  : BOOL;
END_VAR
VAR
    bPrev    : BOOL;
    rTiPfdHr : REAL;   // 由 PFD 目标反算的间隔（小时）
    rTiDetHr : REAL;   // 由检测延迟反算的间隔（小时）
    rTiHr    : REAL;
    rTiSec   : REAL;
    dMin     : DINT;
END_VAR

bRiskHigh := rTestRisk > 0.05;

// 段 1｜上升沿触发（慢环计算，不必每周期跑）
IF NOT (bCalc AND NOT bPrev) THEN
    bPrev := bCalc;
    RETURN;
END_IF;
bPrev := bCalc;

bValid := FALSE; bAccept := FALSE;

// 段 2｜输入校验：λDU 与目标必须为正；目标量级给一个合理窗（1e-6..1e-1）
IF rLamDuHr <= 0.0 THEN
    RETURN;
END_IF;
IF (rPfdTarget <= 0.0) OR (rPfdTarget > 0.1) THEN
    RETURN;
END_IF;
IF nDetMaxSec <= 0 THEN
    RETURN;
END_IF;
bValid := TRUE;

// 段 3｜两路反算
rTiPfdHr := (2.0 * rPfdTarget) / rLamDuHr;

rTiDetHr := DINT_TO_REAL(nDetMaxSec) / 3600.0;
rTiDetHr := 2.0 * rTiDetHr;

// 段 4｜取小者（安全约束优先，任一更严的都必须满足）
IF rTiPfdHr < rTiDetHr THEN
    rTiHr := rTiPfdHr;
ELSE
    rTiHr := rTiDetHr;
END_IF;

// 段 5｜向下取整到分钟（测试只能提前不能拖后，故向下取整更保守）
rTiSec := rTiHr * 3600.0;
dMin := REAL_TO_DINT(rTiSec / 60.0);
IF dMin < 1 THEN
    dMin := 1;                        // 至少 1 分钟，避免 0 间隔导致连续测试
END_IF;
dIntSec := dMin * 60;

// 段 6｜按最终间隔回算 PFDavg（用最终值，不用中间值，保证报告数与建议一致）
rPfdActual := rLamDuHr * (DINT_TO_REAL(dIntSec) / 3600.0) / 2.0;
bAccept := rPfdActual <= rPfdTarget;

END_FUNCTION_BLOCK
