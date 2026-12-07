(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasShotCapacityChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   单模所需注射质量与机台能力的匹配校核（PS 基准折算到实际材料）。
 *     机台铭牌注射量以 PS（ρ≈1.05 g/cm³）为基准，换材料必须按密度比折算；
 *     再乘有效注射系数 0.85（料垫与止逆环回流损失），否则按铭牌满打必然短射。
 *     这是换模排产时最常被忽略的一步：同吨位机台换 PA66 后可用注射量只有铭牌 1.14 倍再打折。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 质量单位 g；密度比 0.85..1.45；利用率 >100% 判超载
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPartMass      : REAL                   ｜ 单件净质量 g（不含流道）
// [IN  ] nCav           : INT                    ｜ 型腔数 1..128
// [IN  ] fRunnerMass    : REAL                   ｜ 流道凝料质量 g
// [IN  ] fMaxShotPS     : REAL                   ｜ 机台铭牌注射量 g（PS 基准）
// [IN  ] fDensityRatio  : REAL                   ｜ 材料密度/PS 密度
// [OUT ] fReqMass       : REAL                   ｜ 单模所需总质量 g
// [OUT ] fAvailMass     : REAL                   ｜ 折算后可用注射量 g
// [OUT ] fUtilPct       : REAL                   ｜ 注射量利用率 %
// [OUT ] bOverload      : BOOL                   ｜ 利用率 >100%
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: req = part×cav + runner ；avail = maxPS×densityRatio×0.85 ；util = req/avail×100
// 调用示例 / usage:
//   bV := FC_DL_PlasShotCapacityChk(fPartMass := 12.5, nCav := 4, fRunnerMass := 8.0,
//             fMaxShotPS := 120.0, fDensityRatio := 1.14,
//             fReqMass => fRq, fAvailMass => fAv, fUtilPct => fU, bOverload => bOv, bOk => bOk);
//     // 12.5×4+8 = 58 g；120×1.14×0.85 = 116.3 g；利用率 49.9%，余量充足
// 扫描周期 / scan:  换模排产时一次；或每批首件确认时复算。纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasShotCapacityChk : BOOL
VAR_INPUT
    fPartMass      : REAL                  ;  // 单件净质量 g（不含流道） / Net part mass in grams, runner excluded
    nCav           : INT                   ;  // 型腔数 1..128 / Number of cavities, 1..128
    fRunnerMass    : REAL                  ;  // 流道凝料质量 g / Runner scrap mass in grams
    fMaxShotPS     : REAL                  ;  // 机台铭牌注射量 g（PS 基准） / Machine rated shot capacity in grams, PS basis
    fDensityRatio  : REAL                  ;  // 材料密度/PS 密度 / Material density over PS density
END_VAR
VAR_OUTPUT
    fReqMass       : REAL                  ;  // 单模所需总质量 g / Required mass per shot in grams
    fAvailMass     : REAL                  ;  // 折算后可用注射量 g / Usable shot capacity after conversion
    fUtilPct       : REAL                  ;  // 注射量利用率 % / Shot utilisation in percent
    bOverload      : BOOL                  ;  // 利用率 >100% / Utilisation above 100 percent
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_PLAS_SHOT_EFF     : REAL       := 0.85          ;  // 有效注射系数（料垫+回流损失） / Effective shot efficiency, cushion and back-flow loss
    DL_PLAS_MASS_MIN     : REAL       := 0.0           ;  // 质量下限哨兵 / Mass lower bound sentinel
END_VAR

(* 段 0：出口预置（四段式第一段） *)
FC_DL_PlasShotCapacityChk := FALSE;
bOk := FALSE;                                               // 成功标志预置失败 / Success flag preset to failure
bOverload := FALSE;                                         // 超载标志预置 / Overload flag preset
fReqMass := DL_PLAS_MASS_MIN;                               // 所需质量预置 / Required mass preset
fAvailMass := DL_PLAS_MASS_MIN;                             // 可用量预置 / Available mass preset
fUtilPct := 0.0;                                            // 利用率预置 / Utilisation preset

(* 段 1：全域闸（每项独立判，便于定位） *)
IF (fPartMass <= DL_PLAS_MASS_MIN) OR (fPartMass > 50000.0) THEN
    FC_DL_PlasShotCapacityChk := FALSE;                     // 单件质量越界 / Part mass out of range
    RETURN;
END_IF;
IF (nCav < 1) OR (nCav > 128) THEN
    FC_DL_PlasShotCapacityChk := FALSE;                     // 型腔数越界 / Cavity count out of range
    RETURN;
END_IF;
IF (fRunnerMass < DL_PLAS_MASS_MIN) OR (fRunnerMass > 20000.0) THEN
    FC_DL_PlasShotCapacityChk := FALSE;                     // 流道质量越界 / Runner mass out of range
    RETURN;
END_IF;
IF (fMaxShotPS <= DL_PLAS_MASS_MIN) OR (fMaxShotPS > 200000.0) THEN
    FC_DL_PlasShotCapacityChk := FALSE;                     // 铭牌注射量越界 / Rated capacity out of range
    RETURN;
END_IF;
IF (fDensityRatio < 0.85) OR (fDensityRatio > 1.45) THEN
    FC_DL_PlasShotCapacityChk := FALSE;                     // 密度比越界（超出即非热塑性注塑料）/ Density ratio out of range
    RETURN;
END_IF;

(* 段 2：计算（先算可用量并二次防除零） *)
fReqMass := fPartMass * INT_TO_REAL(nCav) + fRunnerMass;    // 单模总质量 / Total mass per shot
fAvailMass := fMaxShotPS * fDensityRatio * DL_PLAS_SHOT_EFF; // 密度折算 + 有效系数 / Density conversion plus efficiency
IF fAvailMass <= DL_PLAS_MASS_MIN THEN
    FC_DL_PlasShotCapacityChk := FALSE;                     // 可用量为零不可除 / Zero capacity, division forbidden
    RETURN;
END_IF;
fUtilPct := fReqMass / fAvailMass * 100.0;                  // 利用率 / Utilisation
bOverload := fUtilPct > 100.0;                              // 超铭牌即判超载 / Above nameplate means overload

(* 段 3：出口提交 *)
bOk := TRUE;
FC_DL_PlasShotCapacityChk := bOk;

END_FUNCTION
