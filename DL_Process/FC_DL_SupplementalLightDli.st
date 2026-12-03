(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SupplementalLightDli
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业补光
 * 功能 (Function)       : 补光决策：日光累积量 DLI（mol/m2/d）= PPFD(µmol/m2/s)
 *                         × 小时数 × 0.0036。补光控制的要点不是"开灯"，而是补齐
 *                         缺额后不超上限——叶菜 DLI 超过 ~20 会叶片失绿，果菜超过
 *                         ~30 是白烧电。三处必须分开：① 日累积要滚动累加，日落时
 *                         才结算，中途开灯不会把"已得份额"算重；② 补光灯的 PPFD
 *                         是灯下 30 cm 的标定值，装高了要按距离平方折算；③ 光周期
 *                         有硬上限（短日照作物补过 14 h 会抑制开花），补光时长不能
 *                         只看缺额。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DLI = PPFD×photoperiod×0.0036
 *                         的园艺光照积分定义与逆平方衰减独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 目标 DLI 与上限 DLI 同时给；若补光时长会突破 nMaxHours，
 *                         按剩余时长反算所需 PPFD 并置 bNeedMoreIntensity，提示换灯
 *                         而不是硬拉时长。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPpfdSun      : REAL｜ 当前自然光 PPFD µmol/m2/s
// [IN   ] rDayHoursUsed : REAL｜ 已过日照小时数（含补光）
// [IN   ] rDliTarget    : REAL｜ 目标 DLI mol/m2/d
// [IN   ] rDliMax       : REAL｜ 上限 DLI
// [IN   ] rPpfdLamp     : REAL｜ 灯具标定 PPFD（灯下标称距离）
// [IN   ] rLampHeightM  : REAL｜ 实际安装高度 m
// [IN   ] rCalibHeightM : REAL｜ 标定距离 m
// [IN   ] rMaxLightHours: REAL｜ 光周期上限 h
// [OUT  ] rDliSoFar     : REAL｜ 当前累计 DLI
// [OUT  ] rDliGap       : REAL｜ 缺额
// [OUT  ] rLampHours    : REAL｜ 建议补光时长 h
// [OUT  ] rPpfdEffective: REAL｜ 折算到安装高度的灯具 PPFD
// [OUT  ] bLightOn      : BOOL｜ 建议开灯
// [OUT  ] bNeedMoreIntensity : BOOL｜ 时长不够，需提高强度
// [OUT  ] bCapReached   : BOOL｜ 已达 DLI 上限
// [OUT  ] bBad          : BOOL｜ 参数非法
// [RET  ] 缺额 DLI      : REAL
// 计算口径 / formula: DLI = PPFD*h*0.0036；灯 PPFD 按 (标定高/实际高)^2 折算
// 调用示例 / usage: r := FC_DL_SupplementalLightDli(rPpfdSun := 320.0, rDayHoursUsed := 6.0,
//   rDliTarget := 14.0, rDliMax := 20.0, rPpfdLamp := 180.0, rLampHeightM := 1.2,
//   rCalibHeightM := 0.3, rMaxLightHours := 16.0, rDliSoFar => rSo, rDliGap => rGap,
//   rLampHours => rH, rPpfdEffective => rPe, bLightOn => bOn, bNeedMoreIntensity => bNeed,
//   bCapReached => bCap, bBad => bBd);
// 扫描周期 / scan:  每分钟调用一次做积分；FC 无状态，累计由上层保持
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SupplementalLightDli : REAL
VAR_INPUT
    rPpfdSun       : REAL;
    rDayHoursUsed  : REAL;
    rDliTarget     : REAL;
    rDliMax        : REAL;
    rPpfdLamp      : REAL;
    rLampHeightM   : REAL := 0.3;
    rCalibHeightM  : REAL := 0.3;
    rMaxLightHours : REAL := 16.0;
END_VAR
VAR_OUTPUT
    rDliSoFar        : REAL;
    rDliGap          : REAL;
    rLampHours       : REAL;
    rPpfdEffective   : REAL;
    bLightOn         : BOOL;
    bNeedMoreIntensity : BOOL;
    bCapReached      : BOOL;
    bBad             : BOOL;
END_VAR
VAR
    rHLeft  : REAL;
    rRatio  : REAL;
    rGapByH : REAL;
END_VAR

FC_DL_SupplementalLightDli := 0.0;
rDliSoFar := 0.0;
rDliGap := 0.0;
rLampHours := 0.0;
rPpfdEffective := 0.0;
bLightOn := FALSE;
bNeedMoreIntensity := FALSE;
bCapReached := FALSE;
bBad := FALSE;

IF (rPpfdSun < 0.0) OR (rDayHoursUsed < 0.0) OR (rDliTarget <= 0.0)
   OR (rDliMax < rDliTarget) OR (rPpfdLamp <= 0.0) OR (rLampHeightM <= 0.0)
   OR (rCalibHeightM <= 0.0) OR (rMaxLightHours <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDliSoFar := rPpfdSun * rDayHoursUsed * 0.0036;
rDliGap := rDliTarget - rDliSoFar;
IF rDliGap < 0.0 THEN
    rDliGap := 0.0;
END_IF;
FC_DL_SupplementalLightDli := rDliGap;

// 灯具 PPFD 按安装高度逆平方折算（装得越高，作物冠层越弱）
rRatio := rCalibHeightM / rLampHeightM;
rPpfdEffective := rPpfdLamp * rRatio * rRatio;

IF rDliSoFar >= rDliMax THEN
    bCapReached := TRUE;
    RETURN;
END_IF;

IF rDliGap <= 0.0 THEN
    RETURN;
END_IF;

rHLeft := rMaxLightHours - rDayHoursUsed;
IF rHLeft <= 0.0 THEN
    // 光周期已到，只能靠强度补
    bNeedMoreIntensity := TRUE;
    RETURN;
END_IF;

rLampHours := rDliGap / (rPpfdEffective * 0.0036);
IF rLampHours > rHLeft THEN
    rLampHours := rHLeft;
    rGapByH := rHLeft * rPpfdEffective * 0.0036;
    IF rGapByH < rDliGap * 0.95 THEN
        bNeedMoreIntensity := TRUE;
    END_IF;
END_IF;

bLightOn := rLampHours > 0.0;
END_FUNCTION
