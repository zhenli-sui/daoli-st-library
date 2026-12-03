(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumTabWeldOffsetCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 极耳焊接）
 * 功能 (Function)       : 极耳（tab）焊接位置错位率与有效焊接面积核算。极耳是
 *                         电芯唯一的大电流通道，焊接位置偏了不会立刻失效，但会让
 *                         有效熔接面积下降——错位 1 mm 于 3 mm 宽的极耳上，有效
 *                         面积只剩三分之二，内阻上升、快充时局部发热，化成后
 *                         内阻分档才发现，此时整批已装配完成。
 *                         所以判据必须用"错位量占极耳宽度的比例"，而不是绝对毫米数：
 *                         极耳宽度随型号从 2 mm 到 8 mm 不等，用绝对量判会把宽极耳
 *                         判得过严、窄极耳判得过松。
 *                         超过 25% 判 2 级（有效面积不足、内阻与温升不可接受），
 *                         12.5%~25% 判 1 级（焊缝强度裕度不足）。另外给出"焊接
 *                         有效宽度"，供与工艺卡的熔接宽度下限直接比对——这是
 *                         结构强度校核量，与错位率是两个口径，不能互相替代。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》
 *                         极耳超声波焊接章、GB/T 31467 动力电池包与系统（连接
 *                         可靠性）；比例判据与有效宽度换算为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 位置与宽度 mm，错位率 %，面积 mm²。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTabPosActualMm : REAL ｜ 极耳实测中心位置 mm
// [IN   ] rTabPosTargetMm : REAL ｜ 极耳目标中心位置 mm
// [IN   ] rTabWidthMm     : REAL ｜ 极耳宽度 mm
// [IN   ] rWeldLenMm      : REAL ｜ 焊缝长度 mm（沿极耳纵向）
// [IN   ] rMinWeldWidthMm : REAL ｜ 最小有效焊接宽度 mm（工艺卡下限）
// [OUT  ] rOffsetMm      : REAL ｜ 错位量 mm（绝对值）
// [OUT  ] rOffsetPct     : REAL ｜ 错位率 %（占极耳宽度）
// [OUT  ] rEffWeldWidthMm: REAL ｜ 有效焊接宽度 mm
// [OUT  ] rEffWeldAreaMm2: REAL ｜ 有效焊接面积 mm²
// [OUT  ] nLevel         : INT  ｜ 0 合格 1 裕度不足 2 超限或入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 错位率 %       : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   错位量 = |实测 − 目标|；错位率 = 错位量/极耳宽度×100
//   有效宽度 = 极耳宽度 − 错位量（下限 0）；有效面积 = 有效宽度×焊缝长度
// 调用示例 / usage:
//   rP := FC_DL_LithiumTabWeldOffsetCalc(rTabPosActualMm := 15.6, rTabPosTargetMm := 15.0,
//           rTabWidthMm := 4.0, rWeldLenMm := 22.0, rMinWeldWidthMm := 3.0,
//           rOffsetMm => rOm, rOffsetPct => rOp, rEffWeldWidthMm => rEw,
//           rEffWeldAreaMm2 => rEa, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每次焊接后视觉检测；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，ABS 为标准内建
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumTabWeldOffsetCalc : REAL
VAR_INPUT
    rTabPosActualMm : REAL;   // 实测位置 [mm] / Actual tab position [mm]
    rTabPosTargetMm : REAL;   // 目标位置 [mm] / Target tab position [mm]
    rTabWidthMm     : REAL;   // 极耳宽度 [mm] / Tab width [mm]
    rWeldLenMm      : REAL;   // 焊缝长度 [mm] / Weld length [mm]
    rMinWeldWidthMm : REAL;   // 最小焊接宽度 [mm] / Min weld width [mm]
END_VAR
VAR_OUTPUT
    rOffsetMm       : REAL;   // 错位量 [mm] / Offset [mm]
    rOffsetPct      : REAL;   // 错位率 [%] / Offset ratio [%]
    rEffWeldWidthMm : REAL;   // 有效宽度 [mm] / Effective weld width [mm]
    rEffWeldAreaMm2 : REAL;   // 有效面积 [mm2] / Effective weld area [mm2]
    nLevel          : INT;    // 等级 / Level
    bBad            : BOOL;   // 非法 / Bad
END_VAR
VAR
    rD : REAL;   // 差值 [mm] / Difference [mm]
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_PCT_1 : REAL := 12.5;     // 一级错位率 [%] / Level-1 offset ratio [%]
    DL_PCT_2 : REAL := 25.0;     // 二级错位率 [%] / Level-2 offset ratio [%]
END_VAR

// 段 1｜预置
FC_DL_LithiumTabWeldOffsetCalc := -1.0;
rOffsetMm := 0.0;
rOffsetPct := 0.0;
rEffWeldWidthMm := 0.0;
rEffWeldAreaMm2 := 0.0;
nLevel := 0;
bBad := FALSE;
rD := 0.0;

// 段 2｜非有限拦截
IF NOT (rTabPosActualMm > -DL_BIG AND rTabPosActualMm < DL_BIG)
   OR NOT (rTabPosTargetMm > -DL_BIG AND rTabPosTargetMm < DL_BIG)
   OR NOT (rTabWidthMm > -DL_BIG AND rTabWidthMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rWeldLenMm > -DL_BIG AND rWeldLenMm < DL_BIG)
   OR NOT (rMinWeldWidthMm > -DL_BIG AND rMinWeldWidthMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rTabWidthMm <= DL_EPS) OR (rWeldLenMm <= DL_EPS) THEN
    bBad := TRUE;   // 极耳宽或焊缝长为零，比例与面积无定义
    nLevel := 2;
    RETURN;
END_IF;
IF rMinWeldWidthMm < 0.0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜错位量与错位率（比例判据，不随极耳宽度漂移）
rD := rTabPosActualMm - rTabPosTargetMm;
rOffsetMm := ABS(rD);
rOffsetPct := rOffsetMm / rTabWidthMm * 100.0;

// 段 5｜有效焊接宽度与面积（错位超过全宽即无有效熔接）
rEffWeldWidthMm := rTabWidthMm - rOffsetMm;
IF rEffWeldWidthMm < 0.0 THEN
    rEffWeldWidthMm := 0.0;
END_IF;
rEffWeldAreaMm2 := rEffWeldWidthMm * rWeldLenMm;

// 段 6｜判级：比例超限，或有效宽度低于工艺卡（结构强度口径）
IF (rOffsetPct > DL_PCT_2) OR (rEffWeldAreaMm2 <= 0.0) THEN
    nLevel := 2;
ELSIF (rOffsetPct > DL_PCT_1) OR (rEffWeldWidthMm < rMinWeldWidthMm) THEN
    nLevel := 1;
END_IF;

FC_DL_LithiumTabWeldOffsetCalc := rOffsetPct;
END_FUNCTION
