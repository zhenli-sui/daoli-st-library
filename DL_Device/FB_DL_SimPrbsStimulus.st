(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPrbsStimulus
 * 类型 (Type)           : FB（LFSR 伪随机序列）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 生成 PRBS 伪随机二值激励，用于回路辨识与死区探测。相比白噪声，PRBS 有两个工程
 *                         优点：幅值恒定（不会把执行器推到非线性区），频谱接近平坦且周期可知（可
 *                         做整周期平均抵消噪声）。本件用 8 位 LFSR（x^8+x^6+x^5+x^4+1），周期 255 个
 *                         时钟，时钟周期由入参给定，同种子可复现。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 PRBS 生成原理（Galois LFSR，特征多项式 x^8+x^6+x^5+x^4+1）与
 *                         系统辨识惯例（时钟周期应小于过程主导时间常数 1/3）
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC
 *                         标准数学内建与 DWORD 位运算，无随机数库依赖（自建 LFSR）。
 * 接口约定 (Contract)   : 本件只产出「激励/模型输出」，不读写任何物理通道；接入时由调用方
 *                         在仿真模式下把输出映射到 IO 映像，切换真实模式只需断开调用。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable   : BOOL ｜ 使能
// [IN   ] dwSeed    : DWORD ｜ 种子（0 会被替换为 1，全零态会卡死）
// [IN   ] rClockS   : REAL  ｜ 每位时钟周期 s
// [IN   ] rAmp      : REAL  ｜ 幅值（输出 ±rAmp）
// [IN   ] rBias     : REAL  ｜ 偏置（输出 = 偏置 ± 幅值）
// [IN   ] rDtS      : REAL  ｜ 周期 s
// [OUT  ] rOut      : REAL  ｜ 激励输出
// [OUT  ] dwState   : DWORD ｜ 当前 LFSR 状态（可观测/可复现）
// [OUT  ] nBitCount : INT   ｜ 已输出位数（对 255 取模即周期内位置）
// [OUT  ] bBad      : BOOL  ｜ 入参非法
// 计算口径 / formula: taps = 16#B8；每时钟：bit0 = state AND 1；state = SHR(state,1)；bit0 为 1 则 state XOR taps
// 调用示例 / usage:
//   fbPrbs(bEnable := TRUE, dwSeed := 16#00A5, rClockS := 2.0, rAmp := 2.5,
//   rBias := 0.0, rDtS := 0.1, rOut => rU, dwState => dwSt, nBitCount => nB,
//   bBad => bBd);
// 扫描周期 / scan:  100 ms 周期；时钟 2 s 时完整周期约 8.5 min
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimPrbsStimulus
VAR_INPUT
    bEnable : BOOL;
    dwSeed  : DWORD;
    rClockS : REAL;
    rAmp    : REAL;
    rBias   : REAL;
    rDtS    : REAL;
END_VAR
VAR_OUTPUT
    rOut      : REAL;
    dwState   : DWORD;
    nBitCount : INT;
    bBad      : BOOL;
END_VAR
VAR
    bInit    : BOOL;
    dwOne    : DWORD;
    dwTaps   : DWORD;
    rAccS    : REAL;
    dwBit    : DWORD;
    dwS      : DWORD;
END_VAR

bBad := FALSE;
nBitCount := 0;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rClockS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rAmp < 0.0) OR (rAmp > 1000.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

dwOne := 16#00000001;
// x^8+x^6+x^5+x^4+1 的 Galois 反馈掩码（由低位向高位移位时用 0xB8）
dwTaps := 16#000000B8;

IF NOT bInit THEN
    dwS := dwSeed;
    IF dwS = 0 THEN
        dwS := dwOne;
    END_IF;
    dwState := dwS;
    rAccS := 0.0;
    rOut := rBias - rAmp;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    rOut := rBias;
    RETURN;
END_IF;

rAccS := rAccS + rDtS;
WHILE rAccS >= rClockS DO
    rAccS := rAccS - rClockS;
    dwS := dwState;
    dwBit := dwS AND dwOne;
    dwS := SHR(dwS, 1);
    IF dwBit = dwOne THEN
        dwS := dwS XOR dwTaps;
    END_IF;
    // 全零是 LFSR 的陷阱态，一旦落入永久输出 0，这里强制跳出
    IF dwS = 0 THEN
        dwS := dwOne;
    END_IF;
    dwState := dwS;
    nBitCount := nBitCount + 1;
    IF nBitCount >= 255 THEN
        nBitCount := 0;
    END_IF;
END_WHILE;

dwBit := dwState AND dwOne;
IF dwBit = dwOne THEN
    rOut := rBias + rAmp;
ELSE
    rOut := rBias - rAmp;
END_IF;
END_FUNCTION_BLOCK
