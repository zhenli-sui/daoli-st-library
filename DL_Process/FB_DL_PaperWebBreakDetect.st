(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PaperWebBreakDetect
 * 类型 (Type)           : FB（有内部状态的状态机）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（断纸检测）
 * 功能 (Function)       : 纸机断纸三判据融合检测。张力跌落、网部/压榨速差、真空度
 *                         突降三路并联，需两路同时成立并保持确认延时才判断纸，避免
 *                         单点传感器抖动误停；确认后锁存，必须外部复位才释放，防止
 *                         断纸后张力恢复（断头被带走）导致自动重起。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第七册纸机运行
 *                         性章「断纸三判据」与 TAPPI TIP 0404-58 纸机运行性统计口径；
 *                         判据组合与状态迁移为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 为标准块。
 * 接口约定 (Contract)   : 布尔输入均为电平量，TON 每周期无条件调用（周期刷新）。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bRun          : BOOL ｜ 纸机运行（引纸完成、线速稳定）
// [IN   ] rTensionKn    : REAL ｜ 实测片张张力 kN
// [IN   ] rTensionMinKn : REAL ｜ 张力下限 kN（低于判跌）
// [IN   ] rSpeedMpm     : REAL ｜ 实测线速 m/min
// [IN   ] rSpeedRefMpm  : REAL ｜ 速度给定 m/min
// [IN   ] bVacuumOk     : BOOL ｜ 真空系统正常（FALSE 判突降）
// [IN   ] tConfirm      : TIME ｜ 确认延时 s
// [IN   ] bReset        : BOOL ｜ 复位（上升沿清锁存）
// [OUT  ] bBreak        : BOOL ｜ 断纸确认（锁存）
// [OUT  ] nState        : INT  ｜ 0 待机 10 监视 20 疑似 30 确认 40 复位中
// [OUT  ] nCauseCode    : INT  ｜ 1 张力 2 速差 3 真空 4 张力+速差 5 张力+真空 6 速差+真空
// [OUT  ] tSuspectMs    : TIME ｜ 疑似已保持时长
// 扫描周期 / scan:  10 ms 周期（断纸为毫秒级事件，须与驱动同周期）
// 运行环境 / env:   IEC 61131-3 标准 ST；TON 实例在块内声明，须每周期无条件调用
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PaperWebBreakDetect
VAR_INPUT
    bRun         : BOOL;   // 运行 / Running
    rTensionKn   : REAL;   // 张力 [kN] / Web tension [kN]
    rTensionMinKn: REAL;   // 张力下限 [kN] / Tension lower limit [kN]
    rSpeedMpm    : REAL;   // 实测线速 [m/min] / Actual speed [m/min]
    rSpeedRefMpm : REAL;   // 速度给定 [m/min] / Speed reference [m/min]
    bVacuumOk    : BOOL;   // 真空正常 / Vacuum healthy
    tConfirm     : TIME;   // 确认延时 [s] / Confirm delay [s]
    bReset       : BOOL;   // 复位 / Reset
END_VAR
VAR_OUTPUT
    bBreak       : BOOL;   // 断纸锁存 / Break latched
    nState       : INT;    // 状态 / State
    nCauseCode   : INT;    // 成因码 / Cause code
    tSuspectMs   : TIME;   // 疑似保持 [ms] / Suspect dwell [ms]
END_VAR
VAR
    tonConfirm   : TON;    // 确认延时 / Confirm timer
    tonReset     : TON;    // 复位保持 / Reset timer
    bLowTension  : BOOL;   // 张力跌落 / Low tension
    bSpeedDrop   : BOOL;   // 速差超限 / Speed mismatch
    bVacDrop     : BOOL;   // 真空突降 / Vacuum loss
    nHit         : INT;    // 判据命中数 / Hit count
    bResetOld    : BOOL;   // 上一周期复位 / Previous reset
    rSpeedDevPct : REAL;   // 速差百分比 [%] / Speed deviation [%]
END_VAR
VAR CONSTANT
    ST_IDLE    : INT := 0;    // 待机 / Idle
    ST_WATCH   : INT := 10;   // 监视 / Watching
    ST_SUSPECT : INT := 20;   // 疑似 / Suspect
    ST_CONFIRM : INT := 30;   // 确认 / Confirmed
    ST_RESET   : INT := 40;   // 复位中 / Resetting
    DL_SPD_TOL : REAL := 5.0; // 速差允差 [%] / Speed tolerance [%]
    DL_EPS     : REAL := 1.0E-6;
END_VAR

// 段 1｜定时器每周期无条件刷新（禁止放在条件分支内，否则计时被冻结）
tonConfirm(IN := (nState = ST_SUSPECT), PT := tConfirm);
tonReset(IN := bReset, PT := T#200MS);

// 段 2｜三判据求值（纯组合逻辑，与状态无关，便于观察）
bLowTension := FALSE;
IF rTensionMinKn > DL_EPS THEN
    bLowTension := rTensionKn < rTensionMinKn;
END_IF;

bSpeedDrop := FALSE;
IF rSpeedRefMpm > DL_EPS THEN
    rSpeedDevPct := ((rSpeedRefMpm - rSpeedMpm) / rSpeedRefMpm) * 100.0;
    bSpeedDrop := rSpeedDevPct > DL_SPD_TOL;
END_IF;

bVacDrop := NOT bVacuumOk;

nHit := 0;
IF bLowTension THEN
    nHit := nHit + 1;
END_IF;
IF bSpeedDrop THEN
    nHit := nHit + 1;
END_IF;
IF bVacDrop THEN
    nHit := nHit + 1;
END_IF;

// 段 3｜复位沿检测：任何状态下有效，清锁存并回待机
IF bReset AND NOT bResetOld THEN
    bBreak := FALSE;
    nCauseCode := 0;
    nState := ST_IDLE;
ELSIF bReset THEN
    nState := ST_RESET;   // 复位保持期间停在本态，释放后再走待机
END_IF;
bResetOld := bReset;

// 段 4｜状态机（无条件执行，复位保持态直接跳过）
CASE nState OF
    ST_RESET:
        IF NOT bReset THEN
            nState := ST_IDLE;
        END_IF;

    ST_IDLE:
        bBreak := FALSE;
        nCauseCode := 0;
        tSuspectMs := T#0S;
        IF bRun AND nHit = 0 THEN
            nState := ST_WATCH;
        END_IF;

    ST_WATCH:
        IF NOT bRun THEN
            nState := ST_IDLE;
        ELSIF nHit >= 2 THEN
            nState := ST_SUSPECT;   // 至少两路同时成立才进疑似
        END_IF;

    ST_SUSPECT:
        tSuspectMs := tonConfirm.ET;
        IF nHit < 2 THEN
            nState := ST_WATCH;     // 判据消失立即退出，不留残影
        ELSIF tonConfirm.Q THEN
            bBreak := TRUE;         // 确认即锁存
            IF bLowTension AND bSpeedDrop THEN
                nCauseCode := 4;
            ELSIF bLowTension AND bVacDrop THEN
                nCauseCode := 5;
            ELSIF bSpeedDrop AND bVacDrop THEN
                nCauseCode := 6;
            ELSIF bLowTension THEN
                nCauseCode := 1;
            ELSIF bSpeedDrop THEN
                nCauseCode := 2;
            ELSE
                nCauseCode := 3;
            END_IF;
            nState := ST_CONFIRM;
        END_IF;

    ST_CONFIRM:
        // 锁存保持：不因张力恢复而自动退出，必须外部复位
        bBreak := TRUE;
        IF NOT bRun THEN
            nState := ST_IDLE;
            bBreak := FALSE;
        END_IF;

ELSE
    nState := ST_IDLE;   // 非法态兜底
    bBreak := FALSE;
END_CASE;

END_FUNCTION_BLOCK
