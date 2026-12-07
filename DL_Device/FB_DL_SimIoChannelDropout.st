(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimIoChannelDropout
 * 类型 (Type)           : FB（通道级故障注入）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 按通道掩码注入 IO 掉线与抖动。整机故障注入通常是「全模块丢站」，但现场更常见的是
 *                         单通道接触不良：一个限位信号每隔几秒抖一下，逻辑看上去都对，就是偶尔漏步。本件
 *                         按掩码选通道、按概率丢帧，用于验证单点信号抖动时的滤波与锁存是否真生效。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IO 通道级故障注入（按位掩码选通道、按概率丢帧）与输入滤波/锁存验证做法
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
// [IN   ] bEnable     : BOOL  ｜ 注能
// [IN   ] dwOutMask   : DWORD ｜ 被注入通道掩码（bit n = 通道 n）
// [IN   ] nDropPct    : INT   ｜ 丢帧概率 %（0~100）
// [IN   ] dwInMask    : DWORD ｜ 原始输入位图
// [IN   ] dwSeed      : DWORD ｜ 随机种子
// [OUT  ] dwResultMask: DWORD ｜ 注入后的位图
// [OUT  ] nDropped    : INT   ｜ 本次被丢弃的通道数
// [OUT  ] bAnyDropped : BOOL  ｜ 本次有通道被丢
// [OUT  ] nCycles     : INT   ｜ 已注入次数
// [OUT  ] bBad        : BOOL  ｜ 入参非法
// 计算口径 / formula: 对每个置位通道：u<drop/100 则该位置 0；u 由 xorshift32 逐通道推进
// 调用示例 / usage:
//   fbDrop(bEnable := TRUE, dwOutMask := 16#0000000F, nDropPct := 20, dwInMask := dwIn,
//   dwSeed := 16#00FF, dwResultMask => dwOut, nDropped => nD,
//   bAnyDropped => bA, nCycles => nC, bBad => bBd);
// 扫描周期 / scan:  10~100 ms 周期（与输入采样同周期）
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimIoChannelDropout
VAR_INPUT
    bEnable   : BOOL;
    dwOutMask : DWORD;
    nDropPct  : INT;
    dwInMask  : DWORD;
    dwSeed    : DWORD;
END_VAR
VAR_OUTPUT
    dwResultMask : DWORD;
    nDropped     : INT;
    bAnyDropped  : BOOL;
    nCycles      : INT;
    bBad         : BOOL;
END_VAR
VAR
    bInit  : BOOL;
    dwS    : DWORD;
    dwOne  : DWORD;
    dwBit  : DWORD;
    dwRes  : DWORD;
    i      : INT;
    rU     : REAL;
    rThr   : REAL;
END_VAR

bBad := FALSE;
nDropped := 0;
bAnyDropped := FALSE;

IF (nDropPct < 0) OR (nDropPct > 100) THEN
    bBad := TRUE;
    RETURN;
END_IF;

dwOne := 16#00000001;

IF NOT bInit THEN
    dwS := dwSeed;
    IF dwS = 0 THEN
        dwS := dwOne;
    END_IF;
    nCycles := 0;
    dwResultMask := dwInMask;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    dwResultMask := dwInMask;
    RETURN;
END_IF;

rThr := INT_TO_REAL(nDropPct) / 100.0;
dwRes := dwInMask;
dwBit := dwOne;

FOR i := 0 TO 31 DO
    IF (dwOutMask AND dwBit) <> 0 THEN
        dwS := dwS XOR SHL(dwS, 13);
        dwS := dwS XOR SHR(dwS, 17);
        dwS := dwS XOR SHL(dwS, 5);
        rU := DWORD_TO_REAL(dwS AND 16#0000FFFF) / 65535.0;
        IF rU < rThr THEN
            dwRes := dwRes AND (NOT dwBit);
            nDropped := nDropped + 1;
        END_IF;
    END_IF;
    dwBit := SHL(dwBit, 1);
END_FOR;

dwResultMask := dwRes;
bAnyDropped := (nDropped > 0);
nCycles := nCycles + 1;
END_FUNCTION_BLOCK
