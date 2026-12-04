(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgDieAttachGlueCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   装片（die attach）胶量与胶层厚度核算，并给出爬胶与空洞风险判定。
 *   ① 胶层厚度不是自由变量：给定胶点体积后厚度 = V/A，写死 25 µm 会让
 *      小芯片（0.5 mm²）胶量过薄（不足 2 µm）而大芯片过厚（>60 µm 溢胶）；
 *   ② 体积单位必须统一：点胶机常用 nl（纳升）、芯片面积用 mm²，
 *      1 nl 铺在 1 mm² 上恰为 1 µm——这层关系一旦错用（如把 nl 当 µl），
 *      厚度会差 1000 倍；
 *   ③ 溢胶（fillet）会爬上芯片侧面，超过芯片厚度的 25% 即判定溢胶风险，
 *      因为溢胶会顶到键合区造成虚焊。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 J-STD-029（芯片粘接材料
 *                         与工艺要求）第 4.3 节；JESD22-B117 第 5 章（剪切强度试样）；
 *                         典型胶层 10~40 µm 见《半导体封装工艺手册》第 6 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 体积 nl、面积 mm²、厚度 µm、质量 mg
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rDieAreaMm2  : REAL ｜ 芯片面积 mm²
// [IN ] rGlueVolNl   : REAL ｜ 单颗胶量 nl
// [IN ] rDieThickUm  : REAL ｜ 芯片厚度 µm
// [IN ] rFilletLimit : REAL ｜ 爬胶允许比例（占芯片厚度，典型 0.25）
// [OUT] rBondLineUm : REAL ｜ 胶层厚度 µm（= V/A 换算）
// [OUT] rGlueMassMg : REAL ｜ 胶量质量 mg（密度 1.2 g/cm³ 时）
// [OUT] bTooThin    : BOOL ｜ 胶层 < 5 µm（空洞与剥离风险）
// [OUT] bTooThick   : BOOL ｜ 胶层 > 60 µm（溢胶与热阻风险）
// [OUT] bFilletRisk : BOOL ｜ 爬胶超限
// [OUT] bBad        : BOOL ｜ 入参非法
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: BLT = V(nl)/A(mm²)（1 nl/mm² = 1 µm）；爬胶高 ≈ BLT*2
// 调用示例 / usage:
//   bOk := FC_DL_PkgDieAttachGlueCalc(rDieAreaMm2 := 4.0, rGlueVolNl := 80.0,
//            rDieThickUm := 200.0, rFilletLimit := 0.25, rBondLineUm => rBlt,
//            rGlueMassMg => rM, bTooThin => bT1, bTooThick => bT2,
//            bFilletRisk => bF, bBad => bB);
// 扫描周期 / scan:  换产品/换胶水时算一次；点胶量在线称重偏差 >10% 时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgDieAttachGlueCalc : BOOL
VAR_INPUT
    rDieAreaMm2  : REAL;   // 芯片面积 / Die area
    rGlueVolNl   : REAL;   // 胶量 / Glue volume
    rDieThickUm  : REAL;   // 芯片厚度 / Die thickness
    rFilletLimit : REAL;   // 爬胶允许比例 / Fillet limit
END_VAR
VAR_OUTPUT
    rBondLineUm : REAL;   // 胶层厚度 / Bond line thickness
    rGlueMassMg : REAL;   // 胶量质量 / Glue mass
    bTooThin    : BOOL;   // 过薄 / Too thin
    bTooThick   : BOOL;   // 过厚 / Too thick
    bFilletRisk : BOOL;   // 溢胶风险 / Fillet risk
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_BLT_MIN : REAL := 5.0;     // 下限 µm
    DL_BLT_MAX : REAL := 60.0;    // 上限 µm
    DL_DENSITY : REAL := 1.2;     // 胶密度 g/cm³
    DL_NL_TO_MM3 : REAL := 0.001; // 1 nl = 0.001 mm³
    DL_MM3_TO_CM3 : REAL := 0.001;// 1 mm³ = 0.001 cm³
    DL_G_TO_MG : REAL := 1000.0;  // g → mg
    DL_FILLET_K : REAL := 2.0;    // 单侧爬胶高 ≈ 2×BLT
END_VAR

FC_DL_PkgDieAttachGlueCalc := FALSE;
rBondLineUm := 0.0; rGlueMassMg := 0.0;
bTooThin := FALSE; bTooThick := FALSE; bFilletRisk := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rDieAreaMm2 <= 0.0) OR (rGlueVolNl <= 0.0) OR (rDieThickUm <= 0.0) OR
   (rFilletLimit <= 0.0) OR (rFilletLimit > 1.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜胶层厚度：nl/mm² 数值即 µm
rBondLineUm := rGlueVolNl / rDieAreaMm2;

// 段 3｜胶量质量：nl → mm³ → cm³ → g → mg
rGlueMassMg := rGlueVolNl * DL_NL_TO_MM3 * DL_MM3_TO_CM3 * DL_DENSITY * DL_G_TO_MG;

// 段 4｜三项判定
bTooThin := (rBondLineUm < DL_BLT_MIN);
bTooThick := (rBondLineUm > DL_BLT_MAX);
bFilletRisk := (rBondLineUm * DL_FILLET_K) > (rDieThickUm * rFilletLimit);

FC_DL_PkgDieAttachGlueCalc := TRUE;
END_FUNCTION
