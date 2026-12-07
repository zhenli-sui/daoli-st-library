(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimValveActuator
 * 类型 (Type)           : FB（调节阀执行器仿真：行程时间 + 死区 + 卡滞 + 限位）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 模拟电动/气动调节阀：指令 0~100% 后按"全行程时间"匀速
 *                         走，落位时带死区（指令变化小于死区不动），可注入卡滞
 *                         （走到某处停住）与堵转。输出阀位、动作中标志、限位到
 *                         达与卡滞告警。
 *                         现场价值：串级回路里阀门行程时间（几十秒）常常是主导
 *                         滞后，参数整定必须包含它；卡滞是"调节器输出在动、流量
 *                         不动"的元凶，仿真能把这个工况造出来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60534-1（工业过程控制
 *                         阀：术语与行程特性）与 ISA-75.01.01（阀门选型与流量
 *                         特性）的术语、行程时间定义独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 阀位是"执行器实际位置"（0~100%），不是指令；死区只
 *                         影响启动判断，不影响已在途的动作；卡滞位置由 rStuckAt
 *                         给定，卡住后位置冻结并置 bStuckAlarm（需复位）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCmdPct    : REAL ｜ 阀位指令（%，0~100）
// [IN   ] rStrokeS   : REAL ｜ 全行程时间（s，0→100% 或 100→0%）
// [IN   ] rDeadband  : REAL ｜ 死区（%，指令与当前位置差小于此值不动作）
// [IN   ] bStuck     : BOOL｜ 注入卡滞
// [IN   ] rStuckAt   : REAL ｜ 卡滞位置（%）
// [IN   ] rDtS       : REAL ｜ 调用周期（s）
// [IN   ] bReset     : BOOL｜ 复位（位置归 0、清告警）
// [OUT  ] rPosPct    : REAL ｜ 实际阀位（%）
// [OUT  ] bMoving    : BOOL ｜ 正在动作
// [OUT  ] bAtLimit   : BOOL ｜ 到达机械限位（≤0.5% 或 ≥99.5%）
// [OUT  ] bStuckAlarm: BOOL ｜ 卡滞告警（指令偏离但位置长时间不动）
// [OUT  ] bValid     : BOOL ｜ 入参合法
// 调用示例 / usage: fbVlv(rCmdPct := 60.0, rStrokeS := 30.0, rDeadband := 0.5,
//   bStuck := FALSE, rStuckAt := 40.0, rDtS := 0.1, bReset := FALSE,
//   rPosPct => rPos, bMoving => bMv, bAtLimit => bLim,
//   bStuckAlarm => bAl, bValid => bOk);
// 扫描周期 / scan:   状态保持型；建议 100ms。周期越长单步位移越大，死区与卡滞的
//                     表现越粗（30s 全行程 @100ms → 单步 0.33%）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimValveActuator
VAR_INPUT
    rCmdPct   : REAL;
    rStrokeS  : REAL;
    rDeadband : REAL;
    bStuck    : BOOL;
    rStuckAt  : REAL;
    rDtS      : REAL;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    rPosPct     : REAL;
    bMoving     : BOOL;
    bAtLimit    : BOOL;
    bStuckAlarm : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    rPos     : REAL;
    rStep    : REAL;
    rDev     : REAL;
    nStuckCnt: INT;
END_VAR

bMoving := FALSE;
bAtLimit := FALSE;

(* 复位 *)
IF bReset THEN
    rPos := 0.0;
    bStuckAlarm := FALSE;
    nStuckCnt := 0;
    bValid := FALSE;
    rPosPct := 0.0;
ELSE
    IF (rStrokeS > 0.0) AND (rDtS > 0.0) AND (rDeadband >= 0.0) THEN
        bValid := TRUE;
        rStep := 100.0 * rDtS / rStrokeS;

        (* 指令限幅 *)
        rDev := rCmdPct;
        IF rDev > 100.0 THEN
            rDev := 100.0;
        END_IF
        IF rDev < 0.0 THEN
            rDev := 0.0;
        END_IF

        (* 卡滞：位置被钉在 rStuckAt 上方/下方，指令继续偏则告警 *)
        IF bStuck AND (rStuckAt >= 0.0) AND (rStuckAt <= 100.0) THEN
            IF ABS(rPos - rStuckAt) < 0.5 THEN
                rPos := rStuckAt;
            END_IF
        END_IF

        (* 死区：偏差小于死区不动作（已在死区内即保持） *)
        IF ABS(rDev - rPos) <= rDeadband THEN
            bMoving := FALSE;
        ELSE
            bMoving := TRUE;
            IF bStuck AND (ABS(rPos - rStuckAt) < 0.5) THEN
                (* 卡住：不再移动，累计卡滞计数 *)
                bMoving := FALSE;
                nStuckCnt := nStuckCnt + 1;
            ELSE
                nStuckCnt := 0;
                IF rDev > rPos THEN
                    rPos := rPos + rStep;
                    IF rPos > rDev THEN
                        rPos := rDev;
                    END_IF
                ELSE
                    rPos := rPos - rStep;
                    IF rPos < rDev THEN
                        rPos := rDev;
                    END_IF
                END_IF
                IF rPos > 100.0 THEN
                    rPos := 100.0;
                END_IF
                IF rPos < 0.0 THEN
                    rPos := 0.0;
                END_IF
            END_IF
        END_IF

        rPosPct := rPos;
        bAtLimit := (rPos <= 0.5) OR (rPos >= 99.5);
        (* 卡滞告警：连续 20 个周期（约 2s）指令偏离而死活不动 *)
        IF nStuckCnt >= 20 THEN
            bStuckAlarm := TRUE;
        END_IF
    ELSE
        bValid := FALSE;
        rPosPct := rPos;
    END_IF
END_IF
END_FUNCTION_BLOCK
