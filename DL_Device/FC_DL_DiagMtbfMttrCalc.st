(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagMtbfMttrCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·可靠性指标
 * 功能 (Function)       :
 *   MTBF/MTTR/可用度核算：MTBF 用运行小时除以失效次数，MTTR 用修复小时除以次数。
 *   分母必须是“失效次数”而不是“失效件数”：一次故障换两个件仍是一次停机，
 *   按件数除会把 MTBF 算低一半，维修资源规划随之失真。
 *   挂起（未修复）的故障单独计数并置 bSuspect：把它们算进分母会让 MTBF 虚低，
 *   不算又会让可用度虚高，所以只标记不参与计算。
 *   可用度用 MTBF/(MTBF+MTTR)，这是稳态可用度，不适用于单台设备的短期预测。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；ISO 14224（设备可靠性与维护数据）、IEC 60300-3-3（寿命周期成本）、SEMI E10（设备可用性定义，参考）、GB/T 21562（可靠性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；运行小时 ≤0 或次数为负返回 FALSE；挂起故障不计入分母
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nFailures     : INT                      ｜ 区间内已修复失效次数（>0）
// [IN  ] fRunHours     : REAL                     ｜ 区间内运行小时
// [IN  ] fRepairHours  : REAL                     ｜ 区间内累计修复停机小时
// [IN  ] nSuspended    : INT                      ｜ 未修复（挂起）故障数
// [OUT ] fMtbf_h       : REAL                     ｜ 平均无故障时间 h
// [OUT ] fMttr_h       : REAL                     ｜ 平均修复时间 h
// [OUT ] fAvailability : REAL                     ｜ 稳态可用度 %
// [OUT ] bSuspect      : BOOL                     ｜ 存在挂起故障，指标需复核
// 计算口径 / formula: MTBF=run/fail；MTTR=repair/fail；A=MTBF/(MTBF+MTTR)×100
// 调用示例 / usage:
//   bOk := FC_DL_DiagMtbfMttrCalc(nFailures := 4, fRunHours := 2000.0,
//            fRepairHours := 26.0, nSuspended := 1, fMtbf_h => fMb,
//            fMttr_h => fMt, fAvailability => fA, bSuspect => bS);
//   // MTBF = 500 h；MTTR = 6.5 h；A = 500/506.5 = 98.7%
//   // 另有 1 个挂起故障 → bSuspect，真实可用度会低于 98.7%，不能直接对外报
// 扫描周期 / scan:  每月或每季度核算一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagMtbfMttrCalc : BOOL
VAR_INPUT
    nFailures      : INT;
    fRunHours      : REAL;
    fRepairHours   : REAL;
    nSuspended     : INT;
END_VAR
VAR_OUTPUT
    fMtbf_h        : REAL;
    fMttr_h        : REAL;
    fAvailability  : REAL;
    bSuspect       : BOOL;
END_VAR
VAR
    fMb            : REAL;
    fMt            : REAL;
END_VAR
FC_DL_DiagMtbfMttrCalc := FALSE;
fMtbf_h := 0.0; fMttr_h := 0.0; fAvailability := 0.0; bSuspect := FALSE;

// 段 1｜输入域
IF nFailures < 1 THEN
    RETURN;
END_IF;
IF (fRunHours <= 0.0) OR (fRepairHours < 0.0) THEN
    RETURN;
END_IF;
IF nSuspended < 0 THEN
    RETURN;
END_IF;

// 段 2｜MTBF / MTTR：分母是失效次数不是件数
fMb := fRunHours / INT_TO_REAL(nFailures);
fMt := fRepairHours / INT_TO_REAL(nFailures);
fMtbf_h := fMb;
fMttr_h := fMt;

// 段 3｜稳态可用度
IF (fMb + fMt) > 0.0 THEN
    fAvailability := fMb / (fMb + fMt) * 100.0;
END_IF;

// 段 4｜挂起故障只标记，不进分母（进了会虚低，不进会虚高）
IF nSuspended > 0 THEN
    bSuspect := TRUE;
END_IF;
FC_DL_DiagMtbfMttrCalc := TRUE;
END_FUNCTION
