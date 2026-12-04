(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineAirwayResistanceCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下通风
 * 功能 (Function)       :
 *   井巷摩擦风阻与摩擦阻力计算：R = α·L·U/S³，h = R·Q²。
 *   ① 断面积在分母是三次方，不是平方：把 S² 写进分母会让小断面巷道风阻偏小
 *      一个量级，通风网络解算整体失真；
 *   ② α（摩擦阻力系数）单位是 N·s²/m⁴，取值与支护形式强相关：
 *      锚喷 0.008~0.012、砌碹 0.004~0.006、木棚 0.015~0.02、裸岩 0.02~0.03；
 *      单位混用（用 kgf·s²/m⁴）会差 9.8 倍；
 *   ③ 局部阻力（弯头、分岔、风门）不在此式内，工程上按摩擦阻力的 10~20%
 *      附加，本件以 rLocalRatio 显式传入，避免被悄悄忽略。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《矿井通风与安全》（王德明）
 *                         第 2 章摩擦阻力公式与 α 取值表；MT/T 1152 矿井通风阻力
 *                         测定方法；GB 16423-2020 第 6.4 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : L/m、U/m、S/m²、Q/(m³/s)、α/(N·s²/m⁴) → R/(N·s²/m⁸)、h/Pa
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rAlpha      : REAL ｜ 摩擦阻力系数 N·s²/m⁴（锚喷 0.008~0.012）
// [IN ] rLength     : REAL ｜ 巷道长度 m
// [IN ] rPerimeter  : REAL ｜ 巷道周界 m
// [IN ] rArea       : REAL ｜ 断面积 m²
// [IN ] rAirflow    : REAL ｜ 通过风量 m³/s
// [IN ] rLocalRatio : REAL ｜ 局部阻力附加比例 0.10~0.20
// [OUT] rResist     : REAL ｜ 摩擦风阻 N·s²/m⁸
// [OUT] rDrop       : REAL ｜ 摩擦阻力 Pa
// [OUT] rDropTotal  : REAL ｜ 含局部阻力的总阻力 Pa
// [OUT] rVelocity   : REAL ｜ 巷道风速 m/s（校核最低/最高风速用）
// [OUT] bBad        : BOOL ｜ 入参非法
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: R = α·L·U/S³；h = R·Q²；htotal = h·(1+k)；v = Q/S
// 调用示例 / usage:
//   bOk := FC_DL_MineAirwayResistanceCalc(rAlpha := 0.010, rLength := 850.0,
//            rPerimeter := 13.2, rArea := 12.5, rAirflow := 18.0,
//            rLocalRatio := 0.15, rResist => rR, rDrop => rH,
//            rDropTotal => rHt, rVelocity => rV, bBad => bB);
// 扫描周期 / scan:  通风网络建模时算一次；巷道延伸 >200 m 时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineAirwayResistanceCalc : BOOL
VAR_INPUT
    rAlpha      : REAL;   // 摩擦阻力系数 / Friction factor
    rLength     : REAL;   // 长度 / Length
    rPerimeter  : REAL;   // 周界 / Perimeter
    rArea       : REAL;   // 断面积 / Cross section area
    rAirflow    : REAL;   // 风量 / Airflow
    rLocalRatio : REAL;   // 局部阻力比例 / Local loss ratio
END_VAR
VAR_OUTPUT
    rResist    : REAL;   // 风阻 / Resistance
    rDrop      : REAL;   // 摩擦阻力 / Friction pressure drop
    rDropTotal : REAL;   // 总阻力 / Total pressure drop
    rVelocity  : REAL;   // 风速 / Air velocity
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rS3 : REAL;          // 断面积立方 / Area cubed
END_VAR

FC_DL_MineAirwayResistanceCalc := FALSE;
rResist := 0.0; rDrop := 0.0; rDropTotal := 0.0; rVelocity := 0.0; bBad := FALSE;

// 段 1｜入参校验：几何量为正，比例不越界
IF (rAlpha <= 0.0) OR (rLength <= 0.0) OR (rPerimeter <= 0.0) OR (rArea <= 0.0) OR
   (rAirflow < 0.0) OR (rLocalRatio < 0.0) OR (rLocalRatio > 1.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜断面三次方（分母），不是平方
rS3 := rArea * rArea * rArea;

// 段 3｜风阻与阻力
rResist := rAlpha * rLength * rPerimeter / rS3;
rDrop := rResist * rAirflow * rAirflow;
rDropTotal := rDrop * (1.0 + rLocalRatio);

// 段 4｜风速：Q/S，用于校核 0.15 m/s 下限与 4 m/s 上限（采场 8 m/s 上限另件）
rVelocity := rAirflow / rArea;

FC_DL_MineAirwayResistanceCalc := TRUE;
END_FUNCTION
