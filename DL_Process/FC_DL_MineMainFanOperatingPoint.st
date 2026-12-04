(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineMainFanOperatingPoint
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下通风
 * 功能 (Function)       :
 *   主扇工况点求解：风机静压曲线 H = H0 − a·Q² 与矿井阻力曲线 h = R·Q² 的交点。
 *   ① 两条曲线都是二次曲线，交点在 Q 上是解析解 Q = sqrt(H0/(a+R))，
 *      不需要迭代；用迭代反而在 a+R 很小时发散；
 *   ② H0 是「风量趋零时的最大静压」，a 是「风机内阻」——把厂家曲线上的
 *      额定点 (Qn,Hn) 直接当 H0 用会把工况风量高估 20~40%；
 *   ③ 求出的工况风量须与需风量比较：不足时优先降阻（R）而不是加风机，
 *      因为轴功率与 Q 立方相关，加风机往往只换来 10% 风量却多耗 40% 电。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《矿井通风与安全》（王德明）
 *                         第 4 章风机特性与工况点；GB/T 1236-2017 第 6 章
 *                         （风机性能曲线换算）；MT/T 421 主通风机技术条件
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；需 SQRT
 * 接口约定 (Contract)   : 风量 m³/s，压力 Pa；a 与 R 均为 Pa/(m³/s)²
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rFanH0      : REAL ｜ 风机零风量静压 Pa
// [IN ] rFanA       : REAL ｜ 风机内阻系数 Pa/(m³/s)²
// [IN ] rMineR      : REAL ｜ 矿井总风阻 Pa/(m³/s)²
// [IN ] rNeedAir    : REAL ｜ 需风量 m³/s（用于不足判定）
// [OUT] rOpAir      : REAL ｜ 工况风量 m³/s
// [OUT] rOpPress    : REAL ｜ 工况静压 Pa
// [OUT] bEnough     : BOOL ｜ 工况风量 >= 需风量
// [OUT] rShortRatio : REAL ｜ 缺口比例（0 表示无缺口）
// [OUT] bBad        : BOOL ｜ 入参非法
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: Q = SQRT(H0/(a+R))；H = R*Q²
// 调用示例 / usage:
//   bOk := FC_DL_MineMainFanOperatingPoint(rFanH0 := 3200.0, rFanA := 0.045,
//            rMineR := 0.012, rNeedAir := 240.0, rOpAir => rQ, rOpPress => rH,
//            bEnough => bE, rShortRatio => rS, bBad => bB);
// 扫描周期 / scan:  通风系统改造后算一次；风门开闭变化 >10% 时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineMainFanOperatingPoint : BOOL
VAR_INPUT
    rFanH0   : REAL;   // 零风量静压 / Shutoff pressure
    rFanA    : REAL;   // 风机内阻 / Fan internal resistance
    rMineR   : REAL;   // 矿井风阻 / Mine resistance
    rNeedAir : REAL;   // 需风量 / Required airflow
END_VAR
VAR_OUTPUT
    rOpAir      : REAL;   // 工况风量 / Operating airflow
    rOpPress    : REAL;   // 工况静压 / Operating pressure
    bEnough     : BOOL;   // 风量够 / Airflow sufficient
    rShortRatio : REAL;   // 缺口比例 / Shortfall ratio
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDen : REAL;          // 分母 / Denominator
END_VAR

FC_DL_MineMainFanOperatingPoint := FALSE;
rOpAir := 0.0; rOpPress := 0.0; bEnough := FALSE; rShortRatio := 0.0; bBad := FALSE;

// 段 1｜入参校验：H0 与分母都必须为正，否则无交点
IF (rFanH0 <= 0.0) OR (rFanA < 0.0) OR (rMineR <= 0.0) OR (rNeedAir < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDen := rFanA + rMineR;
IF rDen <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜解析交点
rOpAir := SQRT(rFanH0 / rDen);
rOpPress := rMineR * rOpAir * rOpAir;

// 段 3｜够不够用，缺口按需风量归一
IF rNeedAir > 0.0 THEN
    bEnough := (rOpAir >= rNeedAir);
    IF bEnough THEN
        rShortRatio := 0.0;
    ELSE
        rShortRatio := (rNeedAir - rOpAir) / rNeedAir;
    END_IF;
ELSE
    bEnough := TRUE;
    rShortRatio := 0.0;
END_IF;

FC_DL_MineMainFanOperatingPoint := TRUE;
END_FUNCTION
