(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFaultIsolationRank
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·故障隔离
 * 功能 (Function)       :
 *   故障隔离候选排序：按 先验×似然/测试代价 给候选原因打分，取最高分作为下一步测试对象。
 *   为什么除代价：隔离测试要停机或加激励，代价高的测试即使信息量大也不该先做，
 *   工程上“先做便宜且能排除一半的测试”比“做一次贵但精确的测试”收敛更快。
 *   先验与似然都由 FMEA/历史故障率给，本件只做归一与排序，不猜概率。
 *   bTie 在最高分与次高分差 <5% 时置真，提示“两个候选并列，需补充测点”，
 *   并列时强行排序会让维修工按错误的顺序拆设备，损失比不做还大。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（故障率数据）、故障隔离的贝叶斯排序（MIL-STD-2165 测试性大纲第 5 章）、GB/T 21109
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；候选数或代价越界返回 FALSE；打分按 prior×likelihood/cost 归一
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCand         : INT                      ｜ 候选原因数 2..8
// [IN  ] aPrior        : ARRAY[0..7] OF REAL      ｜ 先验概率（0~1，可不归一）
// [IN  ] aLikelihood   : ARRAY[0..7] OF REAL      ｜ 该原因下观测到当前征兆的似然（0~1）
// [IN  ] aCost         : ARRAY[0..7] OF REAL      ｜ 隔离测试代价（相对值 >0）
// [OUT ] nBestIdx      : INT                      ｜ 首选候选索引
// [OUT ] fBestScore    : REAL                     ｜ 首选得分（0~1 归一）
// [OUT ] fSecondScore  : REAL                     ｜ 次选得分
// [OUT ] bTie          : BOOL                     ｜ 首末两选差 <5%（并列，需补测点）
// 计算口径 / formula: score_i = prior_i×like_i/cost_i；归一 score/max；tie: (max−second)/max<0.05
// 调用示例 / usage:
//   bOk := FC_DL_DiagFaultIsolationRank(nCand := 3, aPrior := aP, aLikelihood := aL,
//            aCost := aC, nBestIdx => nB, fBestScore => fBs,
//            fSecondScore => fSs, bTie => bT);
//   // 候选 [阀卡涩 0.4/0.8/2.0]、[信号断线 0.3/0.9/0.5]、[量程错 0.2/0.2/0.3]
//   // 得分 0.16 / 0.54 / 0.133 → 首选“信号断线”（便宜且似然高），先查线再拆阀
// 扫描周期 / scan:  诊断请求时调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagFaultIsolationRank : BOOL
VAR_INPUT
    nCand          : INT;
    aPrior         : ARRAY[0..7] OF REAL;
    aLikelihood    : ARRAY[0..7] OF REAL;
    aCost          : ARRAY[0..7] OF REAL;
END_VAR
VAR_OUTPUT
    nBestIdx       : INT;
    fBestScore     : REAL;
    fSecondScore   : REAL;
    bTie           : BOOL;
END_VAR
VAR
    i              : INT;
    fMax           : REAL;
    fSec           : REAL;
    fV             : REAL;
    nB             : INT;
    fP             : REAL;
    fL             : REAL;
    fC             : REAL;
END_VAR
FC_DL_DiagFaultIsolationRank := FALSE;
nBestIdx := -1; fBestScore := 0.0; fSecondScore := 0.0; bTie := FALSE;

// 段 1｜输入域
IF (nCand < 2) OR (nCand > 8) THEN
    RETURN;
END_IF;

// 段 2｜逐个打分：先验×似然/代价
fMax := -1.0;
fSec := -1.0;
nB := -1;
FOR i := 0 TO nCand - 1 DO
    fP := aPrior[i];
    fL := aLikelihood[i];
    fC := aCost[i];
    IF (fP < 0.0) OR (fP > 1.0) OR (fL < 0.0) OR (fL > 1.0) OR (fC <= 0.0) THEN
        RETURN;
    END_IF;
    fV := fP * fL / fC;
    IF fV > fMax THEN
        fSec := fMax;
        fMax := fV;
        nB := i;
    ELSIF fV > fSec THEN
        fSec := fV;
    END_IF;
END_FOR;

// 段 3｜归一与并列判定
IF fMax <= 0.0 THEN
    RETURN;
END_IF;
nBestIdx := nB;
fBestScore := 1.0;
IF fSec < 0.0 THEN
    fSec := 0.0;
END_IF;
fSecondScore := fSec / fMax;
IF (fMax - fSec) / fMax < 0.05 THEN
    bTie := TRUE;
END_IF;
FC_DL_DiagFaultIsolationRank := TRUE;
END_FUNCTION
