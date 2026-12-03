(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireStaticBalance
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（静不平衡）
 * 功能 (Function)       : 静不平衡量换算与配重块数规划。不平衡量 g·cm 除以校正半径
 *                         得需配质量（g），再按单块质量向上取整得块数，剩余残差给出
 *                         判定。块数不能简单四舍五入：取小会留下超差残差，取大则过
 *                         配重（高速时反而产生新的力偶）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18505 轮胎动平衡试验方法
 *                         与 ISO 21940-11 平衡配重折算口径；块数取整与残差判据独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TRUNC 为标准函数。
 * 接口约定 (Contract)   : 不平衡量 g·cm，半径 cm，块质量 g；残差 g·cm。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rImbGcm     : REAL ｜ 实测静不平衡量 g·cm
// [IN   ] rRadiusCm   : REAL ｜ 配重校正半径 cm
// [IN   ] rBlockG     : REAL ｜ 单块配重质量 g
// [IN   ] rLimitGcm   : REAL ｜ 允许残余不平衡 g·cm
// [OUT  ] rNeedG      : REAL ｜ 需配质量 g
// [OUT  ] nBlocks     : INT  ｜ 配重块数 块
// [OUT  ] rResidualGcm: REAL ｜ 配后残余 g·cm
// [OUT  ] nLevel      : INT  ｜ 0 合格 1 单块已够 2 需多块或超差
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 需配质量   : REAL ｜ g，非法时返回 -1.0
// 计算口径 / formula: 需配=不平衡量/半径 [g]；块数=ceil(需配/块质量)；残差=|不平衡量−块数·块质量·半径|
// 调用示例 / usage:
//   rM := FC_DL_TireStaticBalance(rImbGcm := 1450.0, rRadiusCm := 19.05, rBlockG := 20.0,
//           rLimitGcm := 260.0,
//           rNeedG => rM, nBlocks => nB, rResidualGcm => rRes, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每胎平衡试验一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；配重只做单平面，双平面动平衡须另件实现
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireStaticBalance : REAL
VAR_INPUT
    rImbGcm      : REAL;   // 不平衡量 [g*cm] / Static imbalance [g*cm]
    rRadiusCm    : REAL;   // 校正半径 [cm] / Correction radius [cm]
    rBlockG      : REAL;   // 单块质量 [g] / Balance weight per piece [g]
    rLimitGcm    : REAL;   // 残余限值 [g*cm] / Residual limit [g*cm]
END_VAR
VAR_OUTPUT
    rNeedG       : REAL;   // 需配质量 [g] / Required mass [g]
    nBlocks      : INT;    // 块数 [块] / Number of weights [-]
    rResidualGcm : REAL;   // 残余 [g*cm] / Residual imbalance [g*cm]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rQuot        : REAL;   // 商 [-] / Quotient [-]
    rBlocksR     : REAL;   // 块数实数化 [-] / Block count as real [-]
    rCorrGcm     : REAL;   // 已配不平衡 [g*cm] / Corrected imbalance [g*cm]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireStaticBalance := -1.0;
rNeedG := 0.0;
nBlocks := 0;
rResidualGcm := 0.0;
nLevel := 0;
bBad := FALSE;
rQuot := 0.0;
rBlocksR := 0.0;
rCorrGcm := 0.0;

// 段 2｜非有限拦截
IF NOT (rImbGcm > -DL_BIG AND rImbGcm < DL_BIG)
   OR NOT (rRadiusCm > -DL_BIG AND rRadiusCm < DL_BIG)
   OR NOT (rBlockG > -DL_BIG AND rBlockG < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rLimitGcm > -DL_BIG AND rLimitGcm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：半径与块质量作分母须正；不平衡量取绝对值（相角信息不进本件）
IF rRadiusCm <= DL_EPS OR rBlockG <= DL_EPS OR rLimitGcm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜需配质量（取绝对值，负号只代表相角相反）
rNeedG := rImbGcm / rRadiusCm;
IF rNeedG < 0.0 THEN
    rNeedG := -rNeedG;
END_IF;

// 段 5｜块数向上取整：TRUNC(商) 后若余数非零再补一块
rQuot := rNeedG / rBlockG;
rBlocksR := TRUNC(rQuot);
IF rQuot - rBlocksR > DL_EPS THEN
    rBlocksR := rBlocksR + 1.0;
END_IF;
nBlocks := REAL_TO_INT(rBlocksR);

// 段 6｜残余不平衡
rCorrGcm := rBlocksR * rBlockG * rRadiusCm;
rResidualGcm := rImbGcm;
IF rResidualGcm < 0.0 THEN
    rResidualGcm := -rResidualGcm;
END_IF;
rResidualGcm := rResidualGcm - rCorrGcm;
IF rResidualGcm < 0.0 THEN
    rResidualGcm := -rResidualGcm;   // 过配重也产生新不平衡，取绝对值
END_IF;

// 段 7｜分级：残余在限值内合格；单块即可 1；需多块或残余超差 2
IF rResidualGcm > rLimitGcm THEN
    nLevel := 2;
ELSIF nBlocks > 1 THEN
    nLevel := 2;
ELSIF nBlocks = 1 THEN
    nLevel := 1;
ELSE
    nLevel := 0;   // 需求低于单块，按工艺可直接合格
END_IF;

FC_DL_TireStaticBalance := rNeedG;
END_FUNCTION
