(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TexFabricGsmCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织·织物克重
 * 功能 (Function)       :
 *   机织物单位面积质量（克重）由经纬密度与纱线线密度推算。
 *     G = (Pw × Tw + Pf × Tf) / 100 × (1 + c/100)   [g/m²]
 *     Pw/Pf 为经/纬密（根/10 cm），Tw/Tf 为经纬纱 Tex，c 为织缩率 %。
 *   推导：每米经纱根数 = Pw×10，每根 1 m 质量 = Tw/1000 g → 经纱 g/m² = Pw×Tw/100。
 *   为什么织缩要单独乘：纬纱在布身里是波浪形，实际用纱比布长多 3%~8%，不乘会低估克重，
 *   直接导致克重公差（±3%）判错，整批布被判降等。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 4743（纱线线密度测定）、GB/T 398（棉本色纱线）、GB/T 4669（机织物单位面积质量测定）、ISO 2060（纱线线密度）、《棉纺手册》第 3 版（支数换算与织造工艺）、GB/T 8629（染色浴比与助剂）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算理论克重，不含浆料与回潮；输入越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nWarpPer10cm  : INT                      ｜ 经密 根/10cm（10..1200）
// [IN  ] nWeftPer10cm  : INT                      ｜ 纬密 根/10cm（10..1200）
// [IN  ] fTexWarp      : REAL                     ｜ 经纱线密度 Tex（2..200）
// [IN  ] fTexWeft      : REAL                     ｜ 纬纱线密度 Tex（2..200）
// [IN  ] fCrimpPct     : REAL                     ｜ 织缩率 %（0..20）
// [OUT ] fGsm          : REAL                     ｜ 理论克重 g/m²
// [OUT ] fWarpSharePct : REAL                     ｜ 经纱占比 %
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: G = (Pw·Tw + Pf·Tf)/100·(1+c/100)
// 调用示例 / usage:
//   bOk := FC_DL_TexFabricGsmCalc(nWarpPer10cm := 520, nWeftPer10cm := 280,
//            fTexWarp := 14.6, fTexWeft := 14.6, fCrimpPct := 5.0, fGsm => fG,
//            fWarpSharePct => fS, bOk => bV);
//   // (520×14.6 + 280×14.6)/100 = 116.8；×1.05 = 122.6 g/m²
// 扫描周期 / scan:  品种上机前核算；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TexFabricGsmCalc : BOOL
VAR_INPUT
    nWarpPer10cm   : INT;
    nWeftPer10cm   : INT;
    fTexWarp       : REAL;
    fTexWeft       : REAL;
    fCrimpPct      : REAL;
END_VAR
VAR_OUTPUT
    fGsm           : REAL;
    fWarpSharePct  : REAL;
    bOk            : BOOL;
END_VAR
VAR
    fGw            : REAL;
    fGf            : REAL;
    fNw            : REAL;
    fNf            : REAL;
END_VAR
bOk := FALSE; fGsm := 0.0; fWarpSharePct := 0.0;
IF (nWarpPer10cm < 10) OR (nWarpPer10cm > 1200) OR (nWeftPer10cm < 10) OR (nWeftPer10cm > 1200) THEN
    FC_DL_TexFabricGsmCalc := FALSE;
    RETURN;
END_IF;
IF (fTexWarp < 2.0) OR (fTexWarp > 200.0) OR (fTexWeft < 2.0) OR (fTexWeft > 200.0) THEN
    FC_DL_TexFabricGsmCalc := FALSE;
    RETURN;
END_IF;
IF (fCrimpPct < 0.0) OR (fCrimpPct > 20.0) THEN
    FC_DL_TexFabricGsmCalc := FALSE;
    RETURN;
END_IF;

// 段 1｜经/纬分量（根/10cm × Tex / 100 = g/m²）
fNw := INT_TO_REAL(nWarpPer10cm);
fNf := INT_TO_REAL(nWeftPer10cm);
fGw := fNw * fTexWarp / 100.0;
fGf := fNf * fTexWeft / 100.0;

// 段 2｜织缩修正与合计
fGsm := (fGw + fGf) * (1.0 + fCrimpPct / 100.0);

// 段 3｜经纱占比（判定浆纱与经向强力的权重）
IF fGsm > 0.0001 THEN
    fWarpSharePct := fGw / (fGw + fGf) * 100.0;
END_IF;

bOk := TRUE;
FC_DL_TexFabricGsmCalc := bOk;
END_FUNCTION
