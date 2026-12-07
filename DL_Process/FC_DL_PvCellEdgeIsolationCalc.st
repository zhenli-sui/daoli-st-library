(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellEdgeIsolationCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片湿法 / 边缘隔离）
 * 功能 (Function)       : 边缘隔离（去边 / 刻蚀）效果的双条件判定。隔离的作用是
 *                         切断发射极与基区的边缘短路通道，判它够不够，必须同时
 *                         看"宽度"与"深度"两个几何量，再看一个电学量（反向漏电）。
 *                         只看宽度是常见错法：宽度够但深度没超过结深，边缘通道
 *                         仍然连通，漏电照样超标；只看漏电也不够，因为漏电是整片
 *                         的统计结果，局部未刻穿会被大片并联掩盖。
 *                         所以本件把"深度 > 结深"作为硬条件（不满足直接判废，
 *                         与宽度无关），宽度与漏电各自判级后取严。深度余量小于
 *                         0.5 µm 时虽然刻穿了，但工艺波动就会打穿，给 1 级提示。
 *                         漏电判据用反向偏压下的 µA 级电流，其温度敏感（每升
 *                         10 K 约翻倍），所以调用方必须保证在同温度窗口内比较，
 *                         本件不做温度归一——归一需要真实激活能，猜一个反而更糟。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         去边刻蚀与边缘短路章、IEC 60904-1 IV 测试条件；
 *                         深度-宽度-漏电三条件判定为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 宽度/深度/结深 µm，漏电 µA。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rIsoWidthUm   : REAL ｜ 实测隔离宽度 µm
// [IN   ] rTargetWidthUm: REAL ｜ 要求隔离宽度 µm
// [IN   ] rIsoDepthUm   : REAL ｜ 实测刻蚀深度 µm
// [IN   ] rJunctionDepth: REAL ｜ 扩散结深 µm
// [IN   ] rLeakUa       : REAL ｜ 反向漏电 µA
// [IN   ] rLeakLimitUa  : REAL ｜ 漏电限值 µA
// [OUT  ] rDepthMarginUm: REAL ｜ 深度余量 µm
// [OUT  ] rWidthRatio   : REAL ｜ 宽度达标率 %（实测/要求）
// [OUT  ] nLevel        : INT  ｜ 0 合格 1 边缘 2 不合格或入参非法
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [OUT  ] bPunchThrough : BOOL ｜ 未刻穿（深度≤结深）
// [RET  ] 宽度达标率 %  : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   深度余量 = 刻蚀深度 − 结深；余量 ≤0 判未刻穿（硬条件）
//   宽度达标率 = 实测宽度/要求宽度×100
//   三条件取严判级：未刻穿或宽度不足或漏电超限 → 2 级
// 调用示例 / usage:
//   rW := FC_DL_PvCellEdgeIsolationCalc(rIsoWidthUm := 1.2, rTargetWidthUm := 1.0,
//           rIsoDepthUm := 1.1, rJunctionDepth := 0.35, rLeakUa := 0.8,
//           rLeakLimitUa := 2.0, rDepthMarginUm => rDm, rWidthRatio => rWr,
//           nLevel => nLv, bBad => bB, bPunchThrough => bPt);
// 扫描周期 / 事件触发（每批抽测；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，无浮点特殊值依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellEdgeIsolationCalc : REAL
VAR_INPUT
    rIsoWidthUm    : REAL;   // 隔离宽度 [um] / Isolation width [um]
    rTargetWidthUm : REAL;   // 要求宽度 [um] / Required width [um]
    rIsoDepthUm    : REAL;   // 刻蚀深度 [um] / Etch depth [um]
    rJunctionDepth : REAL;   // 结深 [um] / Junction depth [um]
    rLeakUa        : REAL;   // 反向漏电 [uA] / Reverse leakage [uA]
    rLeakLimitUa   : REAL;   // 漏电限值 [uA] / Leakage limit [uA]
END_VAR
VAR_OUTPUT
    rDepthMarginUm : REAL;   // 深度余量 [um] / Depth margin [um]
    rWidthRatio    : REAL;   // 宽度达标率 [%] / Width ratio [%]
    nLevel         : INT;    // 等级 / Level
    bBad           : BOOL;   // 非法 / Bad
    bPunchThrough  : BOOL;   // 未刻穿 / Not through junction
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_MARGIN : REAL := 0.5;      // 深度余量下限 [um] / Minimum depth margin [um]
    DL_NEAR   : REAL := 1.1;      // 宽度余量系数 [-] / Width margin factor
END_VAR

// 段 1｜预置
FC_DL_PvCellEdgeIsolationCalc := -1.0;
rDepthMarginUm := 0.0;
rWidthRatio := 0.0;
nLevel := 0;
bBad := FALSE;
bPunchThrough := FALSE;

// 段 2｜非有限拦截
IF NOT (rIsoWidthUm > -DL_BIG AND rIsoWidthUm < DL_BIG)
   OR NOT (rTargetWidthUm > -DL_BIG AND rTargetWidthUm < DL_BIG)
   OR NOT (rIsoDepthUm > -DL_BIG AND rIsoDepthUm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rJunctionDepth > -DL_BIG AND rJunctionDepth < DL_BIG)
   OR NOT (rLeakUa > -DL_BIG AND rLeakUa < DL_BIG)
   OR NOT (rLeakLimitUa > -DL_BIG AND rLeakLimitUa < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rTargetWidthUm <= DL_EPS) OR (rLeakLimitUa <= 0.0) THEN
    bBad := TRUE;   // 要求值为零，达标率与判级都无意义
    nLevel := 2;
    RETURN;
END_IF;
IF (rIsoWidthUm <= 0.0) OR (rIsoDepthUm <= 0.0) THEN
    bBad := TRUE;   // 宽度或深度为零：根本没刻，属设备/数据异常
    nLevel := 2;
    RETURN;
END_IF;
IF rJunctionDepth <= 0.0 THEN
    bBad := TRUE;   // 结深为零说明扩散未做，前道顺序错
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜深度条件（硬条件，先判）
rDepthMarginUm := rIsoDepthUm - rJunctionDepth;
IF rDepthMarginUm <= 0.0 THEN
    bPunchThrough := TRUE;   // 未刻穿：边缘通道连通，与宽度无关直接判废
    nLevel := 2;
END_IF;

// 段 5｜宽度达标率（只作比值，不在此处夹到 100，便于看超宽）
rWidthRatio := rIsoWidthUm / rTargetWidthUm * 100.0;

// 段 6｜三条件取严：宽度不足、宽度过宽（浪费受光面积）、漏电超限
IF rIsoWidthUm < rTargetWidthUm THEN
    nLevel := 2;
ELSIF rIsoWidthUm > rTargetWidthUm * DL_NEAR THEN
    IF nLevel < 1 THEN
        nLevel := 1;   // 过宽挤占受光面积，短路电流受损
    END_IF;
END_IF;
IF rLeakUa > rLeakLimitUa THEN
    nLevel := 2;
ELSIF rLeakUa > rLeakLimitUa * 0.8 THEN
    IF nLevel < 1 THEN
        nLevel := 1;
    END_IF;
END_IF;
IF (rDepthMarginUm > 0.0) AND (rDepthMarginUm < DL_MARGIN) THEN
    IF nLevel < 1 THEN
        nLevel := 1;   // 余量太小，工艺波动即打穿
    END_IF;
END_IF;

FC_DL_PvCellEdgeIsolationCalc := rWidthRatio;
END_FUNCTION
