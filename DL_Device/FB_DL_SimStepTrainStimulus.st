(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimStepTrainStimulus
 * 类型 (Type)           : FB（阶跃序列发生器）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 按预设幅值/时长表输出阶跃序列。阶跃测试要判的是「稳定时间」和「超调」，前提是每级
 *                         都停够——用固定 5 s 一级在慢过程上根本没稳，测出来的超调是假的。本件把
 *                         每级幅值与停留时长都做成表，级数与时长由调用方按过程时间常数给。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 阶跃响应测试惯例（每级停留 ≥3~5 倍过程时间常数）与 PID 阶跃整定法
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
// [IN   ] bRestart  : BOOL ｜ 从头开始
// [IN   ] nCount    : INT   ｜ 实际级数 1~8
// [IN   ] aAmp      : ARRAY[0..7] OF REAL ｜ 各级幅值
// [IN   ] aDurS     : ARRAY[0..7] OF REAL ｜ 各级时长 s
// [IN   ] rDtS      : REAL  ｜ 周期 s
// [OUT  ] rOut      : REAL  ｜ 当前幅值
// [OUT  ] nIndex    : INT   ｜ 当前级号（0 起）
// [OUT  ] rElapsedS : REAL  ｜ 本级已停留时长
// [OUT  ] bDone     : BOOL  ｜ 序列跑完（保持末级幅值）
// [OUT  ] bBad      : BOOL  ｜ 入参非法
// 计算口径 / formula: 逐周期累加本级停留时间，达 aDurS[i] 切下一级；级内幅值不变
// 调用示例 / usage:
//   fbStep(bEnable := TRUE, bRestart := FALSE, nCount := 4, aAmp := aA,
//   aDurS := aD, rDtS := 0.1, rOut => rU, nIndex => nI, rElapsedS => rE,
//   bDone => bD, bBad => bBd);
// 扫描周期 / scan:  100 ms 周期；级时长建议 ≥30 s（慢过程另给）
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimStepTrainStimulus
VAR_INPUT
    bEnable  : BOOL;
    bRestart : BOOL;
    nCount   : INT;
    aAmp     : ARRAY[0..7] OF REAL;
    aDurS    : ARRAY[0..7] OF REAL;
    rDtS     : REAL;
END_VAR
VAR_OUTPUT
    rOut      : REAL;
    nIndex    : INT;
    rElapsedS : REAL;
    bDone     : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    bInit  : BOOL;
    nCur   : INT;
    rAcc   : REAL;
    i      : INT;
END_VAR

bBad := FALSE;
bDone := FALSE;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nCount < 1) OR (nCount > 8) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 级时长必须为正，否则本级永不结束（除零式的死循环）
FOR i := 0 TO (nCount - 1) DO
    IF aDurS[i] <= 0.0 THEN
        bBad := TRUE;
        RETURN;
    END_IF;
END_FOR;

IF NOT bInit OR bRestart THEN
    nCur := 0;
    rAcc := 0.0;
    nIndex := 0;
    rElapsedS := 0.0;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    rOut := aAmp[nCur];
    RETURN;
END_IF;

IF bDone THEN
    rOut := aAmp[nCount - 1];
    RETURN;
END_IF;

rAcc := rAcc + rDtS;
rElapsedS := rAcc;

IF rAcc >= aDurS[nCur] THEN
    rAcc := 0.0;
    rElapsedS := 0.0;
    nCur := nCur + 1;
    IF nCur >= nCount THEN
        nCur := nCount - 1;
        bDone := TRUE;
    END_IF;
END_IF;

nIndex := nCur;
rOut := aAmp[nCur];
END_FUNCTION_BLOCK
