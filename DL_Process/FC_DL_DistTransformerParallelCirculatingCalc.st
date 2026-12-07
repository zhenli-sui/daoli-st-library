(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistTransformerParallelCirculatingCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（并列运行）
 * 功能 (Function)       :
 *   两台配电变压器并列运行时的负载分配与变比差引起的环流估算。
 *   并列的前提是「阻抗电压相近、变比相同、接线组别一致」，工程上常因一台大修换了
 *   不同厂家的变压器就破了这个前提：负载不是按容量分，而是按「容量/阻抗电压」分，
 *   小 uk 的那台先满载；变比不一致还会在没有负荷时就有环流，白发热。
 *   本件把这两件事分开算，给出分配百分比、环流容量与并列可行性判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 1094.1（并列运行条件）、
 *                         DL/T 572 电力变压器运行规程（并列条件与环流限值）、
 *                         《工业与民用配电设计手册》第四版 变压器并列负载分配章；
 *                         公式按公开定义自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 容量 kVA、阻抗电压 %、总负载 kVA、电压 kV、变比差 %（正=1 号偏高）；
 *                         环流按容量（kVA）给出，便于直接与单台容量比；
 *                         本件不含相位差（接线组别不一致会产生 30 度差，属禁止并列，不建模）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   分配系数 ∝ S/uk（阻抗电压越小分得越多）
//   share1 = (S1/uk1) / (S1/uk1 + S2/uk2)
//   Z1 = uk1/100 * V^2 / S1            折算阻抗 [Ohm]
//   Ic = (dU%/100 * V) / (Z1 + Z2)     环流 [kA]，V 单位 kV
//   Sc = Ic * V * 1000                 环流视在容量 [kVA]
//   判据：|dU%| <= 0.5 且 |uk1-uk2|/min(uk) <= 10% 且 两台均不过载 → 可并列
// 调用示例 / usage:
//   bOk := FC_DL_DistTransformerParallelCirculatingCalc(rS1Kva := 1250.0, rUk1Pct := 6.0,
//           rS2Kva := 800.0, rUk2Pct := 6.3, rTotalKva := 1600.0, rVKv := 0.4,
//           rRatioDiffPct := 0.2, rShare1Pct => rP1, rShare2Pct => rP2,
//           rCircKva => rCir, bBothOk => bNo, bParallelAllowed => bAllow);
// 扫描周期 / 10 s（并列运行方式统计；变比差来自铭牌，一般不变）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistTransformerParallelCirculatingCalc : BOOL
VAR_INPUT
    rS1Kva        : REAL;  // 1 号容量 [kVA]
    rUk1Pct       : REAL;  // 1 号阻抗电压 [%]
    rS2Kva        : REAL;  // 2 号容量 [kVA]
    rUk2Pct       : REAL;  // 2 号阻抗电压 [%]
    rTotalKva     : REAL;  // 并列总负载 [kVA]
    rVKv          : REAL;  // 低压侧电压 [kV]
    rRatioDiffPct : REAL;  // 变比差 [%]，正 = 1 号二次电压偏高
END_VAR
VAR_OUTPUT
    rShare1Pct       : REAL;  // 1 号应承担 [%]
    rShare2Pct       : REAL;  // 2 号应承担 [%]
    rLoad1Kva        : REAL;  // 1 号实际负载 [kVA]
    rLoad2Kva        : REAL;  // 2 号实际负载 [kVA]
    rCircKva         : REAL;  // 环流视在容量 [kVA]
    bBothOk          : BOOL;  // TRUE = 两台均未过载
    bParallelAllowed : BOOL;  // TRUE = 满足并列三条件（变比差/uk 差/容量比）
END_VAR
VAR CONSTANT
    DL_UKDIFFMAX : REAL := 10.0;   // 阻抗电压相对差上限 [%]
    DL_UDIFFMAX  : REAL := 0.5;    // 变比差上限 [%]
    DL_CAPRATIO  : REAL := 3.0;    // 容量比上限（GB/T 1094 惯例 1:3）
    DL_100       : REAL := 100.0;
    DL_EPS       : REAL := 0.0001;
END_VAR
VAR
    rW1   : REAL;
    rW2   : REAL;
    rWt   : REAL;
    rZ1   : REAL;
    rZ2   : REAL;
    rUkMin: REAL;
END_VAR

// 段 1｜预置
rShare1Pct := 0.0;
rShare2Pct := 0.0;
rLoad1Kva := 0.0;
rLoad2Kva := 0.0;
rCircKva := 0.0;
bBothOk := FALSE;
bParallelAllowed := FALSE;

IF (rS1Kva > DL_EPS) AND (rS2Kva > DL_EPS) AND (rUk1Pct > DL_EPS) AND (rUk2Pct > DL_EPS) THEN
    // 段 2｜按 容量/阻抗电压 分配
    rW1 := rS1Kva / rUk1Pct;
    rW2 := rS2Kva / rUk2Pct;
    rWt := rW1 + rW2;
    rShare1Pct := rW1 / rWt * DL_100;
    rShare2Pct := rW2 / rWt * DL_100;
    rLoad1Kva := rTotalKva * rShare1Pct / DL_100;
    rLoad2Kva := rTotalKva * rShare2Pct / DL_100;
    bBothOk := (rLoad1Kva <= rS1Kva) AND (rLoad2Kva <= rS2Kva);

    // 段 3｜变比差环流（无负荷时也存在的「空转电流」）
    IF rVKv > DL_EPS THEN
        rZ1 := rUk1Pct / DL_100 * rVKv * rVKv / (rS1Kva / 1000.0);
        rZ2 := rUk2Pct / DL_100 * rVKv * rVKv / (rS2Kva / 1000.0);
        IF (rZ1 + rZ2) > DL_EPS THEN
            rCircKva := (ABS(rRatioDiffPct) / DL_100 * rVKv) / (rZ1 + rZ2) * rVKv * 1000.0;
        END_IF;
    END_IF;

    // 段 4｜并列可行性（三条件全满足才算允许，任一破则必须分列运行）
    IF rUk1Pct <= rUk2Pct THEN
        rUkMin := rUk1Pct;
    ELSE
        rUkMin := rUk2Pct;
    END_IF;
    bParallelAllowed := (ABS(rRatioDiffPct) <= DL_UDIFFMAX)
                        AND ((ABS(rUk1Pct - rUk2Pct) / rUkMin * DL_100) <= DL_UKDIFFMAX)
                        AND (MAX(rS1Kva, rS2Kva) / MIN(rS1Kva, rS2Kva) <= DL_CAPRATIO);
END_IF;

FC_DL_DistTransformerParallelCirculatingCalc := bParallelAllowed;
END_FUNCTION
