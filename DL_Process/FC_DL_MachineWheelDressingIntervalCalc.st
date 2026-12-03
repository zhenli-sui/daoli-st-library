(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineWheelDressingIntervalCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         砂轮修整间隔与砂轮（轮毂）寿命换算。修整间隔由「允许的径向磨损总量 ÷ 单件磨损量」
 *                         决定，与机床的修整耗时一起决定换修整频次；而一颗砂轮能修多少次由「可修直径余量 ÷
 *                         每次修整径向去除量」决定——两者相乘才是砂轮寿命。现场常把两者混为一谈：间隔算得
 *                         很宽，却忽略了砂轮直径余量只够修 40 次，结果中途频繁换轮，节拍被打断却查不出原因。
 *                         本件同时输出「每修整间隔件数 / 间隔分钟 / 每颗砂轮可修次数 / 砂轮寿命分钟」四项，
 *                         并给出「间隔短于修整占机时间 2 倍」的紧迫标志，供排产提前并入换刀窗口。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机械加工工艺手册》砂轮磨损与修整章（径向磨损限、修整去除量 0.02~0.05 mm/次）、
 *                         GB/T 2493 磨料粒度与砂轮尺寸系列；间隔与寿命的双口径换算为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 直径/深度 µm 与 mm 混用须显式约定：直径与深度给 mm，磨损量给 µm。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWheelDiaMm     : REAL ｜ 当前砂轮直径 mm
// [IN   ] rWheelMinDiaMm  : REAL ｜ 允许最小直径 mm（安全线，砂轮基体）
// [IN   ] rDressDepthUm   : REAL ｜ 每次修整径向去除量 µm
// [IN   ] rWearUmPerPart  : REAL ｜ 单件径向磨损量 µm
// [IN   ] rMaxWearUm      : REAL ｜ 允许最大径向磨损 µm（钝化判据）
// [IN   ] rPartsPerHour   : REAL ｜ 当前节拍件/小时
// [IN   ] rDressTimeMin   : REAL ｜ 单次修整占机时间 min
// [OUT  ] nPartsPerDress  : INT  ｜ 每修整间隔可磨件数
// [OUT  ] rIntervalMin    : REAL ｜ 修整间隔 min
// [OUT  ] nDressPerWheel  : INT  ｜ 每颗砂轮可修整次数
// [OUT  ] rWheelLifeMin   : REAL ｜ 砂轮寿命 min
// [OUT  ] bTight          : BOOL ｜ 间隔不足修整占机 2 倍（须并窗）
// [OUT  ] bBad            : BOOL ｜ 入参非法
// 计算口径 / formula:
//   nPartsPerDress = floor(rMaxWearUm / rWearUmPerPart)
//   rIntervalMin = nPartsPerDress / rPartsPerHour × 60
//   nDressPerWheel = floor((rWheelDiaMm − rWheelMinDiaMm) / (2 × rDressDepthUm / 1000))
//   rWheelLifeMin = nDressPerWheel × rIntervalMin
//   bTight = rIntervalMin < 2 × rDressTimeMin
// 调用示例 / usage:
//   FB 调用：nPd := FC_DL_MachineWheelDressingIntervalCalc(rWheelDiaMm := 400.0,
//           rWheelMinDiaMm := 350.0, rDressDepthUm := 30.0, rWearUmPerPart := 1.5,
//           rMaxWearUm := 60.0, rPartsPerHour := 42.0, rDressTimeMin := 3.0,
//           nPartsPerDress => nP, rIntervalMin => rI, nDressPerWheel => nD,
//           rWheelLifeMin => rWl, bTight => bT, bBad => bB);
// 扫描周期 / 事件触发（换轮/修整后重算，或工艺参数变更时）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineWheelDressingIntervalCalc : REAL
VAR_INPUT
    rWheelDiaMm    : REAL;   // 当前砂轮直径 [mm] / Wheel diameter
    rWheelMinDiaMm : REAL;   // 允许最小直径 [mm] / Minimum allowed diameter
    rDressDepthUm  : REAL;   // 每次修整径向去除 [um] / Radial dress depth
    rWearUmPerPart : REAL;   // 单件径向磨损 [um] / Radial wear per part
    rMaxWearUm     : REAL;   // 允许最大磨损 [um] / Allowed wear
    rPartsPerHour  : REAL;   // 节拍 [件/h] / Throughput
    rDressTimeMin  : REAL;   // 修整占机 [min] / Dressing time
END_VAR
VAR_OUTPUT
    nPartsPerDress : INT;    // 每间隔件数 / Parts per dress
    rIntervalMin   : REAL;   // 间隔 [min] / Interval
    nDressPerWheel : INT;    // 每轮可修次数 / Dresses per wheel
    rWheelLifeMin  : REAL;   // 砂轮寿命 [min] / Wheel life
    bTight         : BOOL;   // 间隔过紧 / Tight interval
    bBad           : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_UM   : REAL := 1000.0;   // mm 与 um 换算 [-] / mm per um x1000
END_VAR

// 段 1｜预置
FC_DL_MachineWheelDressingIntervalCalc := -1.0;
nPartsPerDress := 0;
rIntervalMin := 0.0;
nDressPerWheel := 0;
rWheelLifeMin := 0.0;
bTight := FALSE;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rWheelDiaMm > -DL_BIG AND rWheelDiaMm < DL_BIG)
   OR NOT (rWheelMinDiaMm > -DL_BIG AND rWheelMinDiaMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rDressDepthUm > -DL_BIG AND rDressDepthUm < DL_BIG)
   OR NOT (rWearUmPerPart > -DL_BIG AND rWearUmPerPart < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rMaxWearUm > -DL_BIG AND rMaxWearUm < DL_BIG)
   OR NOT (rPartsPerHour > -DL_BIG AND rPartsPerHour < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rWearUmPerPart <= 0.0) OR (rMaxWearUm <= 0.0) OR (rPartsPerHour <= 0.0) THEN
    bBad := TRUE;    // 磨损量或节拍为零：间隔无定义
    RETURN;
END_IF;
IF (rDressDepthUm <= 0.0) OR (rWheelDiaMm <= rWheelMinDiaMm) THEN
    bBad := TRUE;    // 砂轮已到安全直径或修整量缺失
    RETURN;
END_IF;

// 段 4｜每修整间隔件数与间隔分钟
nPartsPerDress := REAL_TO_INT(rMaxWearUm / rWearUmPerPart);   // 向下取整
IF nPartsPerDress < 1 THEN
    nPartsPerDress := 1;    // 单件磨损已超限：每件都要修整（工艺异常，仍需给出可用值）
    bTight := TRUE;
END_IF;
rIntervalMin := INT_TO_REAL(nPartsPerDress) / rPartsPerHour * 60.0;

// 段 5｜每颗砂轮可修次数（直径余量 / 直径方向的两次径向去除）
nDressPerWheel := REAL_TO_INT((rWheelDiaMm - rWheelMinDiaMm) / (2.0 * rDressDepthUm / DL_UM));
IF nDressPerWheel < 0 THEN
    nDressPerWheel := 0;
END_IF;
rWheelLifeMin := INT_TO_REAL(nDressPerWheel) * rIntervalMin;

// 段 6｜紧迫判据：间隔已短到修整占机不能忽略，须与换刀/换料窗口并做
IF rIntervalMin < 2.0 * rDressTimeMin THEN
    bTight := TRUE;
END_IF;

FC_DL_MachineWheelDressingIntervalCalc := rIntervalMin;
END_FUNCTION
