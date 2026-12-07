(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortBerthOccupancy
 * 类型 (Type)           : FC（港口：泊位占用率与在港时长，含泊位米利用口径）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 泊位忙不忙有两个常见口径，混用会得出相反结论：
 *                         ① 时间占用率（有船在泊的小时 / 统计窗口小时）；
 *                         ② 泊位米利用率（Σ船长×靠泊小时 / 泊位总长×窗口小时）。
 *                         小船多时时间占用率可能 90% 但米利用率只有 40%——说明
 *                         泊位被"短船占着长岸线"浪费了；反过来米利用率高于时间
 *                         占用率说明大船集中到港，需要提前排班。本件两个口径一起
 *                         算，再给出平均在港时长与空闲小时，让调度知道该扩时段
 *                         还是该并泊位。
 *                         现场价值：泊位瓶颈能被拆成"时间不够"还是"长度浪费"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据港口泊位利用率
 *                         （berth occupancy / berth-metre utilisation）统计口径与
 *                         船舶在港时间（port stay）定义独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : aLoa 为船长（m），aBerthH 为该船占用泊位小时数（h）。
 *                         两口径结果均钳在 0~100（重叠靠泊会导致米利用率理论
 *                         可超 100，超 100 说明存在并靠或数据重叠，仍按 100 显示
 *                         并置 bOverlap 提示核对）。窗口小时必须大于 0。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aLoa        : ARRAY[0..7] OF REAL ｜ 各船船长（m）
// [IN   ] aBerthH     : ARRAY[0..7] OF REAL ｜ 各船占用泊位时长（h）
// [IN   ] nShips      : INT   ｜ 船舶数 1~8
// [IN   ] rBerthLenM  : REAL ｜ 泊位总长（m）
// [IN   ] rWindowH    : REAL ｜ 统计窗口（h），如 24 或 168
// [OUT  ] rTimeOccupPct : REAL ｜ 时间占用率（%）
// [OUT  ] rMeterUtilPct : REAL ｜ 泊位米利用率（%）
// [OUT  ] rAvgStayH     : REAL ｜ 平均在港时长（h）
// [OUT  ] rIdleH        : REAL ｜ 窗口内泊位空闲小时（h）
// [OUT  ] bOverlap      : BOOL ｜ 米利用率超 100，存在并靠或数据重叠
// [OUT  ] bValid        : BOOL ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_PortBerthOccupancy(aLoa := aShipLoa,
//     aBerthH := aShipHours, nShips := 5, rBerthLenM := 650.0, rWindowH := 24.0,
//     rTimeOccupPct => rTo, rMeterUtilPct => rMu, rAvgStayH => rStay,
//     rIdleH => rIdle, bOverlap => bOv, bValid => bOk);
//   IF bOk AND (rTimeOccupPct > 85.0) THEN 提示"泊位时段紧张，提前排班" END_IF
//   IF bOk AND (rTimeOccupPct > rMeterUtilPct + 20.0) THEN 提示"短船占长岸线" END_IF
// 扫描周期 / scan:   纯函数；班次/日报统计时算一次，8 次循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则与比较，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_PortBerthOccupancy : INT
VAR_INPUT
    aLoa       : ARRAY[0..7] OF REAL;
    aBerthH    : ARRAY[0..7] OF REAL;
    nShips     : INT;
    rBerthLenM : REAL;
    rWindowH   : REAL;
END_VAR
VAR_OUTPUT
    rTimeOccupPct : REAL;
    rMeterUtilPct : REAL;
    rAvgStayH     : REAL;
    rIdleH        : REAL;
    bOverlap      : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    i        : INT;
    rBerthH  : REAL;
    rMeterH  : REAL;
    rHours   : REAL;
    rShips   : REAL;
END_VAR

FC_DL_PortBerthOccupancy := 0;
rTimeOccupPct := 0.0;
rMeterUtilPct := 0.0;
rAvgStayH := 0.0;
rIdleH := 0.0;
bOverlap := FALSE;
bValid := FALSE;

IF (nShips < 1) OR (nShips > 8) OR (rBerthLenM <= 0.0) OR (rWindowH <= 0.0) THEN
    FC_DL_PortBerthOccupancy := 1;
    RETURN;
END_IF

(* 1) 累加：时间口径取靠泊小时，米口径取船长×小时 *)
rBerthH := 0.0;
rMeterH := 0.0;
rShips := 0.0;
FOR i := 0 TO nShips - 1 DO
    IF (aLoa[i] > 0.0) AND (aBerthH[i] >= 0.0) THEN
        rBerthH := rBerthH + aBerthH[i];
        rMeterH := rMeterH + aLoa[i] * aBerthH[i];
        rShips := rShips + 1.0;
    END_IF
END_FOR

IF rShips < 1.0 THEN
    FC_DL_PortBerthOccupancy := 2;
    RETURN;
END_IF

(* 2) 时间占用率：并靠会让累计小时超过窗口，故钳在 100 *)
rTimeOccupPct := rBerthH / rWindowH * 100.0;
IF rTimeOccupPct > 100.0 THEN
    rTimeOccupPct := 100.0;
END_IF

(* 3) 泊位米利用率 *)
rMeterUtilPct := rMeterH / (rBerthLenM * rWindowH) * 100.0;
IF rMeterUtilPct > 100.0 THEN
    (* 超 100 只能是并靠或数据重叠，保留提示但仍按 100 显示 *)
    bOverlap := TRUE;
    rMeterUtilPct := 100.0;
END_IF

(* 4) 平均在港时长与空闲小时 *)
rHours := rBerthH / rShips;
rAvgStayH := rHours;

rIdleH := rWindowH - rBerthH;
IF rIdleH < 0.0 THEN
    rIdleH := 0.0;
END_IF

bValid := TRUE;

END_FUNCTION
