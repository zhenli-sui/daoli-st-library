(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassOpticalDistortionCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（光学变形）
 * 功能 (Function)       : 光学变形双判：① 斑马角法（GB 11614 综合判据，成品级）；
 *                         ② 辊子波纹斜率（成因级，可在锡槽/退火窑内在线测，早于成品暴露）。
 *                         两者不可互替：斑马角是"看得见的结果"，滞后一整条线；波纹斜率是
 *                         "正在恶化的原因"，可用于闭环。故同时输出，成因超限时把综合等级
 *                         上调一级，实现"在成品不合格前先报警"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 11614《平板玻璃》光学变形（斑马角）
 *                         与辊子波纹（波长/波幅）技术要求；双判据联动为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；刻意不用三角函数，
 *                         以正切阈值比较替代反算角度，避免平台 ATAN 实现差异。
 * 接口约定 (Contract)   : 角度 °，波幅/波长 mm；斜率无量纲。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rZebraDeg      : REAL ｜ 实测斑马角 °（越大越好，建筑级要求 >=50）
// [IN   ] rRippleRiseMm  : REAL ｜ 辊子波纹波幅（峰谷值） mm
// [IN   ] rRippleSpanMm  : REAL ｜ 辊子波纹波长 mm
// [OUT  ] rTanRipple     : REAL ｜ 波纹斜率（2×波幅/波长）无量纲
// [OUT  ] nLevel         : INT  ｜ 0 合格 1 关注 2 不合格
// [OUT  ] bRippleBad     : BOOL ｜ 波纹成因超限
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 斑马角         : REAL ｜ °，非法时返回 -1.0
// 计算口径 / formula: 斜率=2·h/λ（峰到谷的斜率跨度，非单侧斜率）；斑马角阈值 50/40
// 调用示例 / usage:
//   rZ := FC_DL_GlassOpticalDistortionCalc(rZebraDeg := 53.0, rRippleRiseMm := 0.02,
//           rRippleSpanMm := 30.0, rTanRipple => rTn, nLevel => nLv,
//           bRippleBad => bRb, bBad => bB);
// 扫描周期 / 事件触发（成品抽检每片一次；锡槽在线波纹每 30 s 一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；无色滤光/超白玻璃阈值不同，须另配参数表
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassOpticalDistortionCalc : REAL
VAR_INPUT
    rZebraDeg     : REAL;   // 斑马角 [deg] / Zebra angle [deg]
    rRippleRiseMm : REAL;   // 波纹波幅 [mm] / Ripple peak-to-valley [mm]
    rRippleSpanMm : REAL;   // 波纹波长 [mm] / Ripple wavelength [mm]
END_VAR
VAR_OUTPUT
    rTanRipple : REAL;   // 波纹斜率 [-] / Ripple slope [-]
    nLevel     : INT;    // 等级 / Level
    bRippleBad : BOOL;   // 波纹超限 / Ripple out of limit
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_BIG       : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS       : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_ZEBRA_OK  : REAL := 50.0;     // 斑马角合格 [deg] / Zebra pass [deg]
    DL_ZEBRA_MIN : REAL := 40.0;     // 斑马角底线 [deg] / Zebra floor [deg]
    DL_TAN_WARN  : REAL := 8.0E-4;   // 波纹斜率关注 [-] / Ripple slope watch
    DL_TAN_MAX   : REAL := 1.2E-3;   // 波纹斜率上限 [-] / Ripple slope limit
END_VAR

// 段 1｜预置
FC_DL_GlassOpticalDistortionCalc := -1.0;
rTanRipple := 0.0;
nLevel := 0;
bRippleBad := FALSE;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rZebraDeg > -DL_BIG AND rZebraDeg < DL_BIG)
   OR NOT (rRippleRiseMm > -DL_BIG AND rRippleRiseMm < DL_BIG)
   OR NOT (rRippleSpanMm > -DL_BIG AND rRippleSpanMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：波长为分母须为正；波幅与角度不得为负
IF rRippleSpanMm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rRippleRiseMm < 0.0) OR (rZebraDeg < 0.0) OR (rZebraDeg > 90.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜波纹斜率（波幅按峰谷值给，故斜率跨度为峰到谷 = 2h/λ）
rTanRipple := 2.0 * rRippleRiseMm / rRippleSpanMm;

// 段 5｜主判：斑马角（数值越大光学变形越小）
IF rZebraDeg >= DL_ZEBRA_OK THEN
    nLevel := 0;
ELSIF rZebraDeg >= DL_ZEBRA_MIN THEN
    nLevel := 1;
ELSE
    nLevel := 2;
END_IF;

// 段 6｜副判：波纹成因，超限时上调一级（成因已坏，成品迟早坏）
IF rTanRipple > DL_TAN_MAX THEN
    bRippleBad := TRUE;
    nLevel := 2;
ELSIF rTanRipple > DL_TAN_WARN THEN
    bRippleBad := TRUE;
    IF nLevel < 1 THEN
        nLevel := 1;
    END_IF;
END_IF;

FC_DL_GlassOpticalDistortionCalc := rZebraDeg;
END_FUNCTION
