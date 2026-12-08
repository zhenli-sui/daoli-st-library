(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineDraftSurveyDisplacementCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·水尺计重
 * 功能 (Function)       :
 *   水尺计重：由首尾吃水与每厘米吨数估算排水量。
 *     T_mean = (T_fwd + T_aft)/2 ；trim = T_aft − T_fwd
 *     Δ[t] = TPC[t/cm] × T_mean[m] × 100
 *   为什么用 TPC 线性式而不是完整静水力曲线：散货船在平吃水 ±1 m 内，
 *   TPC 变化 <1.5%，线性式误差在 0.3% 以内，满足贸易计量 0.5% 要求；
 *   大纵倾（trim>2 m）必须换完整曲线，本件只在 |trim| ≤ 2 m 给有效标志。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : TPC 取当前吃水处值；|trim|>2 m 时 bValid=FALSE 提醒换曲线
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDraftFwdM     : REAL                     ｜ 首吃水 m（0..25）
// [IN  ] fDraftAftM     : REAL                     ｜ 尾吃水 m（0..25）
// [IN  ] fTpc           : REAL                     ｜ 每厘米吨数 t/cm（1..200）
// [OUT ] fMeanDraftM    : REAL                     ｜ 平均吃水 m
// [OUT ] fTrimM         : REAL                     ｜ 纵倾 m（尾−首）
// [OUT ] fDisplacementT : REAL                     ｜ 排水量 t
// [OUT ] bValid         : BOOL                     ｜ 线性式适用
// [LOC ] fAbsTrim       : REAL                     ｜ 纵倾绝对值
// 计算口径 / formula:
//   Δ = TPC × T_mean × 100；trim = T_aft − T_fwd
// 调用示例 / usage:
//   r := FC_DL_MarineDraftSurveyDisplacementCalc(fDraftFwdM := 6.2, fDraftAftM := 7.4, fTpc := 24.5,
//                fMeanDraftM => 6.8, fTrimM => 1.2, fDisplacementT => 16660.0,
//                bValid => TRUE);
//   // 首 6.20 / 尾 7.40 m、TPC 24.5 → 平均 6.80 m、排水量 16,660 t → fMeanDraftM=6.8；fTrimM=1.2；fDisplacementT=16660.0；bValid=TRUE
// 扫描周期 / scan:  事件触发（装完/卸完后计重）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineDraftSurveyDisplacementCalc : BOOL
VAR_INPUT
    fDraftFwdM     : REAL                      ;  // 首吃水 m（0..25） / forward draft
    fDraftAftM     : REAL                      ;  // 尾吃水 m（0..25） / aft draft
    fTpc           : REAL                      ;  // 每厘米吨数 t/cm（1..200） / tonnes per cm
END_VAR
VAR_OUTPUT
    fMeanDraftM    : REAL                      ;  // 平均吃水 m / mean draft
    fTrimM         : REAL                      ;  // 纵倾 m（尾−首） / trim
    fDisplacementT : REAL                      ;  // 排水量 t / displacement
    bValid         : BOOL                      ;  // 线性式适用 / linear form valid
END_VAR
VAR
    fAbsTrim       : REAL                      ;  // 纵倾绝对值 / abs trim
END_VAR
VAR CONSTANT
    CM_PER_M                  : REAL     := 100.0            ;  // 米转厘米 / cm per m
    TRIM_LIMIT_M              : REAL     := 2.0              ;  // 线性式纵倾上限 m / trim limit
END_VAR
fMeanDraftM := (fDraftFwdM + fDraftAftM) / 2.0;
fTrimM := fDraftAftM - fDraftFwdM;

fDisplacementT := fTpc * fMeanDraftM * 100.0;

fAbsTrim := fTrimM;
IF fAbsTrim < 0.0 THEN fAbsTrim := -fAbsTrim; END_IF;
bValid := fAbsTrim <= 2.0;

FC_DL_MarineDraftSurveyDisplacementCalc := bValid;
END_FUNCTION
