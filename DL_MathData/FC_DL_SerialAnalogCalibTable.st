(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialAnalogCalibTable
 * 类型 (Type)           : FC（通信：模拟量多点折线标定表，含单调性校验与越界策略）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 传感器/变送器的原始码到工程量很少是纯直线（热电偶、浊度、
 *                         差压流量、液位非线性段），现场普遍用"几点标定 + 折线插值"。
 *                         手写这段代码的三个坑：① 标定点必须按 X 递增排列，否则
 *                         插值会取到反向段，把高温读成低温；② 落在首尾之外时到底
 *                         钳位还是判无效，必须显式约定，不能"自然外推"（外推斜率
 *                         在非线性区完全不可信）；③ 分母为 0（两点 X 相同，抄表抄错）
 *                         会除零。本件三点全防，并把命中的段号与斜率输出，便于现场
 *                         反查"这个读数走的哪一段"。
 *                         现场价值：标定表配错能当场报出来，不会静默输出错值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JJF 1059 测量不确定度评定中
 *                         的分段线性化（piecewise linear interpolation）方法与
 *                         传感器标定通用实践独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : aX 必须严格递增（相同 X 视为配置错误，bMono=FALSE 并拒绝）；
 *                         nPoints 取 2~8。nExtrap=0 钳位到端点值（bClamped=TRUE），
 *                         nExtrap=1 判为越界（bInRange=FALSE 且 bValid=FALSE）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRaw    : REAL  ｜ 原始码（已换算成与 aX 同量纲）
// [IN   ] aX      : ARRAY[0..7] OF REAL ｜ 标定点自变量，严格递增
// [IN   ] aY      : ARRAY[0..7] OF REAL ｜ 对应工程量
// [IN   ] nPoints : INT   ｜ 有效点数 2~8
// [IN   ] nExtrap : INT   ｜ 0 越界钳位，1 越界判无效
// [OUT  ] rEu     : REAL  ｜ 工程量结果
// [OUT  ] nSegment: INT   ｜ 命中段号（段 i 表示 aX[i]~aX[i+1]），越界为 −1
// [OUT  ] rSlope  : REAL  ｜ 命中段斜率（工程量 / 原始单位）
// [OUT  ] bInRange: BOOL  ｜ 原始值落在标定范围内
// [OUT  ] bClamped: BOOL  ｜ 发生了钳位
// [OUT  ] bMono   : BOOL  ｜ 标定点 X 严格递增（配置合法）
// [OUT  ] bValid  : BOOL  ｜ 结果可用
// 调用示例 / usage: nRc := FC_DL_SerialAnalogCalibTable(rRaw := rAdc,
//     aX := aCalX, aY := aCalY, nPoints := 5, nExtrap := 0, rEu => rLevel,
//     nSegment => nSeg, rSlope => rK, bInRange => bIn, bClamped => bCl,
//     bMono => bMono, bValid => bOk);
//   上电自检：IF NOT bMono THEN 报"标定表 X 未递增，请重录" END_IF
// 扫描周期 / scan:   纯函数；随采样调用（10~500ms），最多 7 次比较循环
// 运行环境 / env:   IEC 61131-3 标准 ST；仅实数比较与除法，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialAnalogCalibTable : INT
VAR_INPUT
    rRaw    : REAL;
    aX      : ARRAY[0..7] OF REAL;
    aY      : ARRAY[0..7] OF REAL;
    nPoints : INT;
    nExtrap : INT;
END_VAR
VAR_OUTPUT
    rEu      : REAL;
    nSegment : INT;
    rSlope   : REAL;
    bInRange : BOOL;
    bClamped : BOOL;
    bMono    : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    i    : INT;
    rDx  : REAL;
    rT   : REAL;
END_VAR

FC_DL_SerialAnalogCalibTable := 0;
rEu := 0.0;
nSegment := -1;
rSlope := 0.0;
bInRange := FALSE;
bClamped := FALSE;
bMono := TRUE;
bValid := FALSE;

(* 1) 点数合法性 *)
IF (nPoints < 2) OR (nPoints > 8) THEN
    FC_DL_SerialAnalogCalibTable := 1;
    RETURN;
END_IF

(* 2) 单调性：必须严格递增，相同 X 视为配置错误（否则会除零） *)
FOR i := 1 TO nPoints - 1 DO
    IF aX[i] <= aX[i - 1] THEN
        bMono := FALSE;
    END_IF
END_FOR
IF NOT bMono THEN
    FC_DL_SerialAnalogCalibTable := 2;
    RETURN;
END_IF

(* 3) 越界处理：低于首点 / 高于末点 *)
IF rRaw <= aX[0] THEN
    nSegment := -1;
    bInRange := (rRaw = aX[0]);
    IF nExtrap = 1 THEN
        FC_DL_SerialAnalogCalibTable := 3;
        RETURN;
    END_IF
    rEu := aY[0];
    bClamped := (rRaw < aX[0]);
    bValid := TRUE;
    RETURN;
END_IF

IF rRaw >= aX[nPoints - 1] THEN
    nSegment := -1;
    bInRange := (rRaw = aX[nPoints - 1]);
    IF nExtrap = 1 THEN
        FC_DL_SerialAnalogCalibTable := 3;
        RETURN;
    END_IF
    rEu := aY[nPoints - 1];
    bClamped := (rRaw > aX[nPoints - 1]);
    bValid := TRUE;
    RETURN;
END_IF

(* 4) 定位段：aX[i] <= rRaw < aX[i+1] *)
nSegment := 0;
FOR i := 0 TO nPoints - 2 DO
    IF (rRaw >= aX[i]) AND (rRaw < aX[i + 1]) THEN
        nSegment := i;
    END_IF
END_FOR

rDx := aX[nSegment + 1] - aX[nSegment];
IF rDx <= 0.0 THEN
    (* 理论上已被单调性排除，双保险 *)
    FC_DL_SerialAnalogCalibTable := 2;
    nSegment := -1;
    RETURN;
END_IF

(* 5) 折线插值 *)
rT := (rRaw - aX[nSegment]) / rDx;
rEu := aY[nSegment] + rT * (aY[nSegment + 1] - aY[nSegment]);
rSlope := (aY[nSegment + 1] - aY[nSegment]) / rDx;
bInRange := TRUE;
bClamped := FALSE;
bValid := TRUE;

END_FUNCTION
