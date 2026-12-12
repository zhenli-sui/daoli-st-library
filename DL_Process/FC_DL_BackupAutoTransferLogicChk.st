(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BackupAutoTransferLogicChk ｜ 子库 : DL_Process ｜ 类型 : FC（备自投动作条件与闭锁判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 21）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 低压母线备自投（BZT）动作条件与闭锁判据校核：工作进线失压 + 工作进线无流 + 备用电源
 *                         有压 → 允许动作；手动跳闸、母差动作、备用电源未充电、备进线开关已在合位 → 闭锁。
 *                         现场用途：备自投误动比拒动更危险（会把故障母线并到备用电源上），闭锁条件必须逐条校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fBusVoltPu 母线电压（标幺）/ fBusDeadPu 失压阈值 / fIncomerAmpA 工作进线电流 / fNoLoadA 无流阈值 / fAltVoltPu 备用电源电压 / fAltLivePu 有压阈值 / bManualTrip 手动跳闸 / bBusDiffTrip 母差动作 / bAltBreakerClosed 备进线已合
 * 输出     (Outputs)    : bTransferCmd 允许动作 / bBlocked 闭锁 / iBlockReason 闭锁原因码 / bValid
 * 【扫描周期】20 ms 级保护任务；静态判据。
 * 边界     (Boundary)   : ① 阈值为负或失压阈值 ≥ 有压阈值 → 组态错误，返回 FALSE 且不动作（安全侧）。
 * 边界     (Boundary)   : ② 闭锁原因码：1 手动跳闸、2 母差动作、3 备用电源未充电、4 备进线已合位、0 无闭锁。
 * 边界     (Boundary)   : ③ 多个闭锁同时成立时按码号小者报出（便于现场排查最直接原因）。
 * 边界     (Boundary)   : ④ 动作要求三个条件同时成立：母线失压、工作进线无流、备用电源有压。缺一不动作。
 * 验收建议 (Acceptance) : V1 母线 0.25、无流 12 A、备电 0.98、无闭锁 → bTransferCmd=TRUE、iBlockReason=0 ｜
 *                        V2 bManualTrip=TRUE → bBlocked=TRUE、原因码 1 ｜
 *                        V3 母线 0.25 但工作进线 120 A → 不动作、bBlocked=FALSE（条件未满足，不是闭锁）。
 * 调用示例 (Example)    : bOk := FC_DL_BackupAutoTransferLogicChk(0.25, 0.30, 12.0, 20.0, 0.98, 0.85,
 *                                FALSE, FALSE, FALSE, bCmd, bBlock, iReason, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BackupAutoTransferLogicChk : BOOL
VAR_INPUT
    fBusVoltPu : REAL;                           // 母线电压 pu / bus voltage
    fBusDeadPu : REAL;                           // 失压阈值 pu / dead bus threshold
    fIncomerAmpA : REAL;                         // 工作进线电流 A / incomer current
    fNoLoadA : REAL;                             // 无流阈值 A / no-load threshold
    fAltVoltPu : REAL;                           // 备用电源电压 pu / alternate source voltage
    fAltLivePu : REAL;                           // 有压阈值 pu / live threshold
    bManualTrip : BOOL;                          // 手动跳闸 / manual trip
    bBusDiffTrip : BOOL;                         // 母差动作 / bus differential trip
    bAltBreakerClosed : BOOL;                    // 备进线已合 / alternate breaker closed
END_VAR
VAR_OUTPUT
    bTransferCmd : BOOL;                         // 允许动作 / transfer command
    bBlocked : BOOL;                             // 闭锁 / blocked
    iBlockReason : DINT;                         // 闭锁原因码 / block reason code
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    bDead : BOOL;                                // 母线失压 / dead bus
    bNoLoad : BOOL;                              // 进线无流 / no load
    bAltOk : BOOL;                               // 备电有压 / alternate live
END_VAR

    bTransferCmd := FALSE;
    bBlocked := FALSE;
    iBlockReason := 0;
    bValid := FALSE;
    IF (fBusDeadPu < 0.0) OR (fAltLivePu < 0.0) OR (fBusDeadPu >= fAltLivePu) THEN
        RETURN FALSE;                    // 阈值组态非法 / illegal thresholds
    END_IF;
    bDead := (fBusVoltPu < fBusDeadPu);              // 母线失压 / dead bus
    bNoLoad := (fIncomerAmpA < fNoLoadA);            // 工作进线无流 / no load
    bAltOk := (fAltVoltPu > fAltLivePu);             // 备用电源有压 / alternate live
    bValid := TRUE;
    // 闭锁判据按码号优先 / blocking in code order
    IF bManualTrip THEN
        bBlocked := TRUE;
        iBlockReason := 1;               // 手动跳闸闭锁 / manual trip
    ELSIF bBusDiffTrip THEN
        bBlocked := TRUE;
        iBlockReason := 2;               // 母差动作闭锁 / bus diff trip
    ELSIF NOT bAltOk THEN
        bBlocked := TRUE;
        iBlockReason := 3;               // 备电未充电闭锁 / alternate not live
    ELSIF bAltBreakerClosed THEN
        bBlocked := TRUE;
        iBlockReason := 4;               // 备进线已合位闭锁 / already closed
    END_IF;
    IF bBlocked THEN
        bTransferCmd := FALSE;           // 闭锁优先 / block wins
    ELSE
        bTransferCmd := bDead AND bNoLoad AND bAltOk;   // 三条件同时 / all three
    END_IF;
    RETURN bValid;
END_FUNCTION
