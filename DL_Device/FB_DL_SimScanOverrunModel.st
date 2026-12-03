(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimScanOverrunModel
 * 类型 (Type)           : FB（扫描时长模型）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 建模任务扫描时长与超限率。控制器选型时被问得最多的是「这套逻辑 8 ms 够不够」，
 *                         答案取决于任务数与抖动，而不是平均耗时。本件用基准耗时+确定性抖动（xorshift）
 *                         生成扫描时长，按预算判超限并统计超限率，用于验证看门狗与降级策略。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 PLC 任务扫描模型（基准 + 抖动，按任务数线性叠加）与看门狗超限判据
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
// [IN   ] bEnable      : BOOL  ｜ 运行
// [IN   ] rBaseMs      : REAL  ｜ 单任务基准耗时 ms
// [IN   ] nTaskCount   : INT   ｜ 任务数
// [IN   ] rJitterPct   : REAL  ｜ 抖动幅度（相对基准 %）
// [IN   ] rBudgetMs    : REAL  ｜ 扫描预算 ms
// [IN   ] dwSeed       : DWORD ｜ 抖动种子
// [OUT  ] rScanMs      : REAL  ｜ 本次扫描时长 ms
// [OUT  ] rUtilPct     : REAL  ｜ 预算占用率 %
// [OUT  ] bOverrun     : BOOL  ｜ 本次超预算
// [OUT  ] nOverrunCnt  : INT   ｜ 累计超限次数
// [OUT  ] rOverrunPct  : REAL  ｜ 累计超限率 %
// [OUT  ] bBad         : BOOL  ｜ 入参非法
// 计算口径 / formula: 抖动系数 u∈[0,1)（xorshift 归一）；scan = base*tasks*(1 + jitter*(2u−1))
// 调用示例 / usage:
//   fbScan(bEnable := TRUE, rBaseMs := 0.4, nTaskCount := 6, rJitterPct := 25.0,
//   rBudgetMs := 4.0, dwSeed := 16#1234, rScanMs => rS, rUtilPct => rU,
//   bOverrun => bO, nOverrunCnt => nC, rOverrunPct => rP, bBad => bBd);
// 扫描周期 / scan:  1 s 周期（每周期代表一次任务扫描统计窗口）
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimScanOverrunModel
VAR_INPUT
    bEnable    : BOOL;
    rBaseMs    : REAL;
    nTaskCount : INT;
    rJitterPct : REAL;
    rBudgetMs  : REAL;
    dwSeed     : DWORD;
END_VAR
VAR_OUTPUT
    rScanMs     : REAL;
    rUtilPct    : REAL;
    bOverrun    : BOOL;
    nOverrunCnt : INT;
    rOverrunPct : REAL;
    bBad        : BOOL;
END_VAR
VAR
    bInit  : BOOL;
    dwS    : DWORD;
    nTotal : INT;
    rU     : REAL;
    rScan  : REAL;
END_VAR

bBad := FALSE;
bOverrun := FALSE;

IF (rBaseMs <= 0.0) OR (rBaseMs > 1000.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nTaskCount < 1) OR (nTaskCount > 64) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rJitterPct < 0.0) OR (rJitterPct > 90.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rBudgetMs <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit THEN
    dwS := dwSeed;
    IF dwS = 0 THEN
        dwS := 16#00000001;
    END_IF;
    nTotal := 0;
    nOverrunCnt := 0;
    rOverrunPct := 0.0;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    RETURN;
END_IF;

// xorshift32：确定性伪噪声，u ∈ [0,1)
dwS := dwS XOR SHL(dwS, 13);
dwS := dwS XOR SHR(dwS, 17);
dwS := dwS XOR SHL(dwS, 5);
rU := DWORD_TO_REAL(dwS AND 16#0000FFFF) / 65535.0;

rScan := rBaseMs * INT_TO_REAL(nTaskCount) * (1.0 + (rJitterPct / 100.0) * (2.0 * rU - 1.0));
IF rScan < 0.001 THEN
    rScan := 0.001;
END_IF;
rScanMs := rScan;
rUtilPct := rScan / rBudgetMs * 100.0;

nTotal := nTotal + 1;
bOverrun := (rScan > rBudgetMs);
IF bOverrun THEN
    nOverrunCnt := nOverrunCnt + 1;
END_IF;
IF nTotal > 0 THEN
    rOverrunPct := INT_TO_REAL(nOverrunCnt) / INT_TO_REAL(nTotal) * 100.0;
END_IF;
END_FUNCTION_BLOCK
