(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarinePropellerSlipCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·推进效率
 * 功能 (Function)       :
 *   螺旋桨滑失比：理论进速与实际对水速度之差占理论进速的比例。
 *     Va = Vs[kn] × 0.514444           实际进速 m/s
 *     Vp = P[m] × n[rpm] / 60          理论进速 m/s
 *     slip = (Vp − Va) / Vp × 100 %
 *   滑失比突增是缠绕渔网/海生物附着的首要征兆，比轴功率上升早 5~15 min 出现。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : Vs 为对水速度（非对地 GPS 速度），否则洋流会污染滑失比
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPitchM        : REAL                     ｜ 螺距 m（0.5..10）
// [IN  ] fRpm           : REAL                     ｜ 转速 r/min（0..300）
// [IN  ] fSpeedKn       : REAL                     ｜ 对水航速 kn（0..40）
// [OUT ] fSlipPct       : REAL                     ｜ 滑失比 %
// [OUT ] fAdvanceMps    : REAL                     ｜ 实际进速 m/s
// [OUT ] bValid         : BOOL                     ｜ 转速足够可判
// [LOC ] fVp            : REAL                     ｜ 理论进速 m/s
// 计算口径 / formula:
//   slip = (Vp − Va)/Vp × 100 %；Va = Vs×0.514444；Vp = P·n/60
// 调用示例 / usage:
//   r := FC_DL_MarinePropellerSlipCalc(fPitchM := 4.2, fRpm := 95.0, fSpeedKn := 12.5,
//                fSlipPct => 3.3, fAdvanceMps => 6.4306, bValid => TRUE);
//   // 4.2 m 螺距、95 r/min、12.5 kn → 滑失 3.30% → fSlipPct=3.3；fAdvanceMps=6.4306；bValid=TRUE
// 扫描周期 / scan:  每 5~10 s 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarinePropellerSlipCalc : BOOL
VAR_INPUT
    fPitchM        : REAL                      ;  // 螺距 m（0.5..10） / propeller pitch
    fRpm           : REAL                      ;  // 转速 r/min（0..300） / shaft speed
    fSpeedKn       : REAL                      ;  // 对水航速 kn（0..40） / speed through water
END_VAR
VAR_OUTPUT
    fSlipPct       : REAL                      ;  // 滑失比 % / slip ratio
    fAdvanceMps    : REAL                      ;  // 实际进速 m/s / advance speed
    bValid         : BOOL                      ;  // 转速足够可判 / valid to judge
END_VAR
VAR
    fVp            : REAL                      ;  // 理论进速 m/s / theoretical advance
END_VAR
VAR CONSTANT
    KNOT_MPS                  : REAL     := 0.514444         ;  // 节转米每秒 / knot to m/s
END_VAR
fAdvanceMps := fSpeedKn * 0.514444;
fVp := fPitchM * fRpm / 60.0;

IF fVp > 0.5 THEN
    fSlipPct := (fVp - fAdvanceMps) / fVp * 100.0;
    bValid := TRUE;
ELSE
    fSlipPct := 0.0;
    bValid := FALSE;
END_IF;

FC_DL_MarinePropellerSlipCalc := bValid;
END_FUNCTION
