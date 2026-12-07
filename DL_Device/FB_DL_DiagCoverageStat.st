(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagCoverageStat
 * 类型 (Type)           : FB（周期统计）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   诊断覆盖率与虚警率统计：把"故障来了有没有被检出"变成可交付的数字。
 *     覆盖率 DC = 检出次数 / 故障发生次数        （IEC 61508 的 DC）
 *     漏报率   = 漏检次数 / 故障发生次数
 *     虚警率   = 虚警次数 / 全部报警次数
 *   这三个数必须**同一时基**统计，混用不同窗口会得出"覆盖率 120%"这种笑话，
 *   因此本件把三类事件统一在实例内累计，窗口切换只减不重算。
 *   另外给出"首次命中延迟"均值：从故障置位到首次检出经过的周期数——
 *   覆盖率再高，若平均要 30 s 才报出来，对快过程也等于没覆盖。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-4:2010 表 A.1
 *                         （诊断覆盖率定义与等级 60%/90%/99%）、IEC 61511 第 11 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500
 * 接口约定 (Contract)   : bFault 为故障存在电平（上升沿计一次故障）；bDetect 为诊断结论；
 *                         bFalse 为无故障却报警的脉冲。bClearWindow 为单周期清零脉冲。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable      : BOOL｜统计使能
// [IN ] bFault       : BOOL｜故障存在电平（上升沿计一次）
// [IN ] bDetect      : BOOL｜本次是否检出
// [IN ] bFalse       : BOOL｜虚警脉冲（无故障触发）
// [IN ] nLatencyCyc  : INT ｜ 从故障置位到检出的周期数（由调用方计时）
// [IN ] bClearWindow : BOOL｜清零脉冲（交接班时用）
// [OUT] nFaults      : DINT｜故障次数
// [OUT] nHits        : DINT｜检出次数
// [OUT] nMiss        : DINT｜漏检次数
// [OUT] nFalseCnt    : DINT｜虚警次数
// [OUT] rCoverage    : REAL｜覆盖率 = hits/faults
// [OUT] rMissRate    : REAL｜漏报率
// [OUT] rFalseRate   : REAL｜虚警率 = false/(hits+false)
// [OUT] rLatencyAvg  : REAL｜平均首次命中延迟（周期数）
// [OUT] nDcLevel     : INT ｜ 0=<60% 1=60% 2=90% 3=99%（IEC 61508 档位）
// 计算口径 / formula: coverage=hits/faults；falseRate=false/(hits+false)
// 调用示例 / usage:
//   fbDc(bEnable := TRUE, bFault := bFlt, bDetect := bDet, bFalse := bFA,
//        nLatencyCyc := nLat, bClearWindow := bShift);
//   IF fbDc.rCoverage < 0.9 THEN bDiagWeak := TRUE; END_IF
// 扫描周期 / scan:  每扫描周期调用；分母为 0 时比率输出 0.0 而非除零
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagCoverageStat
VAR_INPUT
    bEnable      : BOOL;
    bFault       : BOOL;
    bDetect      : BOOL;
    bFalse       : BOOL;
    nLatencyCyc  : INT;
    bClearWindow : BOOL;
END_VAR
VAR_OUTPUT
    nFaults     : DINT;
    nHits       : DINT;
    nMiss       : DINT;
    nFalseCnt   : DINT;
    rCoverage   : REAL;
    rMissRate   : REAL;
    rFalseRate  : REAL;
    rLatencyAvg : REAL;
    nDcLevel    : INT;
END_VAR
VAR
    bFaultPrev : BOOL;
    bDetPrev   : BOOL;
    bDetThis   : BOOL;   // 本次故障窗内是否已检出
    nLatSum    : DINT;
END_VAR

// 段 1｜清零窗（交接班/月结）
IF bClearWindow THEN
    nFaults := 0; nHits := 0; nMiss := 0; nFalseCnt := 0;
    nLatSum := 0; rLatencyAvg := 0.0;
    rCoverage := 0.0; rMissRate := 0.0; rFalseRate := 0.0;
    nDcLevel := 0;
    bFaultPrev := bFault;
    bDetPrev := bDetect;
    RETURN;
END_IF;

IF NOT bEnable THEN
    RETURN;
END_IF;

// 段 2｜故障上升沿：新一次故障开始，累计次数并开窗
IF bFault AND NOT bFaultPrev THEN
    nFaults := nFaults + 1;
    bDetThis := FALSE;
END_IF;

// 段 3｜检出上升沿：同一故障窗内只计一次命中，并累计延迟
IF bDetect AND NOT bDetPrev THEN
    IF NOT bDetThis THEN
        nHits := nHits + 1;
        bDetThis := TRUE;
        // 0 周期（当拍即检出）也是有效样本，必须计入；只累加正值会让均值系统性偏高
        IF nLatencyCyc >= 0 THEN
            nLatSum := nLatSum + nLatencyCyc;
        END_IF;
    END_IF;
END_IF;

// 段 4｜故障消失：本窗内没检出过即记一次漏检（漏检在关窗时判，避免中途误判）
IF (NOT bFault) AND bFaultPrev THEN
    IF NOT bDetThis THEN
        nMiss := nMiss + 1;
    END_IF;
    bDetThis := FALSE;
END_IF;

// 段 5｜虚警（无故障却报警）
IF bFalse AND NOT bFault THEN
    nFalseCnt := nFalseCnt + 1;
END_IF;

// 段 6｜比率：分母为 0 时输出 0.0
IF nFaults > 0 THEN
    rCoverage := DINT_TO_REAL(nHits) / DINT_TO_REAL(nFaults);
    rMissRate := DINT_TO_REAL(nMiss) / DINT_TO_REAL(nFaults);
ELSE
    rCoverage := 0.0;
    rMissRate := 0.0;
END_IF;

IF (nHits + nFalseCnt) > 0 THEN
    rFalseRate := DINT_TO_REAL(nFalseCnt) / DINT_TO_REAL(nHits + nFalseCnt);
ELSE
    rFalseRate := 0.0;
END_IF;

IF nHits > 0 THEN
    rLatencyAvg := DINT_TO_REAL(nLatSum) / DINT_TO_REAL(nHits);
END_IF;

// 段 7｜IEC 61508 档位（60/90/99 三档）
IF rCoverage >= 0.99 THEN
    nDcLevel := 3;
ELSIF rCoverage >= 0.90 THEN
    nDcLevel := 2;
ELSIF rCoverage >= 0.60 THEN
    nDcLevel := 1;
ELSE
    nDcLevel := 0;
END_IF;

bFaultPrev := bFault;
bDetPrev := bDetect;
END_FUNCTION_BLOCK
