(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintLaborLoadCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（维修工时负荷）
 * 功能 (Function)       :
 *   维修班组的工时负荷核算：本周待执行工单的总工时 vs 可用工时（人数×班时×出勤率），
 *   给出负荷率、缺口工时与「需要几个人/几天」的直白结论。
 *   排产会上一句「这周能排完」，靠的就是这个数；负荷率长期过 100 的班组，
 *   其 PM 一定在往后拖，而拖掉的 PM 会在三个月后以故障单的形式回来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EN 13306 维修术语（工时与负荷）、
 *                         IEC 60300-3-1 维修管理与资源规划、ISO 55001 资源能力评价；
 *                         负荷模型自定并明确口径
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 工时单位「人·小时」；可用工时 = 人数×班时×出勤率，
 *                         出勤率 0.7~1.0（培训/休假折扣）；负荷率 > 100 即排不下；
 *                         本件只算常规维修工时，不含大修与停机损失
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   avail = nPeople × rShiftH × rAttendance
//   load% = demand / avail × 100
//   gap   = demand - avail（正=缺口）
//   needPeople = ceil(demand / (rShiftH × rAttendance))
// 调用示例 / usage:
//   rL := FC_DL_MaintLaborLoadCalc(rDemandManH := 146.0, nPeople := 5, rShiftH := 8.0,
//           rAttendance := 0.85, rAvailManH => rA, rLoadPct => rL,
//           rGapManH => rG, nNeedPeople => nP, nVerdict => nV);
// 扫描周期 / 1 h（周排产与日看板）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MaintLaborLoadCalc : REAL
VAR_INPUT
    rDemandManH  : REAL;  // 待执行工单工时 [人·h]
    nPeople      : INT;   // 可用人数
    rShiftH      : REAL;  // 每人班时 [h]
    rAttendance  : REAL;  // 出勤率 0~1
END_VAR
VAR_OUTPUT
    rAvailManH   : REAL;  // 可用工时 [人·h]
    rLoadPct     : REAL;  // 负荷率 [%]
    rGapManH     : REAL;  // 缺口工时 [人·h]，正=排不下
    nNeedPeople  : INT;   // 满足工单所需人数（向上取整）
    nVerdict     : INT;   // 0 过载(>110) ｜ 1 饱和(90~110) ｜ 2 有余量
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_HI  : REAL := 110.0;
    DL_LO  : REAL := 90.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rPer : REAL;
    rN   : REAL;
    nI   : INT;
END_VAR

// 段 1｜预置
rAvailManH := 0.0;
rLoadPct := 0.0;
rGapManH := 0.0;
nNeedPeople := 0;
nVerdict := 2;

// 段 2｜可用工时
IF (nPeople > 0) AND (rShiftH > DL_EPS) THEN
    rPer := rShiftH * LIMIT(0.0, rAttendance, 1.0);
    rAvailManH := INT_TO_REAL(nPeople) * rPer;

    // 段 3｜负荷与缺口
    IF rAvailManH > DL_EPS THEN
        rLoadPct := rDemandManH / rAvailManH * DL_100;
        rGapManH := rDemandManH - rAvailManH;
    END_IF;

    // 段 4｜所需人数（逐个加一，避免依赖取整函数的舍入方向）
    IF rPer > DL_EPS THEN
        nI := 0;
        rN := 0.0;
        WHILE (rN < rDemandManH) AND (nI < 200) DO
            nI := nI + 1;
            rN := rN + rPer;
        END_WHILE;
        nNeedPeople := nI;
    END_IF;

    // 段 5｜分级
    IF rLoadPct > DL_HI THEN
        nVerdict := 0;
    ELSIF rLoadPct > DL_LO THEN
        nVerdict := 1;
    ELSE
        nVerdict := 2;
    END_IF;
END_IF;

FC_DL_MaintLaborLoadCalc := rLoadPct;
END_FUNCTION
