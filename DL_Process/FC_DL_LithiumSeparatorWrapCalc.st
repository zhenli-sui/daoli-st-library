(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumSeparatorWrapCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 隔膜包覆）
 * 功能 (Function)       : 隔膜相对负极的包覆余量与包覆圈数核算。隔膜是正负极之间
 *                         唯一的物理隔离，卷绕时必须比负极再宽出一圈（双侧余量），
 *                         否则卷绕错位或受压变形时隔膜边缘缩进，正负极在边缘直接
 *                         接触——这是内短路最常见的成因之一。
 *                         与 overhang 的区别：overhang 管"负极包正极"，本件管
 *                         "隔膜包负极"，是两级串联的安全边界，两级都要满足，
 *                         不能只查其中一级（查了 overhang 就以为安全，是产线
 *                         常见的盲区）。
 *                         包覆圈数按"隔膜总长/单圈周长"估算：圈数不足 2 圈时，
 *                         收尾固定与穿刺试验（nail penetration）的通过率会显著
 *                         下降；圈数过多则内阻与体积同步上升。故给窗口而不是单侧
 *                         下限。
 *                         单圈周长用卷针周长近似（卷绕初期），随卷径增长实际周长
 *                         变大，所以本件算出的圈数是偏保守值（略偏小），用于判
 *                         "是否够 2 圈"这一档足够；若需精确圈数应按螺旋积分另算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》卷绕
 *                         隔膜包覆章、GB 38031 针刺与挤压安全试验；两级包覆
 *                         串联判据与圈数窗口为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 宽度与长度 mm，圈数 圈（可带小数）。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSeparatorWidthMm : REAL ｜ 隔膜宽度 mm
// [IN   ] rAnodeWidthMm     : REAL ｜ 负极片宽度 mm
// [IN   ] rWrapMarginMinMm  : REAL ｜ 单侧最小余量 mm
// [IN   ] rSeparatorLenMm   : REAL ｜ 隔膜总长 mm
// [IN   ] rMandrelCircMm    : REAL ｜ 卷针（单圈）周长 mm
// [IN   ] rMinTurns         : REAL ｜ 最小包覆圈数 圈
// [OUT  ] rSideMarginMm    : REAL ｜ 单侧余量 mm
// [OUT  ] rTurns           : REAL ｜ 估算包覆圈数 圈
// [OUT  ] rMarginRatioPct  : REAL ｜ 余量/负极宽 %
// [OUT  ] nLevel           : INT  ｜ 0 合格 1 余量偏大或圈数偏多 2 余量不足或入参非法
// [OUT  ] bBad            : BOOL ｜ 入参非法
// [RET  ] 单侧余量 mm     : REAL ｜ 非法时返回 -999
// 计算口径 / formula:
//   单侧余量 = (隔膜宽 − 负极宽)/2；余量比例 = 单侧余量/负极宽×100
//   圈数 ≈ 隔膜总长/卷针单圈周长（保守近似）
// 调用示例 / usage:
//   rS := FC_DL_LithiumSeparatorWrapCalc(rSeparatorWidthMm := 96.5, rAnodeWidthMm := 92.5,
//           rWrapMarginMinMm := 1.2, rSeparatorLenMm := 4200.0, rMandrelCircMm := 210.0,
//           rMinTurns := 2.0, rSideMarginMm => rSm, rTurns => rTn,
//           rMarginRatioPct => rMr, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每卷抽测；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，圈数为保守估算（非螺旋积分）
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumSeparatorWrapCalc : REAL
VAR_INPUT
    rSeparatorWidthMm : REAL;   // 隔膜宽 [mm] / Separator width [mm]
    rAnodeWidthMm     : REAL;   // 负极宽 [mm] / Anode width [mm]
    rWrapMarginMinMm  : REAL;   // 最小余量 [mm] / Min margin [mm]
    rSeparatorLenMm   : REAL;   // 隔膜长 [mm] / Separator length [mm]
    rMandrelCircMm    : REAL;   // 卷针周长 [mm] / Mandrel circumference [mm]
    rMinTurns         : REAL;   // 最小圈数 [turn] / Min turns [turn]
END_VAR
VAR_OUTPUT
    rSideMarginMm   : REAL;   // 单侧余量 [mm] / Side margin [mm]
    rTurns          : REAL;   // 圈数 [turn] / Turns [turn]
    rMarginRatioPct : REAL;   // 余量比例 [%] / Margin ratio [%]
    nLevel          : INT;    // 等级 / Level
    bBad            : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_MR_HI : REAL := 6.0;      // 余量比例上限 [%] / Margin ratio upper [%]
    DL_T_HI  : REAL := 6.0;      // 圈数上限 [turn] / Turns upper limit [turn]
END_VAR

// 段 1｜预置
FC_DL_LithiumSeparatorWrapCalc := -999.0;
rSideMarginMm := 0.0;
rTurns := 0.0;
rMarginRatioPct := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rSeparatorWidthMm > -DL_BIG AND rSeparatorWidthMm < DL_BIG)
   OR NOT (rAnodeWidthMm > -DL_BIG AND rAnodeWidthMm < DL_BIG)
   OR NOT (rWrapMarginMinMm > -DL_BIG AND rWrapMarginMinMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rSeparatorLenMm > -DL_BIG AND rSeparatorLenMm < DL_BIG)
   OR NOT (rMandrelCircMm > -DL_BIG AND rMandrelCircMm < DL_BIG)
   OR NOT (rMinTurns > -DL_BIG AND rMinTurns < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rSeparatorWidthMm <= DL_EPS) OR (rAnodeWidthMm <= DL_EPS) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rSeparatorLenMm <= DL_EPS) OR (rMandrelCircMm <= DL_EPS) THEN
    bBad := TRUE;   // 隔膜长或卷针周长为零，圈数无定义
    nLevel := 2;
    RETURN;
END_IF;
IF (rWrapMarginMinMm < 0.0) OR (rMinTurns <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜单侧余量与比例
rSideMarginMm := (rSeparatorWidthMm - rAnodeWidthMm) / 2.0;
rMarginRatioPct := rSideMarginMm / rAnodeWidthMm * 100.0;

// 段 5｜圈数（保守近似：按卷针周长）
rTurns := rSeparatorLenMm / rMandrelCircMm;

// 段 6｜判级：隔膜窄于负极为硬废（正负极直接接触通道）
IF rSideMarginMm <= 0.0 THEN
    nLevel := 2;    // 隔膜未超出负极，内短路风险，判废
ELSIF rSideMarginMm < rWrapMarginMinMm THEN
    nLevel := 2;    // 余量不足工艺下限
ELSIF rTurns < rMinTurns THEN
    nLevel := 2;    // 包覆圈数不足，针刺通过率下降
ELSIF (rMarginRatioPct > DL_MR_HI) OR (rTurns > DL_T_HI) THEN
    nLevel := 1;    // 余量或圈数偏大，内阻与体积受损
END_IF;

FC_DL_LithiumSeparatorWrapCalc := rSideMarginMm;
END_FUNCTION
