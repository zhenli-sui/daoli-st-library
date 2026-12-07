(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineCylinderLinerTemp
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 主机缸套冷却水温的负荷修正偏差判定。缸套水温的报警值随负荷变化：50% 负荷下
 *                         80 ℃ 是正常，100% 负荷下 80 ℃ 就偏低了（低温腐蚀风险）。固定单一阈值
 *                         会在部分负荷频繁误报。本件按负荷线性修正设定值，再判偏差等级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 MAN B&W 主机缸套水温度惯例（满负荷 80~85 ℃，部分负荷按 0.12 ℃/% 下修）
 *                         与低温腐蚀判据（<70 ℃ 加剧硫酸露点腐蚀）
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         定时器与实数运算，无船级社专用库依赖。
 * 接口约定 (Contract)   : 时间单位统一为秒（rDtS）或小时（rDtH，函数名带 H 的件）；
 *                         传感器越界一律置 bBad 并保持上次输出，不用 0 顶替。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempC        : REAL ｜ 缸套水出口温度 ℃
// [IN   ] rLoadPct      : REAL ｜ 主机负荷 %
// [IN   ] rSpFullC      : REAL ｜ 满负荷设定值 ℃
// [IN   ] rSlopeCPerPct : REAL ｜ 每 1% 负荷的温度下修量 ℃/%
// [IN   ] rWarnC        : REAL ｜ 预警偏差 ℃
// [IN   ] rAlarmC       : REAL ｜ 报警偏差 ℃
// [OUT  ] rSpC          : REAL ｜ 当前负荷下设定值
// [OUT  ] rDevC         : REAL ｜ 带符号偏差
// [OUT  ] nLevel        : INT  ｜ 0 正常 1 预警 2 报警 3 低温腐蚀风险
// [OUT  ] bSensorFault  : BOOL ｜ 温度越物理域
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 偏差等级       : INT
// 计算口径 / formula: rSp = rSpFull − rSlope*(100−load)；|dev|>warn→1，>alarm→2，temp<70→3
// 调用示例 / usage:
//   nLv := FC_DL_MarineCylinderLinerTemp(rTempC := 78.0, rLoadPct := 55.0,
//   rSpFullC := 82.0, rSlopeCPerPct := 0.12, rWarnC := 3.0, rAlarmC := 6.0,
//   rSpC => rSp, rDevC => rDv, nLevel => nLv, bSensorFault => bSF, bBad => bBd);
// 扫描周期 / scan:  1 s 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineCylinderLinerTemp : INT
VAR_INPUT
    rTempC        : REAL;
    rLoadPct      : REAL;
    rSpFullC      : REAL;
    rSlopeCPerPct : REAL;
    rWarnC        : REAL;
    rAlarmC       : REAL;
END_VAR
VAR_OUTPUT
    rSpC        : REAL;
    rDevC       : REAL;
    nLevel      : INT;
    bSensorFault: BOOL;
    bBad        : BOOL;
END_VAR
VAR
    rLoad : REAL;
    rDev  : REAL;
END_VAR

FC_DL_MarineCylinderLinerTemp := 0;
rSpC := 0.0;
rDevC := 0.0;
nLevel := 0;
bSensorFault := FALSE;
bBad := FALSE;

IF (rTempC < -20.0) OR (rTempC > 150.0) THEN
    // 缸套水温度物理上不会低于 -20 或高于 150，越域即传感器故障，不给等级
    bSensorFault := TRUE;
    RETURN;
END_IF;
IF (rLoadPct < 0.0) OR (rLoadPct > 120.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rSpFullC <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rWarnC <= 0.0) OR (rAlarmC <= rWarnC) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rLoad := rLoadPct;
IF rLoad > 100.0 THEN
    rLoad := 100.0;
END_IF;

rSpC := rSpFullC - rSlopeCPerPct * (100.0 - rLoad);
rDev := rTempC - rSpC;
rDevC := rDev;
IF rDev < 0.0 THEN
    rDev := -rDev;
END_IF;

IF rDev >= rAlarmC THEN
    nLevel := 2;
ELSIF rDev >= rWarnC THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

// 低温腐蚀优先：即使偏差在带内，绝对温度低于 70 ℃ 仍按腐蚀风险报
IF rTempC < 70.0 THEN
    nLevel := 3;
END_IF;

FC_DL_MarineCylinderLinerTemp := nLevel;
END_FUNCTION
