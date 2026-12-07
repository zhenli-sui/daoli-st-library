(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiBoardTestRetestDelta
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·封测·测试质量
 * 功能 (Function)       :
 *   封测终测的 FPY 与 RTY 差：FPY = 一次通过/总数，RTY = 复测后最终通过/总数。
 *   两者之差就是“靠复测救回来的比例”，这部分是潜伏缺陷（接触不良、探针脏、测试程序边界）。
 *   为什么必须两个都给：只报 RTY 会好看，但复测救回的件在现场失效率高 3~5 倍，
 *   这部分风险要靠 FPY 暴露；差额越大，越该先清洗探针与治具而不是改产品。
 *   nFirstPass > nFinalPass 或超总数返回 FALSE——这说明数据采集串了口。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；JEDEC JESD47、SEMI E10、IPC-9262（测试与返修统计）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 计数须满足 0≤first≤final≤total；输出百分比与增量件数
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nTotal        : INT                      ｜ 受测总数（>0）
// [IN  ] nFirstPass    : INT                      ｜ 一次通过数
// [IN  ] nFinalPass    : INT                      ｜ 复测后最终通过数
// [OUT ] fFpyPct       : REAL                     ｜ 一次通过率 %
// [OUT ] fRtyPct       : REAL                     ｜ 最终通过率 %
// [OUT ] fDeltaPct     : REAL                     ｜ 复测救回比例 %
// [OUT ] nRescued      : INT                      ｜ 复测救回件数
// [OUT ] bDataBad      : BOOL                     ｜ 计数关系矛盾
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: FPY=first/total；RTY=final/total；delta=RTY−FPY；rescued=final−first
// 调用示例 / usage:
//   bOk := FC_DL_SemiBoardTestRetestDelta(nTotal := 2000, nFirstPass := 1880, nFinalPass := 1964,
//            fFpyPct => fF, fRtyPct => fR, fDeltaPct => fD, nRescued => nRe,
//            bDataBad => bB, bOk => bV);
//   // FPY 94.0 %、RTY 98.2 %、救回 84 件（4.2 %）→ 优先查探针与治具接触
// 扫描周期 / scan:  每批终测结束汇总；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiBoardTestRetestDelta : BOOL
VAR_INPUT
    nTotal         : INT;
    nFirstPass     : INT;
    nFinalPass     : INT;
END_VAR
VAR_OUTPUT
    fFpyPct        : REAL;
    fRtyPct        : REAL;
    fDeltaPct      : REAL;
    nRescued       : INT;
    bDataBad       : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fT             : REAL;
END_VAR
bOk := FALSE; fFpyPct := 0.0; fRtyPct := 0.0; fDeltaPct := 0.0; nRescued := 0; bDataBad := FALSE;
IF nTotal <= 0 THEN
    FC_DL_SemiBoardTestRetestDelta := FALSE;
    RETURN;
END_IF;
IF (nFirstPass < 0) OR (nFinalPass < 0) OR (nFirstPass > nFinalPass) OR (nFinalPass > nTotal) THEN
    // 计数关系矛盾：置 bDataBad 并返回 FALSE，不给看似合理的百分比
    bDataBad := TRUE;
    FC_DL_SemiBoardTestRetestDelta := FALSE;
    RETURN;
END_IF;

fT := INT_TO_REAL(nTotal);
fFpyPct := INT_TO_REAL(nFirstPass) / fT * 100.0;
fRtyPct := INT_TO_REAL(nFinalPass) / fT * 100.0;
fDeltaPct := fRtyPct - fFpyPct;
nRescued := nFinalPass - nFirstPass;
bOk := TRUE;
FC_DL_SemiBoardTestRetestDelta := bOk;
END_FUNCTION
