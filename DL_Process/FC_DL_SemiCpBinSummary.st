(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiCpBinSummary
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·封测
 * 功能 (Function)       :
 *   晶圆 CP 测试的 bin 汇总：给 16 个 bin 的计数与良品 bin 号，算良率、最大失效 bin 与占比。
 *   良率 = 良品 bin 计数 / 全部 bin 计数，总量由内部求和，不采信外部传入的总数——
 *   外部总数与分项和对不上时，说明有 bin 漏采，那种良率是假的。
 *   同时给最大失效 bin：良率 96 % 但失效集中在同一 bin，与均摊在 6 个 bin，处置完全不同。
 *   低于 95 % 置 bLowYield；不自动停线，只报，避免把抽样波动当事故。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI M1、JEDEC JESD47（可靠性抽检）、SEMI E10（良率口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : nBins 1..16；良品 bin 越界或总计数为 0 返回 FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBins         : INT                      ｜ bin 个数（1..16）
// [IN  ] aCnt          : ARRAY[0..15] OF INT      ｜ 各 bin 计数
// [IN  ] nGoodBin      : INT                      ｜ 良品 bin 号（0 基）
// [OUT ] nTotal        : INT                      ｜ 总计数（内部分项求和）
// [OUT ] fYieldPct     : REAL                     ｜ 良率 %
// [OUT ] nTopBadIdx    : INT                      ｜ 失效最多的 bin 号
// [OUT ] fTopBadPct    : REAL                     ｜ 该 bin 占总计数 %
// [OUT ] bLowYield     : BOOL                     ｜ 良率低于 95 %
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: yield% = cnt[good]/Σcnt×100；topBad = argmax(cnt[i], i≠good)
// 调用示例 / usage:
//   bOk := FC_DL_SemiCpBinSummary(nBins := 6, aCnt := aBin, nGoodBin := 1,
//            nTotal => nT, fYieldPct => fY, nTopBadIdx => nB, fTopBadPct => fP,
//            bLowYield => bL, bOk => bV);
//   // 总 5000，良品 bin1 4820 → 96.4 %；失效最多 bin3 90 件占 1.8 %
// 扫描周期 / scan:  每片/每批 CP 结束汇总一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiCpBinSummary : BOOL
VAR_INPUT
    nBins          : INT;
    aCnt           : ARRAY[0..15] OF INT;
    nGoodBin       : INT;
END_VAR
VAR_OUTPUT
    nTotal         : INT;
    fYieldPct      : REAL;
    nTopBadIdx     : INT;
    fTopBadPct     : REAL;
    bLowYield      : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    nMaxBad        : INT;
    fT             : REAL;
END_VAR
bOk := FALSE; nTotal := 0; fYieldPct := 0.0; nTopBadIdx := -1; fTopBadPct := 0.0; bLowYield := FALSE;
IF (nBins < 1) OR (nBins > 16) OR (nGoodBin < 0) OR (nGoodBin >= nBins) THEN
    FC_DL_SemiCpBinSummary := FALSE;
    RETURN;
END_IF;

// 段 1｜求和，同时挡负计数（负计数会凭空抬高良率）
FOR i := 0 TO nBins - 1 DO
    IF aCnt[i] < 0 THEN
        FC_DL_SemiCpBinSummary := FALSE;
        RETURN;
    END_IF;
    nTotal := nTotal + aCnt[i];
END_FOR;
IF nTotal <= 0 THEN
    FC_DL_SemiCpBinSummary := FALSE;
    RETURN;
END_IF;

// 段 2｜良率
fT := INT_TO_REAL(nTotal);
fYieldPct := INT_TO_REAL(aCnt[nGoodBin]) / fT * 100.0;

// 段 3｜最大失效 bin
nMaxBad := -1;
FOR i := 0 TO nBins - 1 DO
    IF i <> nGoodBin THEN
        IF aCnt[i] > nMaxBad THEN
            nMaxBad := aCnt[i];
            nTopBadIdx := i;
        END_IF;
    END_IF;
END_FOR;
IF nMaxBad > 0 THEN
    fTopBadPct := INT_TO_REAL(nMaxBad) / fT * 100.0;
END_IF;

bLowYield := (fYieldPct < 95.0);
bOk := TRUE;
FC_DL_SemiCpBinSummary := bOk;
END_FUNCTION
