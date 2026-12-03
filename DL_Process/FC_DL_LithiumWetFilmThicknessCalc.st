(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumWetFilmThicknessCalc
 * 类型 (Type)           : FC（锂电涂布：面密度目标 → 湿膜厚度换算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 涂布工序的给定值来自"面密度（mg/cm2）"，而模头垫片
 *                         与涂布间隙按"湿膜厚度（µm）"设定，二者之间差一个
 *                         固含量与浆料密度。本件把面密度目标反算成湿膜厚度，
 *                         并给出干膜厚度与单面分摊，供模头选型/间隙设定使用。
 *                         现场价值：手工换算常用"固含量当厚度折扣"这一错误
 *                         口径，导致首件面密度系统性偏低 8~15%，本件把口径
 *                         钉死在质量守恒上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据质量守恒（面密度 = 密度 ×
 *                         厚度 × 固含量）与 GB/T 24533 涂布工序术语独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 面密度单位 mg/cm2（双面则为两面合计）；密度 g/cm3；
 *                         固含量 0~1 小数。干膜厚度按"干膜密度 ≈ 浆料密度 ×
 *                         固含量"近似（无孔隙修正），需精确时请另用辊压后实测
 *                         密度替换。湿膜 > 400µm 视为超工艺窗口，返回 2。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rArealTarget   : REAL ｜ 目标面密度（mg/cm2），双面时为两面合计
// [IN   ] rSlurryDensity : REAL ｜ 浆料密度（g/cm3），典型 1.35~1.75
// [IN   ] rSolidRatio    : REAL ｜ 固含量（0~1 小数），典型 0.55~0.72
// [IN   ] bDoubleSide    : BOOL ｜ TRUE = 双面涂布，面密度按两面均分
// [OUT  ] rWetThkUm      : REAL ｜ 单面湿膜厚度（µm）
// [OUT  ] rDryThkUm      : REAL ｜ 单面干膜厚度（µm，近似值）
// [OUT  ] rArealPerSide  : REAL ｜ 单面分摊面密度（mg/cm2）
// [OUT  ] bValid         : BOOL ｜ 入参在物理有效区间内
// 返回   : 0 正常 ｜ 1 入参无效 ｜ 2 湿膜超出工艺窗口（>400µm）
// 调用示例 / usage: nRc := FC_DL_LithiumWetFilmThicknessCalc(
//     rArealTarget := 18.5, rSlurryDensity := 1.52, rSolidRatio := 0.64,
//     bDoubleSide := TRUE, rWetThkUm => rWet, rDryThkUm => rDry,
//     rArealPerSide => rPer, bValid => bOk);
// 扫描周期 / scan:   纯函数、无内部状态；换规格或换浆料时调用一次即可，
//                    也可每周期调用（约 6 次浮点运算，开销可忽略）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumWetFilmThicknessCalc : INT
VAR_INPUT
    rArealTarget   : REAL;
    rSlurryDensity : REAL;
    rSolidRatio    : REAL;
    bDoubleSide    : BOOL;
END_VAR
VAR_OUTPUT
    rWetThkUm     : REAL;
    rDryThkUm     : REAL;
    rArealPerSide : REAL;
    bValid        : BOOL;
END_VAR
VAR
    rArealGm2 : REAL;
    rThk      : REAL;
END_VAR

FC_DL_LithiumWetFilmThicknessCalc := 0;
rWetThkUm := 0.0;
rDryThkUm := 0.0;
rArealPerSide := 0.0;
bValid := FALSE;

(* 1) 物理有效区间：密度必须 >0.1（防除零），固含量 (0,1] *)
IF (rSlurryDensity > 0.10) AND (rSolidRatio > 0.05)
   AND (rSolidRatio <= 1.0) AND (rArealTarget > 0.0) THEN

    (* 2) 单面分摊 *)
    IF bDoubleSide THEN
        rArealPerSide := rArealTarget / 2.0;
    ELSE
        rArealPerSide := rArealTarget;
    END_IF

    (* 3) mg/cm2 → g/m2（×10），再除 (密度×固含量) 得 µm *)
    rArealGm2 := rArealPerSide * 10.0;
    rThk := rArealGm2 / (rSlurryDensity * rSolidRatio);
    rWetThkUm := rThk;
    rDryThkUm := rThk * rSolidRatio;
    bValid := TRUE;

    (* 4) 工艺窗口：湿膜过厚会流挂，过薄模头无法稳定出料 *)
    IF (rWetThkUm > 400.0) OR (rWetThkUm < 20.0) THEN
        FC_DL_LithiumWetFilmThicknessCalc := 2;
    END_IF
ELSE
    FC_DL_LithiumWetFilmThicknessCalc := 1;
END_IF

END_FUNCTION
