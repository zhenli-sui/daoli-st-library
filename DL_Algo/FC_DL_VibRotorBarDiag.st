(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibRotorBarDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   转子断条/高阻接头的边带判据：断条使转子在每转出现一次不对称，定子电流与振动
 *      在 1X 两侧出现间隔 2sf 的边带（s 为转差率，f 为电网频率）。本件按两根边带的
 *      平均幅值与 1X 之比分级。判据门槛用相对值而非绝对值，因为同一台机在不同负载
 *      下 1X 幅值变化很大，只看边带绝对幅值会随负载误报。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入 1X 幅值、两侧边带幅值、转差率、电网频率；输出边带间隔频率、比值与分级
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAmp1X         : REAL                     ｜ 1X 幅值
// [IN  ] fAmpSideLo     : REAL                     ｜ 下边带幅值
// [IN  ] fAmpSideHi     : REAL                     ｜ 上边带幅值
// [IN  ] fSlipPct       : REAL                     ｜ 转差率 %
// [IN  ] fLineHz        : REAL                     ｜ 电网频率 Hz
// [OUT ] fSideFreqHz    : REAL                     ｜ 边带间隔 Hz
// [OUT ] fSideRatio     : REAL                     ｜ 边带比
// [OUT ] nLevel         : INT                      ｜ 分级 0..3
// [OUT ] bSuspect       : BOOL                     ｜ 可疑断条
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fMean          : REAL                     ｜ 边带均值
// 计算口径 / formula:
//   边带间隔 = 2·s·f线；比值 = (下边带+上边带)/2 ÷ 1X；≥10 % 判 3 级，≥5 % 判 2，≥2 % 判 1
// 调用示例 / usage:
//   r := FC_DL_VibRotorBarDiag(fAmp1X := 1.0, fAmpSideLo := 0.05, fAmpSideHi := 0.04,
//                fSlipPct := 2.0, fLineHz := 50.0, fSideFreqHz => 2.0,
//                fSideRatio => 0.045, nLevel => 1, bSuspect => FALSE,
//                bOk => TRUE);
//   // 边带间隔 2 Hz，比值 0.045 落 2 级（关注），未达 3 级 → fSideFreqHz=2.0；fSideRatio=0.045；nLevel=1；bSuspect=FALSE；bOk=TRUE
// 扫描周期 / scan:  负载稳定段采集后调用（负载波动时转差率不稳，结果不可用）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibRotorBarDiag : BOOL
VAR_INPUT
    fAmp1X         : REAL                      ;  // 1X 幅值 / 1X amp
    fAmpSideLo     : REAL                      ;  // 下边带幅值 / Lower sideband
    fAmpSideHi     : REAL                      ;  // 上边带幅值 / Upper sideband
    fSlipPct       : REAL                      ;  // 转差率 % / Slip percent
    fLineHz        : REAL                      ;  // 电网频率 Hz / Line frequency
END_VAR
VAR_OUTPUT
    fSideFreqHz    : REAL                      ;  // 边带间隔 Hz / Sideband spacing
    fSideRatio     : REAL                      ;  // 边带比 / Ratio
    nLevel         : INT                       ;  // 分级 0..3 / Level
    bSuspect       : BOOL                      ;  // 可疑断条 / Suspect
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fMean          : REAL                      ;  // 边带均值 / Mean sideband
END_VAR
VAR CONSTANT
    DL_VB_RB_L1               : REAL     := 0.02             ;  // 1 级比 / L1
    DL_VB_RB_L2               : REAL     := 0.05             ;  // 2 级比 / L2
    DL_VB_RB_L3               : REAL     := 0.10             ;  // 3 级比 / L3
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibRotorBarDiag := FALSE;
fSideFreqHz := 0.0; fSideRatio := 0.0; nLevel := 0; bSuspect := FALSE; bOk := FALSE;

(* 段 1：域闸（1X 为 0 → 除零；转差率越界 → 分析窗口无效） *)
IF fAmp1X <= 0.0 THEN RETURN; END_IF;
IF (fSlipPct <= 0.0) OR (fSlipPct >= 10.0) THEN RETURN; END_IF;
IF fLineHz <= 0.0 THEN RETURN; END_IF;
IF (fAmpSideLo < 0.0) OR (fAmpSideHi < 0.0) THEN RETURN; END_IF;

(* 段 2：边带间隔与比值 *)
fSideFreqHz := 2.0 * (fSlipPct / 100.0) * fLineHz;
fMean := (fAmpSideLo + fAmpSideHi) / 2.0;
fSideRatio := fMean / fAmp1X;

(* 段 3：分级 *)
IF fSideRatio >= DL_VB_RB_L3 THEN
    nLevel := 3;
ELSIF fSideRatio >= DL_VB_RB_L2 THEN
    nLevel := 2;
ELSIF fSideRatio >= DL_VB_RB_L1 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

bSuspect := nLevel >= 2;
bOk := TRUE;
FC_DL_VibRotorBarDiag := bSuspect;
END_FUNCTION
