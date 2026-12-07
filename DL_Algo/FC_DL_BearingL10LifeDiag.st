(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingL10LifeDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   滚动轴承修正额定寿命（ISO 281）：L10 = (C/P)³（球轴承，百万转），折成小时后再
 *      乘可靠性系数 a1 与寿命修正系数 a_iso（含润滑与污染）。工程上用修正值而不是
 *      基本值：同样的载荷，润滑膜厚不足一半就有 a_iso≈0.3，寿命直接掉到三分之一，
 *      这正是"额定 5 年、实际 1 年半"的常见原因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入额定动载荷、当量动载荷、转速、a1、a_iso、目标寿命；输出 L10 转数/小时与修正寿命
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCN            : REAL                     ｜ 额定动载荷 C N
// [IN  ] fPN            : REAL                     ｜ 当量动载荷 P N
// [IN  ] fRpm           : REAL                     ｜ 转速 r/min
// [IN  ] fA1            : REAL                     ｜ 可靠性系数 a1
// [IN  ] fAiso          : REAL                     ｜ 寿命修正 a_iso
// [IN  ] fTargetH       : REAL                     ｜ 目标寿命 h
// [OUT ] fL10RevM       : REAL                     ｜ L10 百万转
// [OUT ] fL10h          : REAL                     ｜ 基本额定寿命 h
// [OUT ] fLnmH          : REAL                     ｜ 修正寿命 h
// [OUT ] bShort         : BOOL                     ｜ 低于目标寿命
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fRatio         : REAL                     ｜ C/P
// 计算口径 / formula:
//   L10 = (C/P)³ 百万转；L10h = 1e6·L10/(60·n)；Lnm = L10h·a1·a_iso；低于目标即判短
// 调用示例 / usage:
//   r := FC_DL_BearingL10LifeDiag(fCN := 30000.0, fPN := 6000.0, fRpm := 1500.0,
//                fA1 := 1.0, fAiso := 0.6, fTargetH := 20000.0,
//                fL10RevM => 125.0, fL10h => 1388.8889, fLnmH => 833.3333,
//                bShort => TRUE, bOk => TRUE);
//   // L10=125 百万转 → 1,388.9 h，修正 833.3 h 远低于 20,000 h 目标 → fL10RevM=125.0；fL10h=1388.8889；fLnmH=833.3333；bShort=TRUE；bOk=TRUE
// 扫描周期 / scan:  选型核算或润滑状态变化后调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BearingL10LifeDiag : BOOL
VAR_INPUT
    fCN            : REAL                      ;  // 额定动载荷 C N / C
    fPN            : REAL                      ;  // 当量动载荷 P N / P
    fRpm           : REAL                      ;  // 转速 r/min / Speed
    fA1            : REAL                      ;  // 可靠性系数 a1 / a1
    fAiso          : REAL                      ;  // 寿命修正 a_iso / a_iso
    fTargetH       : REAL                      ;  // 目标寿命 h / Target hours
END_VAR
VAR_OUTPUT
    fL10RevM       : REAL                      ;  // L10 百万转 / L10 rev
    fL10h          : REAL                      ;  // 基本额定寿命 h / L10h
    fLnmH          : REAL                      ;  // 修正寿命 h / Lnm
    bShort         : BOOL                      ;  // 低于目标寿命 / Short
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fRatio         : REAL                      ;  // C/P / Load ratio
END_VAR
VAR CONSTANT
    DL_VB_LIFE_MAX            : REAL     := 1.0E7            ;  // 转数上限（防溢出） / Life cap
    DL_VB_A_MAX               : REAL     := 5.0              ;  // 修正系数上限 / Coef cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_BearingL10LifeDiag := FALSE;
fL10RevM := 0.0; fL10h := 0.0; fLnmH := 0.0; bShort := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF fCN <= 0.0 THEN RETURN; END_IF;
IF fPN <= 0.0 THEN RETURN; END_IF;
IF fRpm <= 0.0 THEN RETURN; END_IF;
IF (fA1 <= 0.0) OR (fA1 > DL_VB_A_MAX) THEN RETURN; END_IF;
IF (fAiso <= 0.0) OR (fAiso > DL_VB_A_MAX) THEN RETURN; END_IF;

(* 段 2：L10（球轴承指数 3）与小时化 *)
fRatio := fCN / fPN;
IF fRatio > 200.0 THEN fRatio := 200.0; END_IF;   // 防 (C/P)^3 溢出
fL10RevM := fRatio * fRatio * fRatio;
IF fL10RevM > DL_VB_LIFE_MAX THEN RETURN; END_IF;
fL10h := 1.0E6 * fL10RevM / (60.0 * fRpm);

(* 段 3：修正寿命与判据 *)
fLnmH := fL10h * fA1 * fAiso;
bShort := fLnmH < fTargetH;

bOk := TRUE;
FC_DL_BearingL10LifeDiag := bShort;
END_FUNCTION
