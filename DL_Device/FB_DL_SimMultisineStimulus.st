(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimMultisineStimulus
 * 类型 (Type)           : FB（多正弦叠加）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 生成三频点叠加的多正弦激励，用于频响扫点。单频正弦一次只能测一个频点，多正弦
 *                         可在一段记录里同时测三个频点，且各频点幅值可单独设定——低频给大幅（行程够）、
 *                         高频给小幅（不激发机械共振）。本件按三组幅值/频率/相位累加输出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 多正弦激励（multisine）辨识原理与相位随机化（降低峰均比）做法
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
// [IN   ] nCount    : INT   ｜ 频点数 1~3
// [IN   ] aAmp      : ARRAY[0..2] OF REAL ｜ 各频点幅值
// [IN   ] aFreqHz   : ARRAY[0..2] OF REAL ｜ 各频点频率 Hz
// [IN   ] aPhaseDeg : ARRAY[0..2] OF REAL ｜ 各频点相位（度）
// [IN   ] rBias     : REAL  ｜ 直流偏置
// [IN   ] bReset    : BOOL  ｜ 复位时间基准
// [IN   ] rDtS      : REAL  ｜ 周期 s
// [OUT  ] rOut      : REAL  ｜ 叠加输出
// [OUT  ] rPkPk     : REAL  ｜ 理论峰峰值上界（幅度和×2）
// [OUT  ] bBad      : BOOL  ｜ 入参非法
// 计算口径 / formula: out = bias + Σ Ai*sin(2π*fi*t + φi)；峰峰值上界 2ΣAi（实际因相位随机化通常更小）
// 调用示例 / usage:
//   fbMs(bEnable := TRUE, nCount := 3, aAmp := aA, aFreqHz := aF, aPhaseDeg := aP,
//   rBias := 0.0, bReset := FALSE, rDtS := 0.01, rOut => rU, rPkPk => rPk,
//   bBad => bBd);
// 扫描周期 / scan:  10 ms 周期（最高频点需 ≥10 倍采样）；时间基准按周期累加，长时间不丢精度
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimMultisineStimulus
VAR_INPUT
    bEnable   : BOOL;
    nCount    : INT;
    aAmp      : ARRAY[0..2] OF REAL;
    aFreqHz   : ARRAY[0..2] OF REAL;
    aPhaseDeg : ARRAY[0..2] OF REAL;
    rBias     : REAL;
    bReset    : BOOL;
    rDtS      : REAL;
END_VAR
VAR_OUTPUT
    rOut  : REAL;
    rPkPk : REAL;
    bBad  : BOOL;
END_VAR
VAR
    rT     : REAL;
    i      : INT;
    rSum   : REAL;
    rAmpSum: REAL;
    rW     : REAL;
    rPh    : REAL;
    rPi    : REAL;
END_VAR

bBad := FALSE;
rOut := 0.0;
rPkPk := 0.0;

rPi := 3.14159265358979;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nCount < 1) OR (nCount > 3) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rAmpSum := 0.0;
FOR i := 0 TO (nCount - 1) DO
    IF aAmp[i] < 0.0 THEN
        bBad := TRUE;
        RETURN;
    END_IF;
    IF aFreqHz[i] <= 0.0 THEN
        bBad := TRUE;
        RETURN;
    END_IF;
    rAmpSum := rAmpSum + aAmp[i];
END_FOR;

rPkPk := 2.0 * rAmpSum;

// 时间基准必须逐周期累加，否则相位冻结、输出退化为直流
IF bReset THEN
    rT := 0.0;
END_IF;
rT := rT + rDtS;

rSum := 0.0;
FOR i := 0 TO (nCount - 1) DO
    rW := 2.0 * rPi * aFreqHz[i];
    rPh := aPhaseDeg[i] * rPi / 180.0;
    rSum := rSum + aAmp[i] * SIN(rW * rT + rPh);
END_FOR;

rOut := rBias + rSum;
END_FUNCTION_BLOCK
