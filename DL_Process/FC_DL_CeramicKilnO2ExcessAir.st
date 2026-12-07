(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicKilnO2ExcessAir
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   由烟气含氧量反算过量空气系数与过剩氧体积分数，判断窑炉配风是否偏离最佳区间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；按干烟气全燃公式 λ=21/(21-O2)，O2≥20% 视为测量失效（λ 置 0 并置无效位）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rO2Pct         : REAL                     ｜ 烟气含氧量（%）
// [IN  ] rLamLo         : REAL                     ｜ 过量空气下限
// [IN  ] rLamHi         : REAL                     ｜ 过量空气上限
// [OUT ] rLambda        : REAL                     ｜ 过量空气系数 λ
// [OUT ] bValid         : BOOL                     ｜ O2 测量有效
// [OUT ] bInBand        : BOOL                     ｜ λ 落在最佳区间
// [OUT ] rAirExcessPct  : REAL                     ｜ 过剩空气（%）
// [LOC ] rDen           : REAL                     ｜ 分母
// 计算口径 / formula:
//   λ=21/(21-O2)；过剩空气=(λ-1)*100；band=[λlo,λhi]
// 调用示例 / usage:
//   r := FC_DL_CeramicKilnO2ExcessAir(rO2Pct := 5.2, rLamLo := 1.2, rLamHi := 1.4,
//                rLambda => 1.3291, bValid => TRUE, bInBand => TRUE,
//                rAirExcessPct => 32.9114);
//   // O2 5.2% → λ=1.329，过剩空气 32.9%，落在 1.2~1.4 区间 → rLambda=1.3291；bValid=TRUE；bInBand=TRUE；rAirExcessPct=32.9114
// 扫描周期 / scan:  每 10 s 一次；配风调整后需等 2~3 min 烟气混合均匀再判
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicKilnO2ExcessAir : BOOL
VAR_INPUT
    rO2Pct         : REAL                      ;  // 烟气含氧量（%） / 
    rLamLo         : REAL                      ;  // 过量空气下限 / 
    rLamHi         : REAL                      ;  // 过量空气上限 / 
END_VAR
VAR_OUTPUT
    rLambda        : REAL                      ;  // 过量空气系数 λ / 
    bValid         : BOOL                      ;  // O2 测量有效 / 
    bInBand        : BOOL                      ;  // λ 落在最佳区间 / 
    rAirExcessPct  : REAL                      ;  // 过剩空气（%） / 
END_VAR
VAR
    rDen           : REAL                      ;  // 分母 / 
END_VAR
VAR CONSTANT
    O2_MAX                    : REAL     := 20.0             ;  // O2 有效上限 / max O2
END_VAR
IF rO2Pct >= O2_MAX THEN
    bValid := FALSE;
    rLambda := 0.0;
    rAirExcessPct := 0.0;
    bInBand := FALSE;
    RETURN;
END_IF;
bValid := TRUE;
rDen := 21.0 - rO2Pct;
IF rDen < 0.01 THEN
    rDen := 0.01;
END_IF;
rLambda := 21.0 / rDen;
rAirExcessPct := (rLambda - 1.0) * 100.0;
bInBand := (rLambda >= rLamLo) AND (rLambda <= rLamHi);
END_FUNCTION
