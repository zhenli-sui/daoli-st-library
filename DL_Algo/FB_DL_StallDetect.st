(*==============================================================================
 * 组件名称 (Component)  : FB_DL_StallDetect
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 堵转/卡料/皮带打滑判定：指令已给出且持续达运行条件，但反馈在
 *                         观察窗内变化量小于阈值 → 判堵转
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开工程判据 stall detection by feedback deviation（电机
 *                         保护/输送线堵塞检测的通用阈值判据），窗口+阈值双条件
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 时间由 fTsS 累加，不依赖平台时钟；
 *                         反馈源可为编码器速度/压力/流量任一
 * 接口约定 (Contract)   : 指令低于 fMinCmd 立即清零观察窗；fWindowS<=0 时按 1 拍即判，
 *                         调用方应给正数；bStall 为电平输出（条件消失自动复位）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
FUNCTION_BLOCK FB_DL_StallDetect
VAR_INPUT
    bEnable   : BOOL;
    bReset    : BOOL;
    fCmd      : LREAL;      (* 指令幅值（速度/转矩/流量） *)
    fFb       : LREAL;      (* 实际反馈 *)
    fMinCmd   : LREAL;      (* 视为“已下令”的指令门槛 *)
    fMinDelta : LREAL;      (* 窗口内最小应有变化量 *)
    fWindowS  : LREAL;      (* 观察窗 [s] *)
    fTsS      : LREAL;      (* 扫描周期 [s] *)
END_VAR
VAR_OUTPUT
    bStall    : BOOL;
    fWinProg  : LREAL;      (* 窗口进度 0..1（诊断） *)
    fWinDelta : LREAL;      (* 窗口内实测变化量（诊断） *)
END_VAR
VAR
    fRef    : LREAL;
    fTimer  : LREAL;
    fTs     : LREAL;
    bArmed  : BOOL;
END_VAR

IF bReset THEN
    bStall := FALSE;
    fTimer := 0.0;
    fRef := fFb;
    bArmed := FALSE;
    fWinProg := 0.0;
    fWinDelta := 0.0;
    RETURN;
END_IF;

fTs := fTsS;
IF fTs <= 0.0 THEN
    fTs := 0.001;
END_IF;

IF (NOT bEnable) OR (ABS(fCmd) < ABS(fMinCmd)) THEN
    bStall := FALSE;
    fTimer := 0.0;
    fRef := fFb;
    bArmed := FALSE;
    fWinProg := 0.0;
    fWinDelta := 0.0;
    RETURN;
END_IF;

IF NOT bArmed THEN
    fRef := fFb;                    (* 下令瞬间取基准，避免把启动加速段算成卡死 *)
    fTimer := 0.0;
    bArmed := TRUE;
END_IF;

fTimer := fTimer + fTs;
fWinDelta := fFb - fRef;

IF fWindowS > 0.0 THEN
    fWinProg := fTimer / fWindowS;
    IF fWinProg > 1.0 THEN
        fWinProg := 1.0;
    END_IF;
ELSE
    fWinProg := 1.0;
END_IF;

IF (fTimer >= fWindowS) AND (ABS(fWinDelta) < ABS(fMinDelta)) THEN
    bStall := TRUE;
ELSE
    bStall := FALSE;
END_IF;
END_FUNCTION_BLOCK
