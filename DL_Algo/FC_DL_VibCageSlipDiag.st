(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibCageSlipDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   保持架打滑率：实测保持架频率低于理论值即打滑，通常 1~2 % 属正常（滚动体拖拽），
 *      超过 5 % 说明润滑不足或载荷过轻——轻载高速时滚动体在滚道上打滑，油膜建立
 *      不起来，损伤是擦伤而不是疲劳剥落，换脂周期要比按载荷算的短得多。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入实测与理论保持架频率、打滑上限；输出打滑率与判定
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFtfMeasHz     : REAL                     ｜ 实测保持架频率 Hz
// [IN  ] fFtfTheoryHz   : REAL                     ｜ 理论保持架频率 Hz
// [IN  ] fLimitPct      : REAL                     ｜ 打滑上限 %
// [OUT ] fSlipPct       : REAL                     ｜ 打滑率 %
// [OUT ] bSlipHigh      : BOOL                     ｜ 打滑超限
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fDiff          : REAL                     ｜ 频差
// 计算口径 / formula:
//   打滑率 % = (理论 − 实测)/理论 × 100；超上限判异常；实测大于理论视为测点错
// 调用示例 / usage:
//   r := FC_DL_VibCageSlipDiag(fFtfMeasHz := 9.32, fFtfTheoryHz := 9.85, fLimitPct := 5.0,
//                fSlipPct => 5.3807, bSlipHigh => TRUE, bOk => TRUE);
//   // 打滑 5.38 % 超 5 % 上限（轻载高速打滑特征） → fSlipPct=5.3807；bSlipHigh=TRUE；bOk=TRUE
// 扫描周期 / scan:  每次包络/低频谱分析后调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibCageSlipDiag : BOOL
VAR_INPUT
    fFtfMeasHz     : REAL                      ;  // 实测保持架频率 Hz / Measured FTF
    fFtfTheoryHz   : REAL                      ;  // 理论保持架频率 Hz / Theory FTF
    fLimitPct      : REAL                      ;  // 打滑上限 % / Slip limit
END_VAR
VAR_OUTPUT
    fSlipPct       : REAL                      ;  // 打滑率 % / Slip
    bSlipHigh      : BOOL                      ;  // 打滑超限 / High slip
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fDiff          : REAL                      ;  // 频差 / Diff
END_VAR
VAR CONSTANT
    DL_VB_SLIP_MAX            : REAL     := 30.0             ;  // 打滑率物理上限 % / Slip cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibCageSlipDiag := FALSE;
fSlipPct := 0.0; bSlipHigh := FALSE; bOk := FALSE;

(* 段 1：域闸（实测高于理论 → 频率归属错，不可判） *)
IF fFtfMeasHz <= 0.0 THEN RETURN; END_IF;
IF fFtfTheoryHz <= 0.0 THEN RETURN; END_IF;
IF fFtfMeasHz > fFtfTheoryHz THEN RETURN; END_IF;
IF (fLimitPct <= 0.0) OR (fLimitPct > DL_VB_SLIP_MAX) THEN RETURN; END_IF;

(* 段 2：打滑率 *)
fDiff := fFtfTheoryHz - fFtfMeasHz;
fSlipPct := fDiff / fFtfTheoryHz * 100.0;

(* 段 3：判定 *)
bSlipHigh := fSlipPct > fLimitPct;
bOk := TRUE;
FC_DL_VibCageSlipDiag := bSlipHigh;
END_FUNCTION
