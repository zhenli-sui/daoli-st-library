(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistTransformerLoadFactorCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（变压器负载与热路）
 * 功能 (Function)       :
 *   配电变压器负载率与热点温度估算 + 允许过载剩余时间。
 *   现场只装了一块顶层油温表、或者连油温表都没有，但值班员真正要回答的是两个问题：
 *   「现在这台变压器还剩多少度到绝缘限值」和「还能这样超多久」。
 *   本件按 IEC 60076-7 的指数热路模型做稳态油温升与绕组梯度推算，
 *   再按一阶热惯性反解到达 110 degC 热点限值的时间，输出分钟数供调度口径使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60076-7:2018（油浸式电力变压器
 *                         负载导则：指数方程、油指数 n、绕组指数 y、热点限值）、
 *                         GB/T 1094.7-2008（同标准国标版）、GB/T 15164 油浸式变压器负载导则附录；
 *                         未复制任何源码行，公式按标准公开形式自行实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500；
 *                         只用 REAL 四则与 EXPT、SQRT、LN，零厂商私有库
 * 接口约定 (Contract)   : 容量与功率单位分离（kVA / kW / kvar），温度 degC；
 *                         顶层油温 < -99 视为「无表」，此时热点温度改用额定油温升推算；
 *                         剩余时间返回 -1 表示「按当前负载稳态不会到达限值」，不是 0
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（IEC 60076-7 指数方程）:
//   S      = sqrt(P^2 + Q^2)                    视在容量 [kVA]
//   K      = S / Sr                             负载系数
//   dOr    = dOr_r * ((K^2*R + 1)/(R + 1))^n     稳态顶层油温升 [K]，n = 0.8（ONAN）
//   dTh    = Hgr * K^y                          热点对顶层油梯度 [K]，y = 1.3（ONAN）
//   热点   = 环境 + 实测油温 + dTh（有表）／环境 + dOr + dTh（无表）
//   t_lim  = -tau * ln((Tss - Tlim)/(Tss - T0)) 一阶热惯性达到限值的时间 [min]，tau = 180
// 调用示例 / usage:
//   rLoad := FC_DL_DistTransformerLoadFactorCalc(rRatedKva := 1250.0, rLoadKw := 980.0,
//              rLoadKvar := 320.0, rAmbientC := 35.0, rTopOilC := 78.5, rLossRatio := 6.5,
//              rApparentKva => rS, rLoadingPct => rPct, rHotSpotC => rHs,
//              rTimeToLimitMin => rTmin, bOverload => bOl, nThermalLevel => nLv);
// 扫描周期 / 1 s（站级遥测任务；油温本身有分钟级热惯性，1 s 足够）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用 GVL、无物理地址、无字符串操作，可直接移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期数值核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistTransformerLoadFactorCalc : REAL
VAR_INPUT
    rRatedKva  : REAL;   // 额定容量 [kVA] / rated capacity
    rLoadKw    : REAL;   // 当前有功 [kW] / active power
    rLoadKvar  : REAL;   // 当前无功 [kvar] / reactive power
    rAmbientC  : REAL;   // 环境温度 [degC] / ambient temperature
    rTopOilC   : REAL;   // 实测顶层油温 [degC]，< -99 表示无油温表 / measured top-oil
    rLossRatio : REAL;   // 负载损耗/空载损耗比 R，ONAN 典型 5~8 / loss ratio
END_VAR
VAR_OUTPUT
    rApparentKva    : REAL;  // 视在容量 [kVA]
    rLoadingPct     : REAL;  // 负载率 [%]
    rHotSpotC       : REAL;  // 估算热点温度 [degC]
    rTimeToLimitMin : REAL;  // 距 110 degC 热点剩余时间 [min]，-1 = 稳态不超限
    bOverload       : BOOL;  // TRUE = 负载率超过 100%
    nThermalLevel   : INT;   // 0 正常 ｜ 1 注意(>105) ｜ 2 告警(>=110)
END_VAR
VAR CONSTANT
    DL_TOILR  : REAL := 55.0;    // 额定顶层油温升 [K]（ONAN 常规值）
    DL_HGR    : REAL := 23.0;    // 额定热点-顶层油梯度 [K]
    DL_N      : REAL := 0.8;     // 油指数 n（ONAN）
    DL_Y      : REAL := 1.3;     // 绕组指数 y（ONAN）
    DL_LIM    : REAL := 110.0;   // 热点限值 [degC]（A 级绝缘长期运行参考）
    DL_WARN   : REAL := 105.0;   // 注意阈值 [degC]
    DL_TAU    : REAL := 180.0;   // 热时间常数 [min]
    DL_NOMAX  : REAL := -99.0;   // 油温无效阈值 [degC]
    DL_RMIN   : REAL := 1.0;     // R 下限
    DL_RMAX   : REAL := 20.0;    // R 上限
    DL_100    : REAL := 100.0;
    DL_EPS    : REAL := 0.05;    // 稳态-当前 温差死区 [K]，防除零
END_VAR
VAR
    rK    : REAL;   // 负载系数
    rR    : REAL;   // 经钳位的损耗比
    rOr   : REAL;   // 稳态油温升
    rTh   : REAL;   // 绕组梯度
    rTss  : REAL;   // 稳态热点温度
    rT0   : REAL;   // 当前热点温度
    rRat  : REAL;   // (Tss-Tlim)/(Tss-T0)
END_VAR

// 段 1｜预置输出，避免调用方读到上一轮残留
rApparentKva := 0.0;
rLoadingPct := 0.0;
rHotSpotC := 0.0;
rTimeToLimitMin := -1.0;
bOverload := FALSE;
nThermalLevel := 0;

// 段 2｜视在容量与负载率（额定容量非正时不出数，防止调度拿 0 做分母）
IF rRatedKva > 0.0 THEN
    rApparentKva := SQRT(rLoadKw * rLoadKw + rLoadKvar * rLoadKvar);
    rLoadingPct := rApparentKva / rRatedKva * DL_100;
ELSE
    rApparentKva := 0.0;
    rLoadingPct := 0.0;
END_IF;
bOverload := rLoadingPct > DL_100;

// 段 3｜指数热路：稳态油温升与绕组梯度
rK := rLoadingPct / DL_100;
IF rK < 0.0 THEN
    rK := 0.0;
END_IF;
rR := LIMIT(DL_RMIN, rLossRatio, DL_RMAX);
rOr := DL_TOILR * (EXPT((rK * rK * rR + 1.0) / (rR + 1.0), DL_N));
rTh := DL_HGR * EXPT(rK, DL_Y);
rTss := rAmbientC + rOr + rTh;

// 段 4｜当前热点：有油温表用实测油温 + 梯度，无表用稳态油温升
IF rTopOilC > DL_NOMAX THEN
    rT0 := rTopOilC + rTh;
ELSE
    rT0 := rTss;
END_IF;
rHotSpotC := rT0;

// 段 5｜距限值的时间：稳态不超限直接给 -1，不让调度误读为「马上到」
IF rTss <= DL_LIM THEN
    rTimeToLimitMin := -1.0;
ELSIF (rTss - rT0) <= DL_EPS THEN
    rTimeToLimitMin := 0.0;   // 已处于稳态超限，无升温余量
ELSE
    rRat := (rTss - DL_LIM) / (rTss - rT0);
    IF (rRat <= 0.0) OR (rRat >= 1.0) THEN
        rTimeToLimitMin := 0.0;
    ELSE
        rTimeToLimitMin := -DL_TAU * LN(rRat);
    END_IF;
END_IF;

// 段 6｜热分级
IF rHotSpotC >= DL_LIM THEN
    nThermalLevel := 2;
ELSIF rHotSpotC >= DL_WARN THEN
    nThermalLevel := 1;
ELSE
    nThermalLevel := 0;
END_IF;

FC_DL_DistTransformerLoadFactorCalc := rLoadingPct;
END_FUNCTION
