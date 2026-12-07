(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicGlazeSlurryDensity
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   釉浆波美度换算密度、体积固含量与单位面积施釉量，替代人工比重计读数的换算与复核。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；波美度用重波美公式 ρ=145/(145-Bé)，Bé≥144 置无效（防除零）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBaume         : REAL                     ｜ 波美度（°Bé）
// [IN  ] rRhoDry        : REAL                     ｜ 釉料真密度（g/cm³）
// [IN  ] rThickUm       : REAL                     ｜ 湿膜厚度（µm）
// [OUT ] rRho           : REAL                     ｜ 釉浆密度（g/cm³）
// [OUT ] rSolidVolPct   : REAL                     ｜ 体积固含量（%）
// [OUT ] rGlazeGm2      : REAL                     ｜ 施釉量（g/m²）
// [OUT ] bValid         : BOOL                     ｜ 波美度是否可换算
// [LOC ] rDen           : REAL                     ｜ 145-Bé
// 计算口径 / formula:
//   ρ=145/(145-Bé)；φv=(ρ-1)/(ρdry-1)；g/m²=thick(µm)*ρ
// 调用示例 / usage:
//   r := FC_DL_CeramicGlazeSlurryDensity(rBaume := 45.0, rRhoDry := 2.6, rThickUm := 300.0,
//                rRho => 1.45, rSolidVolPct => 28.125, rGlazeGm2 => 435.0,
//                bValid => TRUE);
//   // 45 °Bé → 1.45 g/cm³，体积固含 28.1%，300 µm 湿膜 → 435 g/m² → rRho=1.45；rSolidVolPct=28.125；rGlazeGm2=435.0；bValid=TRUE
// 扫描周期 / scan:  每批釉浆一次（配釉、加料后各一次）；施釉线在线称重可比对
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicGlazeSlurryDensity : BOOL
VAR_INPUT
    rBaume         : REAL                      ;  // 波美度（°Bé） / 
    rRhoDry        : REAL                      ;  // 釉料真密度（g/cm³） / 
    rThickUm       : REAL                      ;  // 湿膜厚度（µm） / 
END_VAR
VAR_OUTPUT
    rRho           : REAL                      ;  // 釉浆密度（g/cm³） / 
    rSolidVolPct   : REAL                      ;  // 体积固含量（%） / 
    rGlazeGm2      : REAL                      ;  // 施釉量（g/m²） / 
    bValid         : BOOL                      ;  // 波美度是否可换算 / 
END_VAR
VAR
    rDen           : REAL                      ;  // 145-Bé / 
END_VAR
VAR CONSTANT
    BE_MAX                    : INT      := 144              ;  // 波美度上限 / max baume
END_VAR
IF (rBaume < 0.0) OR (rBaume >= INT_TO_REAL(BE_MAX)) THEN
    bValid := FALSE;
    rRho := 1.0;
    rSolidVolPct := 0.0;
    rGlazeGm2 := 0.0;
    RETURN;
END_IF;
bValid := TRUE;
rDen := 145.0 - rBaume;
rRho := 145.0 / rDen;
IF rRhoDry > 1.001 THEN
    rSolidVolPct := 100.0 * (rRho - 1.0) / (rRhoDry - 1.0);
ELSE
    rSolidVolPct := 0.0;
END_IF;
rGlazeGm2 := rThickUm * rRho;
END_FUNCTION
