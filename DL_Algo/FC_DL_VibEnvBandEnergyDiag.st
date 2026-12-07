(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibEnvBandEnergyDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   包络解调后的带内能量占比与信噪比：轴承早期损伤的特征频率本身幅值很小，但在
 *      共振带解调后会以"冲击重复频率"出现，信噪比比绝对幅值可靠得多。本件用带内
 *      RMS 与本底噪声算出 SNR 并分 4 级；带内 RMS 不超过本底时直接判 0 级，不硬凑
 *      一个"轻微"结论——噪声里翻找峰值的做法，是振动误报的主要来源。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入宽带 RMS、包络带 RMS、带内本底 RMS；输出带内占比、SNR dB、0..3 分级
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTotalRms      : REAL                     ｜ 宽带 RMS mm/s
// [IN  ] fBandRms       : REAL                     ｜ 包络带 RMS
// [IN  ] fNoiseRms      : REAL                     ｜ 带内本底 RMS
// [OUT ] fBandRatio     : REAL                     ｜ 带内能量占比
// [OUT ] fSnrDb         : REAL                     ｜ 信噪比 dB
// [OUT ] nLevel         : INT                      ｜ 损伤分级 0..3
// [OUT ] bHighRisk      : BOOL                     ｜ 高风险
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fDelta         : REAL                     ｜ 净信号
// 计算口径 / formula:
//   占比 = 带内/宽带；SNR = 20·log10((带内−本底)/本底)；≥12 dB 判 3 级，≥8 判 2，≥4 判 1
// 调用示例 / usage:
//   r := FC_DL_VibEnvBandEnergyDiag(fTotalRms := 2.5, fBandRms := 0.35, fNoiseRms := 0.06,
//                fBandRatio => 0.14, fSnrDb => 13.6849, nLevel => 3,
//                bHighRisk => TRUE, bOk => TRUE);
//   // 占比 0.14，SNR 13.7 dB，分级 3 判高风险 → fBandRatio=0.14；fSnrDb=13.6849；nLevel=3；bHighRisk=TRUE；bOk=TRUE
// 扫描周期 / scan:  每次采集（约 1 h 一次）后调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibEnvBandEnergyDiag : BOOL
VAR_INPUT
    fTotalRms      : REAL                      ;  // 宽带 RMS mm/s / Total RMS
    fBandRms       : REAL                      ;  // 包络带 RMS / Band RMS
    fNoiseRms      : REAL                      ;  // 带内本底 RMS / Noise RMS
END_VAR
VAR_OUTPUT
    fBandRatio     : REAL                      ;  // 带内能量占比 / Band ratio
    fSnrDb         : REAL                      ;  // 信噪比 dB / SNR dB
    nLevel         : INT                       ;  // 损伤分级 0..3 / Level
    bHighRisk      : BOOL                      ;  // 高风险 / High risk
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fDelta         : REAL                      ;  // 净信号 / Signal
END_VAR
VAR CONSTANT
    DL_VB_SNR_L1              : REAL     := 4.0              ;  // 1 级门限 dB / L1
    DL_VB_SNR_L2              : REAL     := 8.0              ;  // 2 级门限 dB / L2
    DL_VB_SNR_L3              : REAL     := 12.0             ;  // 3 级门限 dB / L3
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibEnvBandEnergyDiag := FALSE;
fBandRatio := 0.0; fSnrDb := 0.0; nLevel := 0; bHighRisk := FALSE; bOk := FALSE;

(* 段 1：域闸（带内 RMS 不得大于宽带，否则量纲错） *)
IF fTotalRms <= 0.0 THEN RETURN; END_IF;
IF fBandRms <= 0.0 THEN RETURN; END_IF;
IF fNoiseRms <= 0.0 THEN RETURN; END_IF;
IF fBandRms > fTotalRms THEN RETURN; END_IF;

(* 段 2：占比 *)
fBandRatio := fBandRms / fTotalRms;

(* 段 3：净信号与 SNR；净信号 ≤ 0 直接判 0 级 *)
fDelta := fBandRms - fNoiseRms;
IF fDelta <= 0.0 THEN
    fSnrDb := 0.0;
    nLevel := 0;
    bOk := TRUE;
    FC_DL_VibEnvBandEnergyDiag := FALSE;
    RETURN;
END_IF;
fSnrDb := 20.0 * LN(fDelta / fNoiseRms) / 2.302585;

(* 段 4：分级（自上而下，命中即止） *)
IF fSnrDb >= DL_VB_SNR_L3 THEN
    nLevel := 3;
ELSIF fSnrDb >= DL_VB_SNR_L2 THEN
    nLevel := 2;
ELSIF fSnrDb >= DL_VB_SNR_L1 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

bHighRisk := nLevel >= 3;
bOk := TRUE;
FC_DL_VibEnvBandEnergyDiag := bHighRisk;
END_FUNCTION
