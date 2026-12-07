(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimAdcQuantNoise
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·传感器非理想性
 * 功能 (Function)       :
 *   模拟模拟量输入通道的量化台阶与随机噪声，用于在离线环境验证"控制算法对
 *   分辨率与噪声的鲁棒性"，而不必真接一块 12 位模块。
 *   模型：真实值 → 归一化 → 按位数取整（四舍五入，模拟 ADC 的量化）→ 加噪声
 *        lsb = 满量程 / 2^nBits；量化误差最大 ±0.5 lsb；
 *        噪声用 Lehmer 线性同余（种子 65537 模、乘子 75），幅值按 lsb 的倍数给。
 *   为什么噪声要可配而不用"固定 1 lsb"：现场噪声常是量化台阶的 3~10 倍
 *   （开关电源、变频器干扰），按 1 lsb 仿真会让滤波器看起来"效果很好"，
 *   一上现场就抖。bEnable=FALSE 时直通真实值，便于 A/B 对比。
 *   确定性伪随机（不用系统随机）是为了同一组参数可复现，测试报告才有意义。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 数值类型语义、
 *                         ADC 量化误差理论（±0.5 LSB）与 Lehmer 同余发生器
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/DINT/BOOL
 * 接口约定 (Contract)   : 周期调用；nBits 只支持 8/10/12/14/16（其余按 12 位处理并置 bBitsFallback）
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable    : BOOL｜ FALSE 时直通
// [IN ] fTrue      : REAL ｜ 真实工程量（须在 0..fFsv 内）
// [IN ] fFsv       : REAL ｜ 满量程（如 10.0 V 或 100.0 ℃）
// [IN ] nBits      : INT ｜ 有效位数 8/10/12/14/16
// [IN ] fNoiseLsb  : REAL ｜ 噪声幅值（以 LSB 为单位，0..20，典型 2.0）
// [IN ] fDtMs      : REAL ｜ 调用间隔 ms（用于噪声刷新节拍，可给 0 表示每周期刷新）
// [OUT] fOut       : REAL ｜ 仿真输出工程量
// [OUT] fLsb       : REAL ｜ 当前量化台阶
// [OUT] fQuantErr  : REAL ｜ 本次量化误差（fOut 去掉噪声后 − fTrue，便于验证模型）
// [OUT] bBitsFallback : BOOL｜ 位数不在支持集，已按 12 位处理
// [OUT] bSaturated : BOOL｜ 输入超出满量程被钳位
// 计算口径 / formula: nSteps=2^nBits；fQ=round(fTrue/fFsv×nSteps)×fLsb；
//                     噪声 = (u−0.5)×2×fNoiseLsb×fLsb，u 为 (0,1) 均匀
// 调用示例 / usage:
//   fbAdc(bEnable := TRUE, fTrue := fPress, fFsv := 100.0, nBits := 12,
//         fNoiseLsb := 3.0, fDtMs := 100.0, fOut => fP, fLsb => fL, fQuantErr => fQe);
//   // 12 位 / 100 满量程 → LSB 0.0244，噪声 ±3 LSB ≈ ±0.073
// 扫描周期 / scan:  与控制器任务同周期调用（建议 100 ms）；有状态，单实例单通道
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimAdcQuantNoise
VAR_INPUT
    bEnable   : BOOL;
    fTrue     : REAL;
    fFsv      : REAL;
    nBits     : INT;
    fNoiseLsb : REAL;
    fDtMs     : REAL;
END_VAR
VAR_OUTPUT
    fOut       : REAL;
    fLsb       : REAL;
    fQuantErr  : REAL;
    bBitsFallback : BOOL;
    bSaturated : BOOL;
END_VAR
VAR
    nSteps   : DINT;
    nSeed    : DINT;
    fNrm     : REAL;
    fQ       : REAL;
    fU       : REAL;
    fNoise   : REAL;
    fAcc     : REAL;
    bInit    : BOOL;
    bRefresh : BOOL;
END_VAR

// 段 1｜初始化种子（固定值，保证可复现）
IF NOT bInit THEN
    nSeed := 12345;
    fAcc := 0.0;
    bInit := TRUE;
END_IF;

// 段 2｜位数映射与满量程防线
bBitsFallback := FALSE;
CASE nBits OF
    8:  nSteps := 256;
    10: nSteps := 1024;
    12: nSteps := 4096;
    14: nSteps := 16384;
    16: nSteps := 65536;
ELSE
    nSteps := 4096;
    bBitsFallback := TRUE;
END_CASE;

IF fFsv <= 0.0 THEN
    fFsv := 1.0;
    bBitsFallback := TRUE;
END_IF;
fLsb := fFsv / DINT_TO_REAL(nSteps);

// 段 3｜噪声刷新节拍：fDtMs=0 表示每周期刷新；否则按累积时间节流
bRefresh := TRUE;
IF fDtMs > 0.5 THEN
    fAcc := fAcc + fDtMs;
    IF fAcc >= fDtMs THEN
        fAcc := 0.0;
        bRefresh := TRUE;
    ELSE
        bRefresh := FALSE;
    END_IF;
END_IF;

IF bRefresh THEN
    // Lehmer：乘子 75、模 65537，中间积 < 5e6，DINT 不溢出
    nSeed := (nSeed * 75 + 74) MOD 65537;
    IF nSeed <= 0 THEN
        nSeed := 1;
    END_IF;
END_IF;
fU := DINT_TO_REAL(nSeed) / 65537.0;

// 段 4｜直通或量化
IF NOT bEnable THEN
    fOut := fTrue;
    fQuantErr := 0.0;
    bSaturated := FALSE;
    RETURN;
END_IF;

fNrm := fTrue / fFsv;
bSaturated := FALSE;
IF fNrm < 0.0 THEN
    fNrm := 0.0;
    bSaturated := TRUE;
END_IF;
IF fNrm > 1.0 THEN
    fNrm := 1.0;
    bSaturated := TRUE;
END_IF;

// 四舍五入：+0.5 后取整，避免截断带来的 −0.5 LSB 系统性偏置
fQ := DINT_TO_REAL(REAL_TO_DINT(fNrm * DINT_TO_REAL(nSteps) + 0.5)) * fLsb;
fQuantErr := fQ - fTrue;

// 段 5｜噪声：均匀分布，幅值 ±fNoiseLsb
fNoise := (fU - 0.5) * 2.0 * fNoiseLsb * fLsb;
fOut := fQ + fNoise;
END_FUNCTION_BLOCK
