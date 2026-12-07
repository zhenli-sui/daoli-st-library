(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortRtgWheelLoadDist
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（RTG 轮压分配）
 * 功能 (Function)       :
 *   RTG 轮胎吊八轮支反力分配：按起升载荷与小车位置做静力分配，给出最大单轮轮压与差异率。
 *   轮胎吊跑偏、啃胎多数是单轮超载；轮压差异超过 15% 时轮胎寿命断崖式下降。
 * 溯源 (Origin)         : 道莅自研 · 依据 <轮胎式集装箱门式起重机> 第 6 节轮压计算 与 <工程机械轮胎使用规范>
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 载荷 t、距离 m；四点支撑折算到八轮（每侧两组、每组两轮均分）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rLoadT       吊载+吊具重量 [t]
//   rTrolleyPosM 小车位置（相对跨中，向海为正）[m]
//   rSpanM       跨距 [m]（小车行程范围）
//   rSelfWTot    整机自重 [t]
//   rSelfWSea    自重在海侧两轮的分配比 [0~1]（空载实测标定）
// 计算口径 / formula:
//   每轮静载 = 自重分摊 + 吊载按力矩分摊到四角，再除以 2（每角两轮）
//   W_sea  = (self×r_self_sea) + load×(0.5 + trolley/span)
//   W_land = (self×(1-r_self_sea)) + load×(0.5 - trolley/span)
//   差异率 = (max - min) / avg × 100
// 调用示例 / usage:
//   rDiffPct := FC_DL_PortRtgWheelLoadDist(rLoadT := 40.0, rTrolleyPosM := 6.0,
//           rSpanM := 24.0, rSelfWTot := 160.0, rSelfWSea := 0.52,
//           rMaxWheelT => rMax, bOverDiff => bOver);
// 扫描周期 / 每 200 ms（吊载变化时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortRtgWheelLoadDist : REAL
VAR_INPUT
    rLoadT       : REAL;  // 吊载 [t]
    rTrolleyPosM : REAL;  // 小车位置 [m]
    rSpanM       : REAL;  // 跨距 [m]
    rSelfWTot    : REAL;  // 自重 [t]
    rSelfWSea    : REAL;  // 自重海侧分配比
END_VAR
VAR_OUTPUT
    rMaxWheelT   : REAL;  // 最大单轮轮压 [t]
    rDiffPctOut  : REAL;  // 轮压差异率 [%]
    bOverDiff    : BOOL;  // TRUE = 差异 >15%
END_VAR
VAR CONSTANT
    DL_2    : REAL := 2.0;
    DL_4    : REAL := 4.0;
    DL_100  : REAL := 100.0;
    DL_15   : REAL := 15.0;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    rFrac : REAL;
    rWSea : REAL;
    rWLnd : REAL;
    rMin  : REAL;
    rAvg  : REAL;
END_VAR

// 段 1｜预置
rMaxWheelT := 0.0;
rDiffPctOut := 0.0;
bOverDiff := FALSE;

// 段 2｜小车位置折算（跨距为 0 时按跨中处理，不给除零）
rFrac := 0.0;
IF rSpanM > DL_ZERO THEN
    rFrac := rTrolleyPosM / rSpanM;
    IF rFrac > 0.5 THEN rFrac := 0.5; END_IF;
    IF rFrac < -0.5 THEN rFrac := -0.5; END_IF;
END_IF;

// 段 3｜两侧总载（每侧两台小车架，各两支腿）
rWSea := rSelfWTot * rSelfWSea + rLoadT * (0.5 + rFrac);
rWLnd := rSelfWTot * (1.0 - rSelfWSea) + rLoadT * (0.5 - rFrac);

// 段 4｜单轮（每角两轮）与差异率
rMaxWheelT := MAX(rWSea, rWLnd) / DL_4;
rMin := MIN(rWSea, rWLnd) / DL_4;
rAvg := (rWSea + rWLnd) / DL_2 / DL_2;
IF rAvg > DL_ZERO THEN
    rDiffPctOut := (rMaxWheelT - rMin) / rAvg * DL_100;
    IF rDiffPctOut > DL_15 THEN
        bOverDiff := TRUE;
    END_IF;
END_IF;

FC_DL_PortRtgWheelLoadDist := rDiffPctOut;
END_FUNCTION
