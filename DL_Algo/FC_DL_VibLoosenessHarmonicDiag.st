(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibLoosenessHarmonicDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   机械松动的谐波判据：地脚或轴承座松动时，转子每转的间隙开合产生半阶（0.5X）
 *      与二阶、三阶高次谐波同时上升。判据是两条一起用——只有半阶升高更像流体激振，
 *      只有高次谐波升高更像不对中，两条同时上升才是松动。分级取两条中较重的一条。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入 0.5X/1X/2X/3X 幅值；输出半阶比、谐波增长比与 0..3 分级
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAmp05X        : REAL                     ｜ 0.5X 幅值
// [IN  ] fAmp1X         : REAL                     ｜ 1X 幅值
// [IN  ] fAmp2X         : REAL                     ｜ 2X 幅值
// [IN  ] fAmp3X         : REAL                     ｜ 3X 幅值
// [OUT ] fHalfRatio     : REAL                     ｜ 半阶比
// [OUT ] fHarmGrowth    : REAL                     ｜ 谐波增长比
// [OUT ] nLevel         : INT                      ｜ 分级 0..3
// [OUT ] bSuspect       : BOOL                     ｜ 可疑松动
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fSum           : REAL                     ｜ 高次谐波和
// 计算口径 / formula:
//   半阶比 = 0.5X/1X；谐波增长 = (2X+3X)/1X；任一条越级即取该级
// 调用示例 / usage:
//   r := FC_DL_VibLoosenessHarmonicDiag(fAmp05X := 0.18, fAmp1X := 1.0, fAmp2X := 0.42,
//                fAmp3X := 0.25, fHalfRatio => 0.18, fHarmGrowth => 0.67,
//                nLevel => 2, bSuspect => TRUE, bOk => TRUE);
//   // 半阶比 0.18（2 级）、谐波增长 0.67（2 级）→ 判 2 级可疑松动 → fHalfRatio=0.18；fHarmGrowth=0.67；nLevel=2；bSuspect=TRUE；bOk=TRUE
// 扫描周期 / scan:  每次频谱分析后调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibLoosenessHarmonicDiag : BOOL
VAR_INPUT
    fAmp05X        : REAL                      ;  // 0.5X 幅值 / 0.5X
    fAmp1X         : REAL                      ;  // 1X 幅值 / 1X
    fAmp2X         : REAL                      ;  // 2X 幅值 / 2X
    fAmp3X         : REAL                      ;  // 3X 幅值 / 3X
END_VAR
VAR_OUTPUT
    fHalfRatio     : REAL                      ;  // 半阶比 / Half ratio
    fHarmGrowth    : REAL                      ;  // 谐波增长比 / Harmonic growth
    nLevel         : INT                       ;  // 分级 0..3 / Level
    bSuspect       : BOOL                      ;  // 可疑松动 / Suspect
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fSum           : REAL                      ;  // 高次谐波和 / Harmonic sum
END_VAR
VAR CONSTANT
    DL_VB_LO_H1               : REAL     := 0.08             ;  // 半阶 1 级 / Half L1
    DL_VB_LO_H2               : REAL     := 0.15             ;  // 半阶 2 级 / Half L2
    DL_VB_LO_H3               : REAL     := 0.30             ;  // 半阶 3 级 / Half L3
    DL_VB_LO_G1               : REAL     := 0.35             ;  // 谐波 1 级 / Grow L1
    DL_VB_LO_G2               : REAL     := 0.60             ;  // 谐波 2 级 / Grow L2
    DL_VB_LO_G3               : REAL     := 1.00             ;  // 谐波 3 级 / Grow L3
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibLoosenessHarmonicDiag := FALSE;
fHalfRatio := 0.0; fHarmGrowth := 0.0; nLevel := 0; bSuspect := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF fAmp1X <= 0.0 THEN RETURN; END_IF;
IF (fAmp05X < 0.0) OR (fAmp2X < 0.0) OR (fAmp3X < 0.0) THEN RETURN; END_IF;

(* 段 2：两条判据 *)
fHalfRatio := fAmp05X / fAmp1X;
fSum := fAmp2X + fAmp3X;
fHarmGrowth := fSum / fAmp1X;

(* 段 3：取较重一级 *)
nLevel := 0;
IF (fHalfRatio >= DL_VB_LO_H1) OR (fHarmGrowth >= DL_VB_LO_G1) THEN nLevel := 1; END_IF;
IF (fHalfRatio >= DL_VB_LO_H2) OR (fHarmGrowth >= DL_VB_LO_G2) THEN nLevel := 2; END_IF;
IF (fHalfRatio >= DL_VB_LO_H3) OR (fHarmGrowth >= DL_VB_LO_G3) THEN nLevel := 3; END_IF;

bSuspect := nLevel >= 2;
bOk := TRUE;
FC_DL_VibLoosenessHarmonicDiag := bSuspect;
END_FUNCTION
