(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgLeadTrimFormCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   引脚切筋成型（trim & form）：成型后脚长、弯曲回弹补偿与共面度核算。
 *   ① 成型脚长要扣掉「弯曲圆弧占用的展开长度」：圆弧半径 R、转角 90° 时
 *      圆心角 π/2，展开长度 = R·π/2，忽略它会让脚长偏长 0.3~0.8 mm，
 *      直接导致贴片虚焊或超出焊盘；
 *   ② 金属回弹使实际成型角小于模具角 0.5°~2°，需按材料屈服强度补偿，
 *      本件以 rSpringbackDeg 传入（铜合金 0.8~1.5°，合金 42 约 1.5~2.5°）；
 *   ③ 共面度（coplanarity）是所有脚尖相对基准面的最大偏差，不是单脚长度
 *      偏差；把脚长离散当共面度是常见混淆，本件分开输出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JEDEC J-STD-046 / TO-220、
 *                         SOP/QFN 外形标准（JESD22-B113 共面度测量方法）；
 *                         弯曲展开与回弹见《冲压工艺学》第 4 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 长度 mm，角度度；共面度 mm
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rTotalLenMm    : REAL ｜ 引脚展开总长 mm（切筋后、成型前）
// [IN ] rBendRadiusMm  : REAL ｜ 成型弯曲半径（内半径）mm
// [IN ] rFormAngleDeg : REAL ｜ 目标成型角（90 为鸥翼脚）
// [IN ] rSpringbackDeg: REAL ｜ 材料回弹角（度，需从模具角里补回来）
// [IN ] rFootLenMinMm : REAL ｜ 焊盘最小搭接长度 mm（工艺要求）
// [IN ] rCoplanarMm   : REAL ｜ 实测共面度偏差 mm
// [OUT] rFootLenMm   : REAL ｜ 成型后脚长（水平段）mm
// [OUT] rMoldAngleDeg: REAL ｜ 模具应设定的角度（含回弹补偿）
// [OUT] bFootOk      : BOOL ｜ 脚长满足最小搭接
// [OUT] bCoplanarOk  : BOOL ｜ 共面度 ≤ 0.10 mm（SOP/QFN 常规判据）
// [OUT] bBad         : BOOL ｜ 入参非法
// [RET] 可用         : BOOL（非 bBad）
// 计算口径 / formula: 圆弧展开 = R*θ(rad)；脚长 = 总长 − 圆弧展开
// 调用示例 / usage:
//   bOk := FC_DL_PkgLeadTrimFormCalc(rTotalLenMm := 2.60, rBendRadiusMm := 0.20,
//            rFormAngleDeg := 90.0, rSpringbackDeg := 1.2, rFootLenMinMm := 0.60,
//            rCoplanarMm := 0.06, rFootLenMm => rF, rMoldAngleDeg => rA,
//            bFootOk => bFo, bCoplanarOk => rC, bBad => bB);
// 扫描周期 / scan:  换模具/换框架时算一次；首件共面度实测后复核
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgLeadTrimFormCalc : BOOL
VAR_INPUT
    rTotalLenMm    : REAL;   // 展开总长 / Total developed length
    rBendRadiusMm  : REAL;   // 弯曲半径 / Bend radius
    rFormAngleDeg  : REAL;   // 成型角 / Form angle
    rSpringbackDeg : REAL;   // 回弹角 / Springback
    rFootLenMinMm  : REAL;   // 最小搭接 / Minimum foot length
    rCoplanarMm    : REAL;   // 共面度 / Coplanarity
END_VAR
VAR_OUTPUT
    rFootLenMm    : REAL;   // 脚长 / Foot length
    rMoldAngleDeg : REAL;   // 模具角 / Mold angle
    bFootOk       : BOOL;   // 脚长达标 / Foot ok
    bCoplanarOk   : BOOL;   // 共面度合格 / Coplanar ok
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rRad   : REAL;   // 弧度 / Radians
    rArcMm : REAL;   // 圆弧展开 / Arc developed length
END_VAR
VAR CONSTANT
    DL_PI        : REAL := 3.14159265;
    DL_DEG       : REAL := 180.0;
    DL_COPLANAR  : REAL := 0.10;   // 共面度上限 mm
END_VAR

FC_DL_PkgLeadTrimFormCalc := FALSE;
rFootLenMm := 0.0; rMoldAngleDeg := 0.0; bFootOk := FALSE; bCoplanarOk := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rTotalLenMm <= 0.0) OR (rBendRadiusMm < 0.0) OR (rFormAngleDeg <= 0.0) OR
   (rFormAngleDeg > 180.0) OR (rSpringbackDeg < 0.0) OR (rSpringbackDeg > 10.0) OR
   (rFootLenMinMm < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜圆弧展开长度（度 → 弧度）
rRad := rFormAngleDeg * DL_PI / DL_DEG;
rArcMm := rBendRadiusMm * rRad;

// 段 3｜脚长 = 展开总长 − 圆弧占用（不能漏）
rFootLenMm := rTotalLenMm - rArcMm;
IF rFootLenMm < 0.0 THEN
    rFootLenMm := 0.0;
END_IF;

// 段 4｜模具角含回弹补偿
rMoldAngleDeg := rFormAngleDeg + rSpringbackDeg;

// 段 5｜两项判定
bFootOk := (rFootLenMm >= rFootLenMinMm);
bCoplanarOk := (rCoplanarMm >= 0.0) AND (rCoplanarMm <= DL_COPLANAR);

FC_DL_PkgLeadTrimFormCalc := TRUE;
END_FUNCTION
