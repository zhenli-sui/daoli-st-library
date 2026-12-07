(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationFrothRemovalCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   浮选泡沫层质量与更新周期（刮出能力校核）：
 *      泡沫层质量 = 厚度 × 槽面积 × 泡沫密度；更新周期 = 泡沫层质量 / 精矿刮出速率。
 *      更新周期过长（>8 min）说明"刮不出、泡沫憋在槽里"，精矿会在泡沫层内二次夹带上浮返溶，
 *      这是"精矿品位够但回收率上不去"的典型特征，调药无用，必须加刮板频次或减负荷。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 泡沫层厚度 mm、槽面积 m²、泡沫密度 kg/L、精矿（泡沫产品）kg/h
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFrothDepthMm    : REAL                       ｜ 泡沫层厚度 mm
// [IN  ] fCellAreaM2      : REAL                       ｜ 单槽液面面积 m²
// [IN  ] fFrothDensityKgL : REAL                       ｜ 泡沫密度 kg/L
// [IN  ] fFrothOutKgH     : REAL                       ｜ 泡沫产品刮出量 kg/h
// [OUT ] fFrothMassKg     : REAL                       ｜ 泡沫层持留质量 kg
// [OUT ] fRefreshMin      : REAL                       ｜ 泡沫更新周期 min
// [OUT ] bStarved         : BOOL                       ｜ 更新过慢（>8 min）
// [OUT ] bFlooded         : BOOL                       ｜ 更新过快（<0.8 min，易夹带）
// [LOC ] nVolM3           : REAL                       ｜ 泡沫层体积 m³
// 计算口径 / formula: Vf=δ·A；mf=Vf·ρ·1000；T=mf/(mout/60)
// 调用示例 / usage:
//   bOk := FC_DL_FlotationFrothRemovalCalc(fFrothDepthMm := 80.0, fCellAreaM2 := 16.0,
//           fFrothDensityKgL := 0.35, fFrothOutKgH := 6000.0, fFrothMassKg => fM,
//           fRefreshMin => fT);
//   // 期望输出: fM=448.0 fT=4.48
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FlotationFrothRemovalCalc : BOOL
VAR_INPUT
    fFrothDepthMm    : REAL                      ;  // 泡沫层厚度 mm / Froth depth
    fCellAreaM2      : REAL                      ;  // 单槽液面面积 m² / Cell surface area
    fFrothDensityKgL : REAL                      ;  // 泡沫密度 kg/L / Froth density
    fFrothOutKgH     : REAL                      ;  // 泡沫产品刮出量 kg/h / Froth removal rate
END_VAR
VAR_OUTPUT
    fFrothMassKg     : REAL                      ;  // 泡沫层持留质量 kg / Froth mass hold-up
    fRefreshMin      : REAL                      ;  // 泡沫更新周期 min / Froth refresh time
    bStarved         : BOOL                      ;  // 更新过慢（>8 min） / Under-scraped
    bFlooded         : BOOL                      ;  // 更新过快（<0.8 min，易夹带） / Over-scraped
END_VAR
VAR
    nVolM3           : REAL                      ;  // 泡沫层体积 m³ / Froth volume
END_VAR

IF (fFrothDepthMm <= 0.0) OR (fCellAreaM2 <= 0.0) OR (fFrothOutKgH <= 0.0) THEN
    fFrothMassKg := 0.0; fRefreshMin := 0.0; bStarved := TRUE; bFlooded := FALSE;
    FC_DL_FlotationFrothRemovalCalc := FALSE;
    RETURN;
END_IF;

nVolM3 := fFrothDepthMm / 1000.0 * fCellAreaM2;
fFrothMassKg := nVolM3 * fFrothDensityKgL * 1000.0;
fRefreshMin  := fFrothMassKg / (fFrothOutKgH / 60.0);

bStarved := fRefreshMin > 8.0;
bFlooded := fRefreshMin < 0.8;

FC_DL_FlotationFrothRemovalCalc := (bStarved = FALSE) AND (bFlooded = FALSE);

END_FUNCTION
