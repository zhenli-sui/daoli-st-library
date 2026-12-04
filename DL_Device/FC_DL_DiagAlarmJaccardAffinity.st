(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagAlarmJaccardAffinity
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·相关性评估
 * 功能 (Function)       :
 *   由共现计数给出两条报警的关联强度：Jaccard 相似度与条件概率 P(B|A)。
 *   用途是"该不该合并/该不该做因果边"的数据依据——因果表靠人拍脑袋写，
 *   写多了抑制过度、写少了报警刷屏；有共现统计就能先量化再决定。
 *   分母为 0 时返回 0 而不是 NaN，避免上位机曲线被污染。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Jaccard 相似系数（1901）
 *                         与 ISA-18.2-2016 第 9 节报警关联分析的数据化要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与 REAL
 * 接口约定 (Contract)   : 计数须来自同一采样窗口，跨窗口混用无意义（注释已写明）
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nBoth  : 同时成立的采样次数
//   nOnlyA : 仅 A 成立的次数
//   nOnlyB : 仅 B 成立的次数
// 计算口径 / formula:
//   J = both / (both + onlyA + onlyB)
//   P(B|A) = both / (both + onlyA)
//   建议合并阈值：J >= 0.6 且 both >= 5（样本太少不下结论）
// 调用示例 / usage:
//   bOk := FC_DL_DiagAlarmJaccardAffinity(nBoth := 40, nOnlyA := 12,
//           nOnlyB := 8, rJaccard => rJ, bStrong => bS);
// 扫描周期 / 班末统计一次（事件触发，非周期）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagAlarmJaccardAffinity : BOOL
VAR_INPUT
    nBoth  : DINT;   // 共现次数
    nOnlyA : DINT;   // 仅 A
    nOnlyB : DINT;   // 仅 B
END_VAR
VAR_OUTPUT
    rJaccard  : REAL;   // 0.0..1.0
    rCondBA   : REAL;   // P(B|A) 0.0..1.0
    bStrong   : BOOL;   // J>=0.6 且样本 >=5
    bValid    : BOOL;   // 分母有效
END_VAR
VAR
    nUnion : DINT;
    nDenA  : DINT;
END_VAR

// 段 1｜预置
rJaccard := 0.0;
rCondBA := 0.0;
bStrong := FALSE;
bValid := FALSE;

// 段 2｜守卫
IF (nBoth < 0) OR (nOnlyA < 0) OR (nOnlyB < 0) THEN
    FC_DL_DiagAlarmJaccardAffinity := FALSE;
    RETURN;
END_IF;
nUnion := nBoth + nOnlyA + nOnlyB;
IF nUnion <= 0 THEN
    FC_DL_DiagAlarmJaccardAffinity := FALSE;   // 无样本，不给比例
    RETURN;
END_IF;

// 段 3｜Jaccard
rJaccard := DINT_TO_REAL(nBoth) / DINT_TO_REAL(nUnion);
bValid := TRUE;

// 段 4｜条件概率
nDenA := nBoth + nOnlyA;
IF nDenA > 0 THEN
    rCondBA := DINT_TO_REAL(nBoth) / DINT_TO_REAL(nDenA);
END_IF;

// 段 5｜结论（样本下限 5，避免 1/1 就判强相关）
IF (rJaccard >= 0.6) AND (nBoth >= 5) THEN
    bStrong := TRUE;
END_IF;
FC_DL_DiagAlarmJaccardAffinity := TRUE;
END_FUNCTION
