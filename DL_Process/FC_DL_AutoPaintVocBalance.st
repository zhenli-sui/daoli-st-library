(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoPaintVocBalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·涂装环保
 * 功能 (Function)       :
 *   涂装 VOC 排放的溶剂平衡法：投入溶剂 − 回收 − 焚烧销毁 − 留在产品中 = 排放。
 *   四项都要扣，只扣焚烧会把 RTO 效率算成 100% 而排放仍超标；
 *   只扣回收则忽略了漆膜里带走的溶剂（约占 5%~10%），核算偏保守但不真实。
 *   输出同时给 kg 与 g/m²：法规按 g/m²（单位涂装面积）限值，企业内部核算按 kg 计成本。
 *   回收率/销毁率由 RTO 与溶剂回收装置的在线表给，本件不做测量，只做平衡。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；GB 24409（车辆涂料中有害物质限量）、GB 37822（挥发性有机物无组织排放）、HJ 733（泄漏检测）、EPA AP-42 第 4.2 章（溶剂平衡法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；耗漆或面积为 0、各回收比例之和 >100% 返回 FALSE
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPaint_kg     : REAL                     ｜ 本班耗漆量 kg
// [IN  ] fSolventPct   : REAL                     ｜ 涂料溶剂含量 %（质量）
// [IN  ] fRecoveryPct  : REAL                     ｜ 溶剂回收率 %
// [IN  ] fDestroyPct   : REAL                     ｜ RTO 销毁率 %
// [IN  ] fProductPct   : REAL                     ｜ 留在漆膜中的溶剂 %
// [IN  ] fArea_m2      : REAL                     ｜ 涂装面积 m²
// [IN  ] fLimit_gm2    : REAL                     ｜ 排放限值 g/m²
// [OUT ] fSolventIn_kg : REAL                     ｜ 投入溶剂量 kg
// [OUT ] fVoc_kg       : REAL                     ｜ 排放量 kg
// [OUT ] fVoc_gm2      : REAL                     ｜ 单位面积排放 g/m²
// [OUT ] bCompliant    : BOOL                     ｜ 未超限值
// 计算口径 / formula: VOC = m×s%×(1−rec−des−prod)；g/m² = VOC_kg×1000/A
// 调用示例 / usage:
//   bOk := FC_DL_AutoPaintVocBalance(fPaint_kg := 120.0, fSolventPct := 45.0,
//            fRecoveryPct := 8.0, fDestroyPct := 92.0, fProductPct := 6.0,
//            fArea_m2 := 900.0, fLimit_gm2 := 35.0, fSolventIn_kg => fIn,
//            fVoc_kg => fV, fVoc_gm2 => fG, bCompliant => bC);
//   // 投入 54 kg；剩余比例 = 1−0.08−0.92−0.06 = −0.06 → 负值说明比例自相矛盾（>100%）
//   // 正确配置应为 rec 8 + des 85 + prod 6 = 99% → VOC = 0.54 kg = 0.6 g/m² 达标
// 扫描周期 / scan:  每班核算一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoPaintVocBalance : BOOL
VAR_INPUT
    fPaint_kg      : REAL;
    fSolventPct    : REAL;
    fRecoveryPct   : REAL;
    fDestroyPct    : REAL;
    fProductPct    : REAL;
    fArea_m2       : REAL;
    fLimit_gm2     : REAL;
END_VAR
VAR_OUTPUT
    fSolventIn_kg  : REAL;
    fVoc_kg        : REAL;
    fVoc_gm2       : REAL;
    bCompliant     : BOOL;
END_VAR
VAR
    fIn            : REAL;
    fFrac          : REAL;
    fVoc           : REAL;
END_VAR
FC_DL_AutoPaintVocBalance := FALSE;
fSolventIn_kg := 0.0; fVoc_kg := 0.0; fVoc_gm2 := 0.0; bCompliant := FALSE;

// 段 1｜输入域
IF (fPaint_kg <= 0.0) OR (fArea_m2 <= 0.0) THEN
    RETURN;
END_IF;
IF (fSolventPct <= 0.0) OR (fSolventPct > 90.0) THEN
    RETURN;
END_IF;
IF (fRecoveryPct < 0.0) OR (fDestroyPct < 0.0) OR (fProductPct < 0.0) THEN
    RETURN;
END_IF;

// 段 2｜投入溶剂
fIn := fPaint_kg * fSolventPct / 100.0;
fSolventIn_kg := fIn;

// 段 3｜四项扣除；剩余比例为负说明配置自相矛盾，直接判 FALSE
fFrac := 1.0 - fRecoveryPct / 100.0 - fDestroyPct / 100.0 - fProductPct / 100.0;
IF fFrac < -0.001 THEN
    RETURN;
END_IF;
IF fFrac < 0.0 THEN
    fFrac := 0.0;
END_IF;
fVoc := fIn * fFrac;
fVoc_kg := fVoc;

// 段 4｜单位面积排放与合规
fVoc_gm2 := fVoc * 1000.0 / fArea_m2;
IF fVoc_gm2 <= fLimit_gm2 THEN
    bCompliant := TRUE;
END_IF;
FC_DL_AutoPaintVocBalance := TRUE;
END_FUNCTION
