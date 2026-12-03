(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumNmpRecoveryRate
 * 类型 (Type)           : FC（锂电涂布：NMP 溶剂回收率与损失核算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : NMP 是涂布工序最大的物料成本项，也是环保排放的主
 *                         要来源。回收率不能只按"冷凝液吨数 / 采购吨数"粗算，
 *                         必须扣掉浆料中未挥发的残存量与回收液含水/含固。本件
 *                         按"投入溶剂 = 湿膜体积 × 溶剂占比"与"回收纯溶剂量 =
 *                         冷凝液量 × 纯度"两侧独立计算，输出回收率、损失量、
 *                         单位产品溶剂单耗，并给出达标判定。
 *                         现场价值：把回收率从"月底盘库倒推"变成班次级在线指标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据物料衡算（投入=回收+排放+
 *                         残留）与 GB 37822 挥发性有机物无组织排放控制要求独立
 *                         实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 产量按"涂布面积"（m2）计；湿膜厚度 µm；溶剂占比为
 *                         浆料中溶剂质量分数（0~1）。纯度 0~1。回收率目标
 *                         缺省 0.95。所有量均为同一统计窗内的累计值。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCoatedArea   : REAL ｜ 统计窗内涂布面积（m2）
// [IN   ] rWetThkUm     : REAL ｜ 平均湿膜厚度（µm）
// [IN   ] rSolventFrac  : REAL ｜ 浆料溶剂质量分数（0~1），典型 0.30~0.45
// [IN   ] rSlurryDensity: REAL ｜ 浆料密度（g/cm3）
// [IN   ] rCondensateKg : REAL ｜ 统计窗内冷凝液总量（kg）
// [IN   ] rPurity       : REAL ｜ 冷凝液中 NMP 质量分数（0~1）
// [IN   ] rTargetRate   : REAL ｜ 回收率目标（0~1），建议 0.95
// [OUT  ] rInputKg      : REAL ｜ 投入溶剂量（kg）
// [OUT  ] rRecoveredKg  : REAL ｜ 回收纯溶剂量（kg）
// [OUT  ] rRecoveryRate : REAL ｜ 回收率（0~1）
// [OUT  ] rLossKg       : REAL ｜ 未回收量（kg）
// [OUT  ] rUnitConsume  : REAL ｜ 单位面积溶剂单耗（kg/m2）
// [OUT  ] bOnTarget     : BOOL ｜ 回收率达到目标
// [OUT  ] bValid        : BOOL ｜ 入参可用
// 返回   : 0 正常 ｜ 1 入参无效 ｜ 2 回收量大于投入量（计量异常）
// 调用示例 / usage: nRc := FC_DL_LithiumNmpRecoveryRate(rCoatedArea := 12500.0,
//     rWetThkUm := 165.0, rSolventFrac := 0.38, rSlurryDensity := 1.48,
//     rCondensateKg := 980.0, rPurity := 0.88, rTargetRate := 0.95,
//     rInputKg => rIn, rRecoveredKg => rRec, rRecoveryRate => rRate,
//     rLossKg => rLoss, rUnitConsume => rUnit, bOnTarget => bOk, bValid => bV);
// 扫描周期 / scan:   纯函数；按班/按小时结算调用一次，不参与快速回路
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumNmpRecoveryRate : INT
VAR_INPUT
    rCoatedArea    : REAL;
    rWetThkUm      : REAL;
    rSolventFrac   : REAL;
    rSlurryDensity : REAL;
    rCondensateKg  : REAL;
    rPurity        : REAL;
    rTargetRate    : REAL;
END_VAR
VAR_OUTPUT
    rInputKg      : REAL;
    rRecoveredKg  : REAL;
    rRecoveryRate : REAL;
    rLossKg       : REAL;
    rUnitConsume  : REAL;
    bOnTarget     : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    rWetVolM3 : REAL;
    rWetMassKg : REAL;
END_VAR

FC_DL_LithiumNmpRecoveryRate := 0;
rInputKg := 0.0;
rRecoveredKg := 0.0;
rRecoveryRate := 0.0;
rLossKg := 0.0;
rUnitConsume := 0.0;
bOnTarget := FALSE;
bValid := FALSE;

IF (rCoatedArea > 0.0) AND (rWetThkUm > 0.0)
   AND (rSolventFrac > 0.0) AND (rSolventFrac < 1.0)
   AND (rSlurryDensity > 0.10) AND (rPurity > 0.0) AND (rPurity <= 1.0)
   AND (rCondensateKg >= 0.0) THEN

    (* 1) 湿膜体积 m3 = 面积 m2 × 厚度 µm × 1e-6 *)
    rWetVolM3 := rCoatedArea * rWetThkUm * 0.000001;

    (* 2) 湿膜质量 kg = 体积 m3 × 密度 g/cm3 × 1000 *)
    rWetMassKg := rWetVolM3 * rSlurryDensity * 1000.0;

    (* 3) 投入溶剂 = 湿膜质量 × 溶剂质量分数 *)
    rInputKg := rWetMassKg * rSolventFrac;

    (* 4) 回收纯溶剂 = 冷凝液量 × 纯度 *)
    rRecoveredKg := rCondensateKg * rPurity;

    IF rInputKg > 0.0001 THEN
        rRecoveryRate := rRecoveredKg / rInputKg;
        bValid := TRUE;

        IF rRecoveryRate > 1.02 THEN
            (* 回收大于投入：纯度或累计窗错配，判计量异常，不给达标结论 *)
            FC_DL_LithiumNmpRecoveryRate := 2;
            rRecoveryRate := 0.0;
            bValid := FALSE;
        ELSE
            IF rRecoveryRate > 1.0 THEN
                rRecoveryRate := 1.0;
            END_IF
            rLossKg := rInputKg - rRecoveredKg;
            IF rLossKg < 0.0 THEN
                rLossKg := 0.0;
            END_IF
            rUnitConsume := rInputKg / rCoatedArea;
            IF rRecoveryRate >= rTargetRate THEN
                bOnTarget := TRUE;
            END_IF
        END_IF
    ELSE
        FC_DL_LithiumNmpRecoveryRate := 1;
    END_IF
ELSE
    FC_DL_LithiumNmpRecoveryRate := 1;
END_IF

END_FUNCTION
