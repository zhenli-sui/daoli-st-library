(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineDustSuppressionAirCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下通风
 * 功能 (Function)       :
 *   按粉尘产生率计算除尘风量与所需除尘器效率，并校核风量是否满足风速下限。
 *   ① 单位换算是本件的主要陷阱：产生率常用 g/min，允许浓度用 mg/m³，
 *      风量用 m³/min。漏乘 1000 会把风量算小 1000 倍——看起来"只需 12 m³/min"，
 *      实际要 12,000 m³/min，属量级错；
 *   ② 分母为「允许浓度 − 入流粉尘浓度」，入风流本身带 0.5~2 mg/m³，
 *      在允许 4 mg/m³（呼吸性粉尘 2.5 mg/m³）时占比不小，忽略会低估 30%；
 *   ③ 风量同时受最低排尘风速约束（0.15 m/s 岩巷、0.25 m/s 煤巷），
 *      两者取大，不能只按浓度算——浓度达标但风速不足，粉尘就地沉积再扬起。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GBZ 2.1-2019 第 5 章
 *                         （呼吸性粉尘时间加权容许浓度 2.5 mg/m³）；《煤矿安全规程》
 *                         第 135/138 条（排尘风速）；AQ 4217 除尘风量设计导则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 产生率 g/min，浓度 mg/m³，风量 m³/min，断面 m²
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rDustRate     : REAL ｜ 粉尘产生率 g/min
// [IN ] rAllowConc    : REAL ｜ 允许浓度 mg/m³（总尘 4，呼尘 2.5）
// [IN ] rIntakeConc   : REAL ｜ 入流粉尘浓度 mg/m³
// [IN ] rNetArea      : REAL ｜ 巷道净断面 m²
// [IN ] rMinVelocity  : REAL ｜ 最低排尘风速 m/s（岩巷 0.15，煤巷 0.25）
// [OUT] rByDust       : REAL ｜ 按浓度所需风量 m³/min
// [OUT] rByVelocity   : REAL ｜ 按风速所需风量 m³/min
// [OUT] rAirDemand    : REAL ｜ 取大后的除尘风量 m³/min
// [OUT] rCollectorEff : REAL ｜ 若风量受限，所需除尘器效率 %
// [OUT] nCriterion    : INT  ｜ 1=浓度 2=风速
// [OUT] bBad          : BOOL ｜ 入参非法
// [RET] 可用          : BOOL（非 bBad）
// 计算口径 / formula: Qd = G*1000/(Callow-C0)；Qv = v*S*60；取大
// 调用示例 / usage:
//   bOk := FC_DL_MineDustSuppressionAirCalc(rDustRate := 120.0, rAllowConc := 4.0,
//            rIntakeConc := 0.8, rNetArea := 12.0, rMinVelocity := 0.25,
//            rByDust => rQd, rByVelocity => rQv, rAirDemand => rQ,
//            rCollectorEff => rE, nCriterion => nC, bBad => bB);
// 扫描周期 / scan:  采掘工艺变更或粉尘监测超标时算一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineDustSuppressionAirCalc : BOOL
VAR_INPUT
    rDustRate    : REAL;   // 产生率 / Dust generation
    rAllowConc   : REAL;   // 允许浓度 / Allowable concentration
    rIntakeConc  : REAL;   // 入流浓度 / Intake concentration
    rNetArea     : REAL;   // 净断面 / Net area
    rMinVelocity : REAL;   // 最低风速 / Minimum velocity
END_VAR
VAR_OUTPUT
    rByDust       : REAL;   // 浓度判据 / By concentration
    rByVelocity   : REAL;   // 风速判据 / By velocity
    rAirDemand    : REAL;   // 除尘风量 / Dust control airflow
    rCollectorEff : REAL;   // 所需除尘效率 / Required collector efficiency
    nCriterion    : INT;    // 控制判据 / Governing criterion
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_G_TO_MG : REAL := 1000.0;   // g → mg
    DL_SEC_MIN : REAL := 60.0;     // s → min
END_VAR

FC_DL_MineDustSuppressionAirCalc := FALSE;
rByDust := 0.0; rByVelocity := 0.0; rAirDemand := 0.0; rCollectorEff := 0.0;
nCriterion := 0; bBad := FALSE;

// 段 1｜入参校验
IF (rDustRate < 0.0) OR (rNetArea <= 0.0) OR (rMinVelocity < 0.0) OR
   (rAllowConc <= rIntakeConc) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜浓度判据：g/min → mg/min 必须乘 1000
rByDust := rDustRate * DL_G_TO_MG / (rAllowConc - rIntakeConc);

// 段 3｜风速判据：m/s × m² × 60
rByVelocity := rMinVelocity * rNetArea * DL_SEC_MIN;

// 段 4｜取大
IF rByDust >= rByVelocity THEN
    rAirDemand := rByDust;
    nCriterion := 1;
ELSE
    rAirDemand := rByVelocity;
    nCriterion := 2;
END_IF;

// 段 5｜若现场风量只按风速判据给，则浓度侧需靠除尘器补足，
//        所需效率 = 1 − 目标排出量/产生量（在 Qv 风量下）
IF (nCriterion = 2) AND (rByDust > 0.0) THEN
    rCollectorEff := (1.0 - rByVelocity / rByDust) * 100.0;
    IF rCollectorEff < 0.0 THEN
        rCollectorEff := 0.0;
    END_IF;
ELSE
    rCollectorEff := 0.0;
END_IF;

FC_DL_MineDustSuppressionAirCalc := TRUE;
END_FUNCTION
