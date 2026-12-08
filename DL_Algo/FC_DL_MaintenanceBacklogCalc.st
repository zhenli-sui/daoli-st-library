(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintenanceBacklogCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   维护工单积压清空周期与产能过载判定。
 *   按待办工时、班组人数与周有效工时算清空所需周数，
 *   叠加加班能力后仍超阈值则判产能过载，提示外委或增员。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据维护工单积压（backlog）以周计的产能平衡算法与常见 4 周控制线
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 积压 0..100000 h；班组 1..200 人；周工时 1..80 h/人
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rBacklogH         : REAL ｜ 待办工时 h
// [IN] nCrewSize         : INT ｜ 班组人数
// [IN] rWeeklyCapH       : REAL ｜ 每人每周有效工时 h
// [IN] rOvertimePct      : REAL ｜ 可加班比例 %
// [OUT] rWeeksToClear     : REAL ｜ 清空周数
// [OUT] bOverload         : BOOL ｜ 产能过载
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: cap=n*W*(1+ot/100)；weeks=backlog/cap；weeks>4 过载
// 调用示例 / usage:
//   bOk := FC_DL_MaintenanceBacklogCalc(320.0, 4, 36.0, 15.0, rW, bOver);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintenanceBacklogCalc : BOOL
VAR_INPUT
        rBacklogH    : REAL ;  // 待办工时 h
        nCrewSize    : INT  ;  // 班组人数
        rWeeklyCapH  : REAL ;  // 每人每周工时 h
        rOvertimePct : REAL ;  // 可加班 %

END_VAR
VAR_OUTPUT
        rWeeksToClear : REAL ;  // 清空周数
        bOverload     : BOOL ;  // 过载
        bOk           : BOOL ;  // 参数合法

END_VAR
VAR
        rCapH : REAL ;  // 周产能 h
END_VAR
        rWeeksToClear := 0.0;
        bOverload := FALSE;
        bOk := FALSE;
        IF (rBacklogH < 0.0) OR (nCrewSize <= 0) THEN
            RETURN;
        END_IF;
        IF (rWeeklyCapH <= 0.0) OR (rOvertimePct < 0.0) OR (rOvertimePct > 50.0) THEN
            RETURN;
        END_IF;
        (* 周产能 = 人数 × 人均有效工时 × 加班系数 *)
        rCapH := INT_TO_REAL(nCrewSize) * rWeeklyCapH * (1.0 + rOvertimePct / 100.0);
        IF rCapH <= 0.0 THEN
            RETURN;
        END_IF;
        rWeeksToClear := rBacklogH / rCapH;
        (* 积压超过 4 周说明常态产能不足，需外委或增员 *)
        bOverload := rWeeksToClear > 4.0;
        bOk := TRUE;
        FC_DL_MaintenanceBacklogCalc := bOk;
END_FUNCTION
