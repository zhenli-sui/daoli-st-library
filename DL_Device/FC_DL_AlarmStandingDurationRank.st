(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmStandingDurationRank
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·常驻报警
 * 功能 (Function)       :
 *   常驻报警按持续时长排序取 TopN：返回最长的那条的序号与时长，并统计超过 24 h 的条数。
 *   为什么单独做“常驻”而不是复用滋扰评分：常驻报警（standing）与频繁抖动（chattering）
 *   是两种病灶。前者是“没人管”，后者是“阈值没调”。ISA-18.2 要求常驻 >24 h 的报警
 *   单列清单，因为它们占了画面却不再提供信息，是操作员麻木的主因。
 *   只做一次线性扫描取最大，不做全排序：要的是“最该先处理哪一条”，不是完整榜单。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；ISA-18.2 第 11.3 节（常驻报警与陈旧报警）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : nCnt 与 nTop 越界返回 FALSE；时长为负视为无效样本并计入 nBad
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCnt          : INT                      ｜ 报警条数（1..32）
// [IN  ] aDurH         : ARRAY[0..31] OF REAL     ｜ 各条已持续小时数
// [IN  ] nTop          : INT                      ｜ 取前几名（1..8）
// [OUT ] nTopIdx       : INT                      ｜ 最长那条的序号（0 基）
// [OUT ] fTopDurH      : REAL                     ｜ 最长持续小时
// [OUT ] nOver24h      : INT                      ｜ 超过 24 h 的条数
// [OUT ] nBad          : INT                      ｜ 负时长等无效样本条数
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: fTopDurH = max(aDurH)；nOver24h = #{d | d > 24}
// 调用示例 / usage:
//   bOk := FC_DL_AlarmStandingDurationRank(nCnt := 12, aDurH := aStand,
//            nTop := 1, nTopIdx => nIdx, fTopDurH => fMax, nOver24h => nC24, nBad => nBad, bOk => bV);
//   // 12 条里有 3 条超 24 h、最长 61.5 h（序号 7）→ 先处理第 7 条
// 扫描周期 / scan:  每小时轮询一次；纯函数，输入由报警归档表在本周期内组装
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmStandingDurationRank : BOOL
VAR_INPUT
    nCnt           : INT;
    aDurH          : ARRAY[0..31] OF REAL;
    nTop           : INT;
END_VAR
VAR_OUTPUT
    nTopIdx        : INT;
    fTopDurH       : REAL;
    nOver24h       : INT;
    nBad           : INT;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    fMax           : REAL;
END_VAR
bOk := FALSE; nTopIdx := 0; fTopDurH := 0.0; nOver24h := 0; nBad := 0;
IF (nCnt < 1) OR (nCnt > 32) OR (nTop < 1) OR (nTop > 8) THEN
    FC_DL_AlarmStandingDurationRank := FALSE;
    RETURN;
END_IF;

fMax := -1.0;
FOR i := 0 TO nCnt - 1 DO
    IF aDurH[i] < 0.0 THEN
        nBad := nBad + 1;
    ELSE
        IF aDurH[i] > 24.0 THEN
            nOver24h := nOver24h + 1;
        END_IF;
        IF aDurH[i] > fMax THEN
            fMax := aDurH[i];
            nTopIdx := i;
        END_IF;
    END_IF;
END_FOR;

// 全是无效样本时给 0，不返回负值
IF fMax < 0.0 THEN
    fTopDurH := 0.0;
ELSE
    fTopDurH := fMax;
END_IF;

bOk := TRUE;
FC_DL_AlarmStandingDurationRank := bOk;
END_FUNCTION
