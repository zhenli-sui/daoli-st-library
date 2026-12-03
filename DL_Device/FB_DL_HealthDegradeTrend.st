(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HealthDegradeTrend
 * 类型 (Type)           : FB（健康度退化斜率与阈值穿越时间预测）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 健康度（0~100）每周期采样一次并存入环形窗口，用窗口内
 *                         最小二乘斜率判断「是否在退化」，再按当前斜率外推「还有
 *                         多少小时跌破告警线」。退化趋势比瞬时值更有价值：今天
 *                         88 分但每天掉 1 分，比长期稳定在 60 分更该先处理。
 *                         现场价值：把「什么时候该停机」从拍脑袋变成可复算的预测；
 *                         用最小样本数与最小斜率门限挡住噪声导致的假预警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 13374（状态监测数据处理的
 *                         趋势提取）与 ISO 10816（振动烈度趋势判据思想）关于
 *                         趋势化评估的原则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         环形窗口为定长 REAL 数组（无动态内存），可跨平台复现。
 * 接口约定 (Contract)   : rDt 为采样间隔（秒），每次调用入一个样本；窗口达 8 个样本
 *                         后输出有效；bValid=FALSE 时 rSlope 与 rHoursToLimit 无意义。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL ｜ 使能
// [IN   ] bReset    : BOOL ｜ 清窗重算（换件 / 检修后）
// [IN   ] rHealth   : REAL ｜ 当前健康度 0..100（超界自动钳位）
// [IN   ] rDt       : REAL ｜ 采样间隔（秒），必须 >0
// [IN   ] nWin      : INT ｜ 窗口样本数（8..240）
// [IN   ] rLimit    : REAL ｜ 健康度告警线（如 40）
// [IN   ] rMinSlope : REAL ｜ 判定退化的最小下降速率（分/小时，取正数）
// [OUT  ] rSlopePerHour : REAL ｜ 退化速率（分/小时，正数=在下降）
// [OUT  ] bValid        : BOOL ｜ 样本足够且回归有效
// [OUT  ] bDeclining    : BOOL ｜ 退化速率超门限
// [OUT  ] rHoursToLimit : REAL ｜ 按当前速率跌破告警线的小时数（-1 = 无预测）
// [OUT  ] rMeanHealth   : REAL ｜ 窗口均值，便于与瞬时值对照
// [OUT  ] nSamples      : INT ｜ 当前窗口样本数
// 计算口径 / formula: 以小时为 x 轴（x_i = i·rDt/3600）做最小二乘：
//                     k = (n·Σxy − Σx·Σy) / (n·Σxx − (Σx)²)；退化速率 = −k
// 调用示例 / usage: fbHt(bEn := TRUE, bReset := bReplaced, rHealth := rH,
//   rDt := 60.0, nWin := 120, rLimit := 40.0, rMinSlope := 0.05);
//   IF fbHt.bDeclining THEN 排入下周检修计划 END_IF
// 扫描周期 / scan:    采样级调用（建议 30~60 s 一次，rDt 与实际间隔一致）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HealthDegradeTrend
VAR_INPUT
    bEn       : BOOL;
    bReset    : BOOL;
    rHealth   : REAL;
    rDt       : REAL;
    nWin      : INT;
    rLimit    : REAL;
    rMinSlope : REAL;
END_VAR
VAR_OUTPUT
    rSlopePerHour : REAL;
    bValid        : BOOL;
    bDeclining    : BOOL;
    rHoursToLimit : REAL;
    rMeanHealth   : REAL;
    nSamples      : INT;
END_VAR
VAR
    arY     : ARRAY[0..239] OF REAL;
    bFirst  : BOOL;
    nCnt    : INT;
    nCap    : INT;
    nHead   : INT;
    i       : INT;
    k       : INT;
    rStepH  : REAL;
    rSx     : REAL;
    rSy     : REAL;
    rSxy    : REAL;
    rSxx    : REAL;
    rX      : REAL;
    rY      : REAL;
    rN      : REAL;
    rDen    : REAL;
    rK      : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bValid := FALSE;
    bDeclining := FALSE;
    rSlopePerHour := 0.0;
    rHoursToLimit := -1.0;
    rMeanHealth := 0.0;
    nCnt := 0;
    nHead := 0;
    nCap := 8;
    FOR k := 0 TO 239 DO
        arY[k] := 0.0;
    END_FOR;
END_IF;

IF bReset THEN
    nCnt := 0;
    nHead := 0;
    rSlopePerHour := 0.0;
    rHoursToLimit := -1.0;
    rMeanHealth := 0.0;
    bValid := FALSE;
    bDeclining := FALSE;
    nSamples := 0;
    RETURN;
END_IF;

nSamples := nCnt;

IF NOT bEn THEN
    RETURN;
END_IF;

rStepH := rDt / 3600.0;
IF rStepH <= 0.0 THEN
    RETURN;
END_IF;

nCap := nWin;
IF nCap < 8 THEN
    nCap := 8;
END_IF;
IF nCap > 240 THEN
    nCap := 240;
END_IF;

rY := rHealth;
IF rY < 0.0 THEN
    rY := 0.0;
END_IF;
IF rY > 100.0 THEN
    rY := 100.0;
END_IF;

(* 入窗：环形覆盖最旧样本 *)
arY[nHead] := rY;
nHead := nHead + 1;
IF nHead >= nCap THEN
    nHead := 0;
END_IF;
IF nCnt < nCap THEN
    nCnt := nCnt + 1;
END_IF;
nSamples := nCnt;

bValid := FALSE;
bDeclining := FALSE;
rHoursToLimit := -1.0;
rSlopePerHour := 0.0;

IF nCnt < 8 THEN
    RETURN;
END_IF;

(* 按时间顺序重排：最旧样本位于 nHead（窗口已满时） *)
rN := INT_TO_REAL(nCnt);
rSx := 0.0;
rSy := 0.0;
rSxy := 0.0;
rSxx := 0.0;

k := 0;
WHILE k < nCnt DO
    i := nHead + k;                            (* nHead = 最旧样本下标 *)
    IF i >= nCnt THEN
        i := i - nCnt;
    END_IF;
    rX := INT_TO_REAL(k) * rStepH;
    rY := arY[i];
    rSx := rSx + rX;
    rSy := rSy + rY;
    rSxy := rSxy + (rX * rY);
    rSxx := rSxx + (rX * rX);
    k := k + 1;
END_WHILE;

rMeanHealth := rSy / rN;
rDen := (rN * rSxx) - (rSx * rSx);

IF rDen > 0.0000001 THEN
    rK := ((rN * rSxy) - (rSx * rSy)) / rDen;
    rSlopePerHour := -rK;                      (* 健康度下降 → 速率为正 *)
    bValid := TRUE;
    IF rSlopePerHour >= rMinSlope THEN
        bDeclining := TRUE;
        IF rMeanHealth > rLimit THEN
            rHoursToLimit := (rMeanHealth - rLimit) / rSlopePerHour;
        ELSE
            rHoursToLimit := 0.0;
        END_IF;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
