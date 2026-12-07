(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuayCraneBrakeDistance
 * 类型 (Type)           : FC（港口：岸桥小车制动距离与减速点，载荷/风修正）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 小车高速行走时的制动距离不是常数：满载比空载惯性大、
 *                         顺风会延长制动、变频器响应还有几十到上百毫秒的纯滞后。
 *                         现场按"固定减速点"设置，重箱顺风时就会冲过限位，轻箱逆风
 *                         又提前停（效率损失）。本件用三件事算实际停车点：① 纯滞后
 *                         期间仍以原速前进（这段最容易被忽略，恰恰是冲过限位的主因）；
 *                         ② 减速度按载荷率与风速率折减，并设下限防除零；③ 与剩余
 *                         距离比较，输出余量与"是否来不及"。
 *                         与既有防摇/限位件的差异点：本件输出**减速点判据与余量**，
 *                         不直接给定速度，供上位曲线规划调用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据运动学制动距离公式
 *                         s = v·t_d + v²/(2a) 与起重机小车制动惯性、风载影响
 *                         的工程修正惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rLoadT/rRatedT 用于折减（超额定按 1 计），rWindMs 与
 *                         rWindRefMs 之比用于风载折减（顺风为正）。减速度下限为
 *                         基础值的 40%，低于此值应按故障处理而不是继续跑。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSpeedMs     : REAL ｜ 当前行走速度（m/s）
// [IN   ] rLoadT       : REAL ｜ 吊重（t）
// [IN   ] rRatedT      : REAL ｜ 额定吊重（t）
// [IN   ] rWindMs      : REAL ｜ 顺风为正的风速分量（m/s）
// [IN   ] rWindRefMs   : REAL ｜ 风载折减参考风速（m/s），建议 15.0
// [IN   ] rDecelBase   : REAL ｜ 空载无风基础减速度（m/s²），建议 0.8
// [IN   ] rBrakeDelayS : REAL ｜ 制动纯滞后（s），建议 0.25
// [IN   ] rRemainDistM : REAL ｜ 距限位/目标点剩余距离（m）
// [OUT  ] rDecelUsed   : REAL ｜ 实际可用减速度（m/s²）
// [OUT  ] rBrakeDistM  : REAL ｜ 制动距离（m）
// [OUT  ] rMarginM     : REAL ｜ 余量（m），负值表示来不及
// [OUT  ] bInsufficient: BOOL ｜ 剩余距离不足
// [OUT  ] bValid       : BOOL ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_QuayCraneBrakeDistance(rSpeedMs := rV,
//     rLoadT := rLoad, rRatedT := 40.0, rWindMs := rWind, rWindRefMs := 15.0,
//     rDecelBase := 0.8, rBrakeDelayS := 0.25, rRemainDistM := rRemain,
//     rDecelUsed => rA, rBrakeDistM => rS, rMarginM => rMar,
//     bInsufficient => bBad, bValid => bOk);
//   IF bBad THEN 提前降速并提示"减速点已越过" END_IF
// 扫描周期 / scan:   纯函数；随行走控制周期调用（20~100ms），无循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则（含平方），
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_QuayCraneBrakeDistance : INT
VAR_INPUT
    rSpeedMs     : REAL;
    rLoadT       : REAL;
    rRatedT      : REAL;
    rWindMs      : REAL;
    rWindRefMs   : REAL;
    rDecelBase   : REAL;
    rBrakeDelayS : REAL;
    rRemainDistM : REAL;
END_VAR
VAR_OUTPUT
    rDecelUsed    : REAL;
    rBrakeDistM   : REAL;
    rMarginM      : REAL;
    bInsufficient : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    rLoadRatio : REAL;
    rWindRatio : REAL;
    rDecel     : REAL;
    rV         : REAL;
END_VAR

FC_DL_QuayCraneBrakeDistance := 0;
rDecelUsed := 0.0;
rBrakeDistM := 0.0;
rMarginM := 0.0;
bInsufficient := FALSE;
bValid := FALSE;

IF (rRatedT <= 0.0) OR (rDecelBase <= 0.0) OR (rBrakeDelayS < 0.0)
   OR (rWindRefMs <= 0.0) OR (rSpeedMs < 0.0) THEN
    FC_DL_QuayCraneBrakeDistance := 1;
    RETURN;
END_IF
bValid := TRUE;

(* 1) 载荷率与风载率（超额定按 1 计，顺风为正） *)
rLoadRatio := rLoadT / rRatedT;
IF rLoadRatio > 1.0 THEN
    rLoadRatio := 1.0;
END_IF
IF rLoadRatio < 0.0 THEN
    rLoadRatio := 0.0;
END_IF

rWindRatio := rWindMs / rWindRefMs;
IF rWindRatio > 1.0 THEN
    rWindRatio := 1.0;
END_IF
IF rWindRatio < -1.0 THEN
    rWindRatio := -1.0;
END_IF

(* 2) 减速度折减：满载降 25%，顺风降 15%；下限为基础值的 40% *)
rDecel := rDecelBase * (1.0 - 0.25 * rLoadRatio - 0.15 * rWindRatio);
IF rDecel < rDecelBase * 0.40 THEN
    rDecel := rDecelBase * 0.40;
END_IF
rDecelUsed := rDecel;

(* 3) 制动距离 = 纯滞后段（等速）+ 减速段；滞后段不可忽略 *)
rV := rSpeedMs;
rBrakeDistM := rV * rBrakeDelayS + (rV * rV) / (2.0 * rDecel);

(* 4) 余量与判据 *)
rMarginM := rRemainDistM - rBrakeDistM;
bInsufficient := (rMarginM < 0.0);

END_FUNCTION
