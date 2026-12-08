(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineStabilityGmCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·完整稳性
 * 功能 (Function)       :
 *   初稳性高 GM 与自由液面修正。
 *     GM = KM − KG − FSC
 *   IMO IS Code 2008 对 ≥24 m 船舶要求经自由液面修正后 GM ≥ 0.15 m。
 *   为什么单列 FSC：压载舱未满时自由液面可使 GM 下降 0.1~0.4 m，
 *   忽略它会把临界稳性的船判为合格，是倾覆事故最常见的计算性失误。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : KM 来自静水力曲线；FSC = Σ(ρ·i)/Δ，由配载仪给出
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fKmM           : REAL                     ｜ 横稳心高 KM m（1..30）
// [IN  ] fKgM           : REAL                     ｜ 重心高 KG m（0..30）
// [IN  ] fFscM          : REAL                     ｜ 自由液面修正 m（0..1）
// [OUT ] fGmM           : REAL                     ｜ 初稳性高 m
// [OUT ] bOk            : BOOL                     ｜ 满足 0.15 m
// [LOC ] fGmRaw         : REAL                     ｜ 未修正 GM
// 计算口径 / formula:
//   GM = KM − KG − FSC；合格判据 GM ≥ 0.15 m
// 调用示例 / usage:
//   r := FC_DL_MarineStabilityGmCalc(fKmM := 8.6, fKgM := 7.9, fFscM := 0.12,
//                fGmM => 0.58, bOk => TRUE);
//   // KM 8.60、KG 7.90、FSC 0.12 → GM 0.58 m，合格 → fGmM=0.58；bOk=TRUE
// 扫描周期 / scan:  事件触发（配载变更后重算）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineStabilityGmCalc : BOOL
VAR_INPUT
    fKmM           : REAL                      ;  // 横稳心高 KM m（1..30） / KM
    fKgM           : REAL                      ;  // 重心高 KG m（0..30） / KG
    fFscM          : REAL                      ;  // 自由液面修正 m（0..1） / free surface correction
END_VAR
VAR_OUTPUT
    fGmM           : REAL                      ;  // 初稳性高 m / metacentric height
    bOk            : BOOL                      ;  // 满足 0.15 m / meets 0.15 m
END_VAR
VAR
    fGmRaw         : REAL                      ;  // 未修正 GM / uncorrected GM
END_VAR
VAR CONSTANT
    GM_MIN_M                  : REAL     := 0.15             ;  // IMO 最小初稳性高 m / IMO minimum GM
END_VAR
fGmRaw := fKmM - fKgM;
fGmM := fGmRaw - fFscM;

bOk := fGmM >= 0.15;

FC_DL_MarineStabilityGmCalc := bOk;
END_FUNCTION
