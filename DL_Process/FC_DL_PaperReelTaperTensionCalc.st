(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperReelTaperTensionCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 卷取）
 * 功能 (Function)       : 复卷（或涂布机卷取）锥度张力设定。中心卷取时卷径不断
 *                         长大，若张力恒定，外层对里层的径向压应力会随卷径平方级
 *                         累积，最终把里层压出"菊花纹"甚至塌卷；若张力随卷径大幅
 *                         衰减，外层又抱不紧，运输中松卷、跑偏。工程解法是锥度
 *                         曲线：张力按卷径比线性衰减。
 *                         公式 T = T0 × (1 − taper × (1 − d_core/d))，其中 (1 −
 *                         d_core/d) 是"相对卷绕厚度"，从 0 涨到接近 1。这里最
 *                         常见的错是把 taper 直接乘在 d_core/d 上——那样新卷起点
 *                         张力就已衰减了 taper，等于整卷张力偏低一个 taper 量，
 *                         越薄纸越明显。
 *                         锥度本身没有"正确值"：薄页纸取 10~25%，涂布纸取 5~15%，
 *                         超过 35% 外层握持不足（松卷/跑偏），低于 5% 里层压溃
 *                         风险高（尤其大卷径）。两端都给 1 级提示而非判非法。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》卷取与复卷章
 *                         锥度张力曲线；卷径比线性衰减式与双端告警为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 张力 N（或 N/m，二者需同口径），卷径 mm，锥度 %。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCenterTensionN : REAL ｜ 起始（芯部）张力设定 N
// [IN   ] rTaperPct       : REAL ｜ 锥度 %（0~60）
// [IN   ] rCoreDiaMm      : REAL ｜ 纸芯外径 mm
// [IN   ] rReelDiaMm      : REAL ｜ 当前卷径 mm
// [OUT  ] rTensionN       : REAL ｜ 当前卷径下张力 N
// [OUT  ] rDropN          : REAL ｜ 相对起始张力衰减量 N
// [OUT  ] rWrapThickRatio : REAL ｜ 相对卷绕厚度（0~1）
// [OUT  ] nLevel          : INT  ｜ 0 正常 1 锥度偏大/偏小 2 入参非法
// [OUT  ] bBad            : BOOL ｜ 入参非法
// [RET  ] 当前张力 N      : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   相对卷绕厚度 = 1 − 芯径/卷径
//   当前张力 = 起始张力 × (1 − 锥度/100 × 相对卷绕厚度)
// 调用示例 / usage:
//   rT := FC_DL_PaperReelTaperTensionCalc(rCenterTensionN := 850.0, rTaperPct := 15.0,
//           rCoreDiaMm := 152.0, rReelDiaMm := 1200.0,
//           rTensionN => rTn, rDropN => rDp, rWrapThickRatio => rWt,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 中周期（500 ms~2 s；卷径变化慢，但张力环本身需要跟手）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，输出可直接送张力给定通道
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperReelTaperTensionCalc : REAL
VAR_INPUT
    rCenterTensionN : REAL;   // 起始张力 [N] / Center tension [N]
    rTaperPct       : REAL;   // 锥度 [%] / Taper [%]
    rCoreDiaMm      : REAL;   // 芯径 [mm] / Core diameter [mm]
    rReelDiaMm      : REAL;   // 卷径 [mm] / Reel diameter [mm]
END_VAR
VAR_OUTPUT
    rTensionN       : REAL;   // 当前张力 [N] / Current tension [N]
    rDropN          : REAL;   // 衰减量 [N] / Tension drop [N]
    rWrapThickRatio : REAL;   // 相对卷绕厚度 [-] / Relative wrap thickness
    nLevel          : INT;    // 等级 / Level
    bBad            : BOOL;   // 非法 / Bad
END_VAR
VAR
    rRatio : REAL;   // 卷比 [-] / Diameter ratio
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_TP_HI  : REAL := 35.0;     // 锥度上闸 [%] / Taper upper limit [%]
    DL_TP_LO  : REAL := 5.0;      // 锥度下闸 [%] / Taper lower limit [%]
    DL_TP_MAX : REAL := 60.0;     // 锥度物理上限 [%] / Taper physical limit [%]
END_VAR

// 段 1｜预置
FC_DL_PaperReelTaperTensionCalc := -1.0;
rTensionN := 0.0;
rDropN := 0.0;
rWrapThickRatio := 0.0;
nLevel := 0;
bBad := FALSE;
rRatio := 0.0;

// 段 2｜非有限拦截
IF NOT (rCenterTensionN > -DL_BIG AND rCenterTensionN < DL_BIG)
   OR NOT (rTaperPct > -DL_BIG AND rTaperPct < DL_BIG)
   OR NOT (rCoreDiaMm > -DL_BIG AND rCoreDiaMm < DL_BIG)
   OR NOT (rReelDiaMm > -DL_BIG AND rReelDiaMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rCenterTensionN <= 0.0) OR (rCoreDiaMm <= DL_EPS) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rTaperPct < 0.0) OR (rTaperPct > DL_TP_MAX) THEN
    bBad := TRUE;   // 负锥度等于张力反向递增，锥度大于 60% 已无工程意义
    nLevel := 2;
    RETURN;
END_IF;
IF rReelDiaMm < rCoreDiaMm THEN
    bBad := TRUE;   // 卷径小于芯径：卷径信号错位（常见于换卷瞬间未刷新）
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜卷比与相对卷绕厚度
rRatio := rCoreDiaMm / rReelDiaMm;
rWrapThickRatio := 1.0 - rRatio;
IF rWrapThickRatio < 0.0 THEN
    rWrapThickRatio := 0.0;
END_IF;

// 段 5｜锥度张力（锥度乘在相对卷绕厚度上，不是乘在卷比上）
rTensionN := rCenterTensionN * (1.0 - rTaperPct / 100.0 * rWrapThickRatio);
rDropN := rCenterTensionN - rTensionN;

// 段 6｜双端告警
IF rTaperPct > DL_TP_HI THEN
    nLevel := 1;    // 外层握持不足：松卷、跑偏、端面不齐
ELSIF rTaperPct < DL_TP_LO THEN
    nLevel := 1;    // 里层压溃风险：大卷径时尤其危险
END_IF;

FC_DL_PaperReelTaperTensionCalc := rTensionN;
END_FUNCTION
