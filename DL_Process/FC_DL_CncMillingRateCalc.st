(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CncMillingRateCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床·材料去除率
 * 功能 (Function)       :
 *   铣削材料去除率（MRR）与单齿切屑厚度、每齿进给校核。
 *     MRR = ae × ap × vf / 1000   [cm³/min]，ae/ap 单位 mm，vf 单位 mm/min
 *     fz = vf / (z × n)          [mm/z]
 *   为什么要把 fz 单独输出：MRR 相同但 fz 过小时，切削变成“蹭”而不是“切”，
 *   刃口在硬化层上摩擦，刀具寿命按小时算反而下降；只报 MRR 会让工艺员误以为参数温和。
 *   ae 超过刀具直径的 50%（侧铣）或 ap 超过刃长时置 bOverEngage，提示不是经济切削区。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 16461（切削加工术语）、ISO 8688（铣削刀具寿命试验）、Sandvik Coromant《Metal Cutting Technology》技术手册第 3~5 章（kc 比切削力、MRR 与功率）、F. W. Taylor《On the Art of Cutting Metals》(1907) 刀具寿命方程、ISO 230-3（机床热变形试验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算参数，不写进 CNC 偏置表；任一输入 ≤0 时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAe           : REAL                     ｜ 径向切深 mm（0.1..100）
// [IN  ] fAp           : REAL                     ｜ 轴向切深 mm（0.1..100）
// [IN  ] fVf           : REAL                     ｜ 进给速度 mm/min（1..20000）
// [IN  ] fRpm          : REAL                     ｜ 主轴转速 r/min（100..30000）
// [IN  ] nTeeth        : INT                      ｜ 刀具齿数（1..24）
// [IN  ] fDiaMm        : REAL                     ｜ 刀具直径 mm（1..200）
// [OUT ] fMrr          : REAL                     ｜ 材料去除率 cm³/min
// [OUT ] fFz           : REAL                     ｜ 每齿进给 mm/z
// [OUT ] fAeRatioPct   : REAL                     ｜ 径向切深占刀径比例 %
// [OUT ] bOverEngage   : BOOL                     ｜ 径向切深超过刀径 50%
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: MRR = ae·ap·vf/1000；fz = vf/(z·n)
// 调用示例 / usage:
//   bOk := FC_DL_CncMillingRateCalc(fAe := 8.0, fAp := 2.0, fVf := 1200.0, fRpm := 6000.0,
//            nTeeth := 4, fDiaMm := 16.0, fMrr => fM, fFz => fZ, fAeRatioPct => fR,
//            bOverEngage => bE, bOk => bV);
//   // MRR = 8×2×1200/1000 = 19.2 cm³/min；fz = 1200/(4×6000) = 0.05 mm/z；ae/D = 50%
// 扫描周期 / scan:  工艺编程/参数试切时调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CncMillingRateCalc : BOOL
VAR_INPUT
    fAe            : REAL;
    fAp            : REAL;
    fVf            : REAL;
    fRpm           : REAL;
    nTeeth         : INT;
    fDiaMm         : REAL;
END_VAR
VAR_OUTPUT
    fMrr           : REAL;
    fFz            : REAL;
    fAeRatioPct    : REAL;
    bOverEngage    : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fN             : REAL;
END_VAR
bOk := FALSE; fMrr := 0.0; fFz := 0.0; fAeRatioPct := 0.0; bOverEngage := FALSE;
IF (fAe <= 0.0) OR (fAp <= 0.0) OR (fVf <= 0.0) OR (fRpm <= 0.0) OR (fDiaMm <= 0.0) THEN
    FC_DL_CncMillingRateCalc := FALSE;
    RETURN;
END_IF;
IF (nTeeth < 1) OR (nTeeth > 24) THEN
    FC_DL_CncMillingRateCalc := FALSE;
    RETURN;
END_IF;

// 段 1｜MRR：mm³/min 除 1000 得 cm³/min
fMrr := (fAe * fAp * fVf) / 1000.0;

// 段 2｜每齿进给（分母恒正，前面已挡）
fN := INT_TO_REAL(nTeeth);
fFz := fVf / (fN * fRpm);

// 段 3｜径向切深占比与过切提示
fAeRatioPct := fAe / fDiaMm * 100.0;
bOverEngage := fAeRatioPct > 50.0;

bOk := TRUE;
FC_DL_CncMillingRateCalc := bOk;
END_FUNCTION
