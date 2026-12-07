(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimImpulseLineLag
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·过程测量非理想性
 * 功能 (Function)       :
 *   模拟引压管的"纯滞后 + 一阶惯性"复合动态，这是压力/差压测量最典型的失真源。
 *   物理成因：引压管内的介质可压缩、有摩擦，压力波传播需要时间（纯滞后），
 *   管内体积与变送器腔体构成 RC 环节（一阶惯性）。二者叠加后，
 *   阶跃响应会出现"先等一段、再缓慢爬"的形状。
 *   为什么这对控制重要：引压管滞后常在 0.5~5 s，而压力环周期可能是 100 ms。
 *   用理想测量调出来的压力 PID，比例增益会偏大；接上真实滞后后必然振荡。
 *   更隐蔽的是"滞后 + 一阶"与"纯一阶"在频域上差异明显：前者相位滞后在中频段
 *   几乎恒定，后者随频率持续增加。用本件可以造出两种响应对比，验证辨识算法。
 *   实现：纯滞后用定长环形缓冲（容量 64，按 dt 折算拍数），一阶用指数近似
 *   （α = dt/(τ+dt)，避免 EXP 的平台差异）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据引压管动态特性
 *                         （纯滞后 + RC 惯性）与一阶离散化 α = Δt/(τ+Δt)
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；固定 64 拍缓冲，滞后超过 64 拍时钳位并置 bClamp
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable   : BOOL｜ FALSE 时直通
// [IN ] fTrue     : REAL ｜ 真实压力（kPa 或 bar，单位无关）
// [IN ] fDelaySec : REAL ｜ 纯滞后 s（0..30）
// [IN ] fTauSec   : REAL ｜ 一阶时间常数 s（0..30）
// [IN ] fDtMs     : REAL ｜ 调用间隔 ms
// [OUT] fOut      : REAL ｜ 仿真测量值
// [OUT] fDelayed  : REAL ｜ 纯滞后后的中间值（便于分解观测）
// [OUT] bClamp    : BOOL｜ 滞后拍数超过缓冲容量，已截断
// [OUT] nTaps     : INT ｜ 实际使用的滞后拍数
// [OUT] bSteady   : BOOL｜ 输出与真实值差 <0.1% 满量程（近似稳态）
// 计算口径 / formula: nTaps = min(64, round(fDelaySec×1000/fDtMs))；
//                     fOut += α×(fDelayed − fOut)，α = dt/(τ+dt)
// 调用示例 / usage:
//   fbP(bEnable := TRUE, fTrue := fP, fDelaySec := 2.0, fTauSec := 1.5, fDtMs := 100.0,
//       fOut => fPm, fDelayed => fPd, bClamp => bC, nTaps => nT, bSteady => bSt);
//   // 100 ms 周期、2 s 滞后 → 20 拍缓冲；τ=1.5 s → α=0.0625，约 4τ 后稳定
// 扫描周期 / scan:  与任务同周期（建议 100 ms，与引压管时间尺度匹配）；有状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimImpulseLineLag
VAR_INPUT
    bEnable   : BOOL;
    fTrue     : REAL;
    fDelaySec : REAL;
    fTauSec   : REAL;
    fDtMs     : REAL;
END_VAR
VAR_OUTPUT
    fOut     : REAL;
    fDelayed : REAL;
    bClamp   : BOOL;
    nTaps    : INT;
    bSteady  : BOOL;
END_VAR
VAR
    aBuf   : ARRAY[0..63] OF REAL;
    nHead  : INT;
    nTapsI : INT;
    i      : INT;
    fAlpha : REAL;
    fDtS   : REAL;
    bInit  : BOOL;
    fDiff  : REAL;
    fRef   : REAL;
END_VAR

IF NOT bInit THEN
    FOR i := 0 TO 63 DO
        aBuf[i] := 0.0;
    END_FOR;
    nHead := 0;
    fOut := fTrue;
    fDelayed := fTrue;
    bInit := TRUE;
END_IF;

// 段 1｜直通
IF NOT bEnable THEN
    fOut := fTrue;
    fDelayed := fTrue;
    bClamp := FALSE;
    nTaps := 0;
    bSteady := TRUE;
    RETURN;
END_IF;

// 段 2｜拍数折算：dt 必须为正，否则按 100 ms 兜底（时间轴不能失真）
fDtS := fDtMs / 1000.0;
IF fDtS <= 0.0001 THEN
    fDtS := 0.1;
END_IF;
nTapsI := REAL_TO_INT((fDelaySec * 1000.0) / fDtMs + 0.5);
bClamp := FALSE;
IF nTapsI < 0 THEN
    nTapsI := 0;
END_IF;
IF nTapsI > 63 THEN
    nTapsI := 63;
    bClamp := TRUE;                    // 缓冲容量上限，超出部分不再模拟
END_IF;
nTaps := nTapsI;

// 段 3｜环形写：先写当前真实值，再从 nTaps 拍前读取
aBuf[nHead] := fTrue;
i := nHead - nTapsI;
IF i < 0 THEN
    i := i + 64;
END_IF;
fDelayed := aBuf[i];
nHead := nHead + 1;
IF nHead > 63 THEN
    nHead := 0;
END_IF;

// 段 4｜一阶惯性：α = dt/(τ+dt)；τ=0 时直通（避免除零也避免"无惯性却变慢"）
IF fTauSec > 0.001 THEN
    fAlpha := fDtS / (fTauSec + fDtS);
    fOut := fOut + fAlpha * (fDelayed - fOut);
ELSE
    fOut := fDelayed;
END_IF;

// 段 5｜稳态判定：以真实值为参考的相对差 0.1%
fRef := fTrue;
IF (fRef < 0.0) THEN
    fRef := 0.0 - fRef;
END_IF;
IF fRef < 1.0 THEN
    fRef := 1.0;                       // 近零压力时避免相对误差爆炸
END_IF;
fDiff := fOut - fTrue;
IF fDiff < 0.0 THEN
    fDiff := 0.0 - fDiff;
END_IF;
bSteady := (fDiff / fRef) < 0.001;
END_FUNCTION_BLOCK
