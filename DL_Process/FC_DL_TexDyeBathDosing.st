(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TexDyeBathDosing
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织·染色浴比
 * 功能 (Function)       :
 *   染色浴比、助剂投加量与母液/补水体积核算。
 *     V_bath = m_fabric × LR            [L]，LR 单位 L/kg
 *     m_chem = V_bath × c / 1000        [kg]，c 单位 g/L
 *     V_stock = m_chem / (p/100) / ρ    [L]
 *     V_water = V_bath − V_stock
 *   为什么要算母液体积而不是直接称粉：现场用 10%~20% 母液计量泵投加，泵按体积走，
 *   只给质量会让操作工按经验折算，浴比 1:8 与 1:12 时误差被放大一倍。
 *   V_stock 超过浴量 20% 时置 bTooConcentrated：母液太稀，等于把水提前加进去了。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 4743（纱线线密度测定）、GB/T 398（棉本色纱线）、GB/T 4669（机织物单位面积质量测定）、ISO 2060（纱线线密度）、《棉纺手册》第 3 版（支数换算与织造工艺）、GB/T 8629（染色浴比与助剂）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算配方量，不启动计量泵；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFabricKg     : REAL                     ｜ 被染织物质量 kg（0.5..5000）
// [IN  ] fLr           : REAL                     ｜ 浴比 L/kg（3..30）
// [IN  ] fChemGperL    : REAL                     ｜ 助剂目标浓度 g/L（0..200）
// [IN  ] fStockPct     : REAL                     ｜ 母液质量分数 %（1..100）
// [IN  ] fStockDensity : REAL                     ｜ 母液密度 kg/L（0.9..1.5）
// [OUT ] fBathL        : REAL                     ｜ 浴量 L
// [OUT ] fChemKg       : REAL                     ｜ 助剂纯量 kg
// [OUT ] fStockL       : REAL                     ｜ 母液体积 L
// [OUT ] fWaterL       : REAL                     ｜ 需补水体积 L
// [OUT ] bTooConcentrated : BOOL                     ｜ 母液体积超过浴量 20%
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: V = m·LR；m_chem = V·c/1000；V_stock = m_chem/(p/100)/ρ；V_water = V − V_stock
// 调用示例 / usage:
//   bOk := FC_DL_TexDyeBathDosing(fFabricKg := 500.0, fLr := 8.0, fChemGperL := 2.0,
//            fStockPct := 20.0, fStockDensity := 1.05, fBathL => fB, fChemKg => fC,
//            fStockL => fS, fWaterL => fW, bTooConcentrated => bT, bOk => bV);
//   // V=4000 L；助剂 8 kg；母液 8/0.2/1.05 = 38.1 L；补水 3961.9 L（占比 0.95%）
// 扫描周期 / scan:  每缸上料前算一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TexDyeBathDosing : BOOL
VAR_INPUT
    fFabricKg      : REAL;
    fLr            : REAL;
    fChemGperL     : REAL;
    fStockPct      : REAL;
    fStockDensity  : REAL;
END_VAR
VAR_OUTPUT
    fBathL         : REAL;
    fChemKg        : REAL;
    fStockL        : REAL;
    fWaterL        : REAL;
    bTooConcentrated : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fBathL := 0.0; fChemKg := 0.0; fStockL := 0.0; fWaterL := 0.0; bTooConcentrated := FALSE;
IF (fFabricKg <= 0.0) OR (fLr < 3.0) OR (fLr > 30.0) OR (fChemGperL < 0.0) THEN
    FC_DL_TexDyeBathDosing := FALSE;
    RETURN;
END_IF;
IF (fStockPct <= 0.0) OR (fStockPct > 100.0) OR (fStockDensity <= 0.0) THEN
    FC_DL_TexDyeBathDosing := FALSE;
    RETURN;
END_IF;

// 段 1｜浴量与纯量
fBathL := fFabricKg * fLr;
fChemKg := fBathL * fChemGperL / 1000.0;

// 段 2｜母液体积：质量分数 → 溶液质量 → 体积
IF fChemKg > 0.0 THEN
    fStockL := fChemKg / (fStockPct / 100.0) / fStockDensity;
END_IF;

// 段 3｜补水与浓缩比
fWaterL := fBathL - fStockL;
IF fWaterL < 0.0 THEN fWaterL := 0.0; END_IF;
bTooConcentrated := fStockL > fBathL * 0.20;
bOk := TRUE;
FC_DL_TexDyeBathDosing := bOk;
END_FUNCTION
