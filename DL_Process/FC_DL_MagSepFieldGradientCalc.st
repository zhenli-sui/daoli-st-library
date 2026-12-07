(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MagSepFieldGradientCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   高梯度磁选（HGMS）磁场力与粒径判据：
 *      单位体积磁力 F=μ0·χ·H·∇H（χ 为体积磁化率 SI，H 与 ∇H 用 A/m 与 A/m²）。
 *      输出 kN/m³，与"介质丝径决定的临界捕获粒径"共同判定：
 *      粒径过细时磁力虽大但流体拖曳占优，回收率仍上不去——这是高梯度机"场上不去还是粒度太细"的分辨点。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 背景场强 kA/m、梯度 kA/m²、体积磁化率 SI、给矿粒度 μm
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFieldKaM        : REAL                       ｜ 背景场强 kA/m
// [IN  ] fGradKaM2        : REAL                       ｜ 场强梯度 kA/m²
// [IN  ] fChiSi           : REAL                       ｜ 矿物体积磁化率 SI
// [IN  ] fFeedSizeUm      : REAL                       ｜ 给矿特征粒度 μm
// [OUT ] fForceKnM3       : REAL                       ｜ 单位体积磁力 kN/m³
// [OUT ] fForcePerKg      : REAL                       ｜ 比磁力 N/kg（按 3.2 t/m³）
// [OUT ] bFineDrag        : BOOL                       ｜ 细粒拖曳占优（<20 μm）
// [OUT ] bFieldMarginal   : BOOL                       ｜ 场强偏低（<120 kA/m）
// 计算口径 / formula: F=μ0·χ·H·∇H/1000 (kN/m³)；μ0=1.2566e-6；d<20 μm 判细粒拖曳占优
// 调用示例 / usage:
//   bOk := FC_DL_MagSepFieldGradientCalc(fFieldKaM := 200.0, fGradKaM2 := 1000.0,
//           fChiSi := 0.05, fFeedSizeUm := 45.0, fForceKnM3 => fF, fForcePerKg => fFk);
//   // 期望输出: fF=12.57 fFk=3.9
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MagSepFieldGradientCalc : BOOL
VAR_INPUT
    fFieldKaM        : REAL                      ;  // 背景场强 kA/m / Background field strength
    fGradKaM2        : REAL                      ;  // 场强梯度 kA/m² / Field gradient
    fChiSi           : REAL                      ;  // 矿物体积磁化率 SI / Volume susceptibility
    fFeedSizeUm      : REAL                      ;  // 给矿特征粒度 μm / Feed characteristic size
END_VAR
VAR_OUTPUT
    fForceKnM3       : REAL                      ;  // 单位体积磁力 kN/m³ / Magnetic force per volume
    fForcePerKg      : REAL                      ;  // 比磁力 N/kg（按 3.2 t/m³） / Force per mass
    bFineDrag        : BOOL                      ;  // 细粒拖曳占优（<20 μm） / Fine-particle drag dominance
    bFieldMarginal   : BOOL                      ;  // 场强偏低（<120 kA/m） / Marginal field
END_VAR

IF (fFieldKaM <= 0.0) OR (fGradKaM2 <= 0.0) OR (fChiSi <= 0.0) THEN
    fForceKnM3 := 0.0; fForcePerKg := 0.0; bFineDrag := TRUE; bFieldMarginal := TRUE;
    FC_DL_MagSepFieldGradientCalc := FALSE;
    RETURN;
END_IF;

fForceKnM3 := 1.2566e-6 * fChiSi * (fFieldKaM * 1000.0) * (fGradKaM2 * 1000.0) / 1000.0;
fForcePerKg := fForceKnM3 * 1000.0 / 3200.0;

bFineDrag     := fFeedSizeUm < 20.0;
bFieldMarginal := fFieldKaM < 120.0;

FC_DL_MagSepFieldGradientCalc := (bFineDrag = FALSE) AND (bFieldMarginal = FALSE);

END_FUNCTION
