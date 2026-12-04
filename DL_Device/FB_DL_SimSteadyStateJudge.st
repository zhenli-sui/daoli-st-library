(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimSteadyStateJudge
 * 类型 (Type)           : FB（有状态，窗口统计）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   稳态判定：采样 N 点后，用"窗口极差 + 窗口斜率"双条件判断过程量是否已稳定。
 *   用于"等温度稳定后再取数"这类仿真与实测共用的前置条件。
 *   ① 稳态是**双条件**：极差小但仍在缓慢爬升（斜率大）不算稳定；斜率小但有一次
 *      跳变（极差大）也不算稳定。只用其中一个判据，前者会把"缓慢漂移"当成稳态，
 *      后者会把"脉冲干扰"当成稳态；
 *   ② 未满窗口一律判"非稳态"（nFill < nWin），不拿半个窗口下结论；
 *   ③ 斜率按"每采样点变化量"输出，不除以时间——采样周期由调用方掌握，块内不假设；
 *      需要物理斜率时由调用方乘采样率，避免块内引入时间单位假设。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18268 与过程控制工程
 *                         手册中"稳态判据（极差法 + 趋势法）"的双条件做法，
 *                         及 ISA-51.1 过程变量趋势描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；数组回绕
 * 接口约定 (Contract)   : 4 ≤ nWin ≤ 16；rRangeTol ≥0；rSlopeTol ≥0
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bSample   : BOOL ｜ 上升沿采一个点
// [IN ] rVal      : REAL ｜ 采样值
// [IN ] nWin      : INT   ｜ 窗口点数 4..16
// [IN ] rRangeTol : REAL ｜ 允许极差（工程单位）
// [IN ] rSlopeTol : REAL ｜ 允许斜率（工程单位/采样点）
// [IN ] bReset    : BOOL ｜ 清空窗口（工况切换后必须清，否则旧点拖累判定）
// [OUT] bSteady   : BOOL ｜ 窗口已满且双条件都满足
// [OUT] rRange    : REAL ｜ 窗口极差
// [OUT] rSlope    : REAL ｜ 窗口斜率（末点−首点）/（nWin−1）
// [OUT] nFill     : INT   ｜ 当前窗口有效点数
// [OUT] bBad      : BOOL ｜ 入参非法
// 计算口径 / formula: range = max-min；slope = (last-first)/(nWin-1)；steady = range≤tol AND |slope|≤tol
// 调用示例 / usage:
//   fbStdy(bSample := bTick1s, rVal := rFurnaceTmp, nWin := 8,
//          rRangeTol := 0.3, rSlopeTol := 0.02);
//   IF fbStdy.bSteady THEN bAllowSample := TRUE; END_IF;
// 扫描周期 / scan:  每周期调用；只在 bSample 上升沿推入新点
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimSteadyStateJudge
VAR_INPUT
    bSample   : BOOL;
    rVal      : REAL;
    nWin      : INT;
    rRangeTol : REAL;
    rSlopeTol : REAL;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    bSteady   : BOOL;
    rRange    : REAL;
    rSlope    : REAL;
    nFill     : INT;
    bBad      : BOOL;
END_VAR
VAR
    bSamplePrev : BOOL;
    nWr         : INT;
    nFilled     : INT;
    i           : INT;
    k           : INT;
    nIdx        : INT;
    rMin        : REAL;
    rMax        : REAL;
    rFirst      : REAL;
    rLast       : REAL;
    arBuf       : ARRAY[0..15] OF REAL;
END_VAR
VAR CONSTANT
    DL_WIN_MAX : INT := 16;
    DL_WIN_MIN : INT := 4;
END_VAR

bBad := FALSE; bSteady := FALSE; rRange := 0.0; rSlope := 0.0;

// 段 1｜入参校验（窗口太小统计不出趋势；容差为负则判据失效）
IF (nWin < DL_WIN_MIN) OR (nWin > DL_WIN_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (rRangeTol < 0.0) OR (rSlopeTol < 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜清窗
IF bReset THEN
    nWr := 0;
    nFilled := 0;
    bSteady := FALSE;
    rRange := 0.0;
    rSlope := 0.0;
    nFill := 0;
    bSamplePrev := bSample;
    RETURN;
END_IF;

// 段 3｜采样入环（回绕）
IF bSample AND NOT bSamplePrev THEN
    arBuf[nWr] := rVal;
    nWr := nWr + 1;
    IF nWr >= DL_WIN_MAX THEN
        nWr := 0;
    END_IF;
    IF nFilled < DL_WIN_MAX THEN
        nFilled := nFilled + 1;
    END_IF;
END_IF;
bSamplePrev := bSample;

nFill := nFilled;

// 段 4｜窗口未满：不下结论
IF nFilled < nWin THEN
    bSteady := FALSE;
    RETURN;
END_IF;

// 段 5｜取最近 nWin 点（按写入顺序：k=0 最旧），统计极差与首末
rMin := 0.0; rMax := 0.0; rFirst := 0.0; rLast := 0.0;
FOR k := 0 TO nWin - 1 DO
    // 最旧点下标 = 写指针回退 nWin，再前移 k
    nIdx := nWr - nWin + k;
    WHILE nIdx < 0 DO
        nIdx := nIdx + DL_WIN_MAX;
    END_WHILE;
    WHILE nIdx >= DL_WIN_MAX DO
        nIdx := nIdx - DL_WIN_MAX;
    END_WHILE;
    IF k = 0 THEN
        rMin := arBuf[nIdx];
        rMax := arBuf[nIdx];
        rFirst := arBuf[nIdx];
    ELSE
        IF arBuf[nIdx] < rMin THEN
            rMin := arBuf[nIdx];
        END_IF;
        IF arBuf[nIdx] > rMax THEN
            rMax := arBuf[nIdx];
        END_IF;
    END_IF;
    IF k = (nWin - 1) THEN
        rLast := arBuf[nIdx];
    END_IF;
END_FOR;

rRange := rMax - rMin;
rSlope := (rLast - rFirst) / INT_TO_REAL(nWin - 1);

// 段 6｜双条件
IF (rRange <= rRangeTol) THEN
    IF rSlope < 0.0 THEN
        IF (-rSlope) <= rSlopeTol THEN
            bSteady := TRUE;
        END_IF;
    ELSE
        IF rSlope <= rSlopeTol THEN
            bSteady := TRUE;
        END_IF;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
