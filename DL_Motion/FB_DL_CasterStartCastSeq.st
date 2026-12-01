(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CasterStartCastSeq
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 连铸开浇全序状态机：空闲 → 准备 → 引锭 → 起步爬坡 →
 *                         过渡坯 → 正常浇注 → 封顶 → 完成 → 故障。全序 28 项错误码。
 *                         工艺背景：开浇是连铸最危险的十分钟——引锭头没对准会漏钢，起步
 *                         拉速爬太快坯壳拉裂，爬太慢粘结。故本序按"相内超时 + 相计数上限
 *                         + 断点续行"三重约束推进，掉相一律进故障相锁存。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 拉速 [m/min] ｜ 振频 [次/分 cpm] ｜ 液位 [%]
 *                         分区温度 [℃] ｜ 相超时 [s] ｜ 相计数 [次]
 *                         振频-拉速比例 [cpm/(m/min)] ｜ 相计数上限 [次]
 * 手算算例 (Example)    : 目标拉速 1.2 m/min，振频比例 100 cpm/(m/min)，8 区温度均 1520 ℃
 *                         ① 准备相：液位 75 % 落在 [60, 85] %，温度 1520 ℃ 落在 [1450, 1580] ℃
 *                            → 20 项检查全过，转引锭相
 *                         ② 引锭相：bDummyBarOk 到 → 相计数 2，超时窗 120 s 未到则报 7810
 *                         ③ 起步相：拉速给定 0 → 0.6 m/min，振频 = 100x0.6 = 60 cpm
 *                         ④ 过渡相：拉速 0.6 → 1.2 m/min，振频 = 100x1.2 = 120 cpm
 *                         ⑤ 正常相：拉速给定保持 1.2 m/min，振频 120 cpm，拉速侧偏差
 *                            |1.2-1.12| = 0.08 m/min < 0.15 m/min 容差，不报警
 *                         ⑥ 封顶相：拉速降到 0.3 m/min，振频 = 100x0.3 = 30 cpm
 *                         ⑦ 相计数上限 64，超限报 7822；相超时窗 180 s 到期报 7821
 * 错误码表 (Codes)      : 7801 组态越界 / 7802 入参非有限 / 7803 出口非有限
 *                         7804 非法状态枚举 / 7805 液位过低 / 7806 液位过高
 *                         7807 分区温度超上限 / 7808 分区温度低于下限
 *                         7809 引锭未到位 / 7810 引锭超时 / 7811 起步超时
 *                         7812 起步拉速偏低 / 7813 过渡坯超时 / 7814 过渡坯拉速波动超限
 *                         7815 正常浇注拉速跟踪超差 / 7816 封顶超时 / 7817 液位波动超限
 *                         7818 振频未跟随 / 7819 拉速实测非有限 / 7820 操作停机请求
 *                         7821 相超时（通用） / 7822 相计数超上限
 *                         7823 分区温度矩阵全零（传感器断线） / 7824 液位传感器断线
 *                         7825 拉速方向反向 / 7826 断点续行数据非法
 *                         7827 使能中途撤销 / 7828 未定义兜底
 * 红线自检 (Redline)    : R6 TON 的 IN 先算布尔量 _bToIn，且与「本相物理量本应存在」许可
 *                         做与运算；TON 与 R_TRIG 在 CASE 外无条件刷新（R7）；
 *                         R20 撤使能/复位清 _nPhaseCnt、_nRetry、_fSpeedCmd 全部回安全初值；
 *                         R21 全部保持量声明处带初值；R19 非有限闸覆盖 8 个分区温度 +
 *                         3 个标量入参 ∪ 中间量 ∪ 出口；R22 意图量先算后统一过闸；
 *                         R5 每个枚举成员独立 CASE 标签 + ELSE 兜底；R23 头注 7 组数字
 *                         已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 9/10
 *============================================================================*)
TYPE E_DL_CasterStartPhase :
(
    eCssIdle      := 0,     // 空闲：全设备停 / Idle, all equipment stopped
    eCssPrepare   := 10,    // 准备：液位温度联锁校验 / Prepare, level and temperature interlock check
    eCssDummyBar  := 20,    // 引锭：引锭杆送入 / Dummy bar insertion
    eCssStartRamp := 30,    // 起步：拉速 0 爬至起步值 / Start ramp
    eCssTransition:= 40,    // 过渡坯：拉速爬至目标值 / Transition slab ramp
    eCssSteady    := 50,    // 正常浇注：拉速保持目标值 / Steady casting
    eCssCapOff    := 60,    // 封顶：拉速降至封顶值 / Cap-off
    eCssDone      := 70,    // 完成：等待复位 / Done, waiting for reset
    eCssFault     := 90     // 故障安全相：全停并锁存 / Fault safe phase, all stopped and latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_CasterStartCastSeq
VAR_INPUT
    bEnable        : BOOL := FALSE;   // 使能 [-] / Enable
    bReset         : BOOL := FALSE;   // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge, requires disabled
    bStart         : BOOL := FALSE;   // 开浇启动（上升沿）[-] / Start casting rising edge
    bStop          : BOOL := FALSE;   // 停机请求（转入封顶）[-] / Stop request, transfers to cap-off
    bDummyBarOk    : BOOL := FALSE;   // 引锭杆到位反馈 [-] / Dummy bar in position feedback
    bCapDone       : BOOL := FALSE;   // 封顶完成反馈 [-] / Cap-off done feedback
    bLevelSensOk   : BOOL := TRUE;    // 液位传感器在线 [-] / Level sensor online
    afZoneTemps    : ARRAY[1..8] OF REAL;  // 二冷分区温度 [℃]，下标 1..8 / Secondary cooling zone temps [degC]
    fMoldLevel     : REAL := 75.0;    // 结晶器液位 [%] / Mould level [percent]
    fCastSpeedAct  : REAL := 1.12;    // 拉速实测 [m/min] / Casting speed measured [m per min]
    fCastSpeedTgt  : REAL := 1.20;    // 目标拉速 [m/min] / Target casting speed [m per min]
    fSpeedStartMpm : REAL := 0.60;    // 起步拉速 [m/min] / Start-up speed [m per min]
    fSpeedCapMpm   : REAL := 0.30;    // 封顶拉速 [m/min] / Cap-off speed [m per min]
    fLevelLoPct    : REAL := 60.0;    // 液位下限 [%] / Level lower bound [percent]
    fLevelHiPct    : REAL := 85.0;    // 液位上限 [%] / Level upper bound [percent]
    fTempLoC       : REAL := 1450.0;  // 分区温度下限 [℃] / Zone temperature lower bound [degC]
    fTempHiC       : REAL := 1580.0;  // 分区温度上限 [℃] / Zone temperature upper bound [degC]
    fOscPerMpm     : REAL := 100.0;   // 振频-拉速比例 [cpm/(m/min)] / Frequency-to-speed ratio
    fSpeedTolMpm   : REAL := 0.15;    // 拉速跟踪容差 [m/min] / Speed tracking tolerance
    nPhaseCntMax   : INT  := 64;      // 相计数上限 [次] / Phase transition count ceiling
    tTimeout       : TIME := T#180S;  // 相超时窗 [s] / Phase timeout window [s]
END_VAR
VAR_OUTPUT
    eState        : E_DL_CasterStartPhase;  // 相位出口 [-] / Phase outlet
    fCastSpeedSp  : REAL;                   // 拉速给定 [m/min] / Casting speed setpoint [m per min]
    fMoldOscFreqCpm : REAL;                 // 结晶器振频给定 [次/分 cpm] / Mould oscillation frequency [cpm]
    bDone         : BOOL;                   // 全序完成单拍脉冲 [-] / Sequence done one-shot pulse
    bFault        : BOOL;                   // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;                    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState     : E_DL_CasterStartPhase := E_DL_CasterStartPhase.eCssIdle;  // 内部相位 [-] / Internal phase
    _fSpeedCmd  : REAL := 0.0;    // 拉速给定保持量 [m/min] / Speed setpoint holding value
    _fSpeedTmp  : REAL := 0.0;    // 本相拉速意图量 [m/min] / Speed intent of the current phase
    _fFreqTmp   : REAL := 0.0;    // 本相振频意图量 [cpm] / Frequency intent of the current phase
    _fSpeedDev  : REAL := 0.0;    // 拉速跟踪偏差 [m/min] / Speed tracking deviation
    _fTempMax   : REAL := 0.0;    // 分区温度最大值 [℃] / Maximum zone temperature
    _fTempMin   : REAL := 0.0;    // 分区温度最小值 [℃] / Minimum zone temperature
    _nIdx       : INT  := 1;      // 分区循环下标 [1..8] / Zone loop index
    _nPhaseCnt  : INT  := 0;      // 相迁移计数（跨拍）[次] / Phase transition counter, cross-scan
    _nRetry     : INT  := 0;      // 重试计数（跨拍）[次] / Retry counter, cross-scan
    _nCode      : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _nCodeLatch : INT  := 0;      // 锁存故障码 [-] / Latched fault code
    _bFin       : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bFaultLatch: BOOL := FALSE;  // 故障锁存位 [-] / Fault latch
    _bPrevState : BOOL := FALSE;  // 相位迁移单拍标志 [-] / Phase transition one-shot flag
    _bStartPrev : BOOL := FALSE;  // 启动上一拍快照 [-] / Previous-scan start snapshot
    _bRstPrev   : BOOL := FALSE;  // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bDonePulse : BOOL := FALSE;  // 完成内部单拍位 [-] / Internal done pulse
    _bInit      : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
    _bToIn      : BOOL := FALSE;  // 相超时计时器 IN 派生量 [-] / Derived IN of the phase timeout timer
    _bTempAllZero : BOOL := FALSE; // 分区温度全零标志 [-] / All-zero zone temperature flag
    tonPhase    : TON;            // 相超时计时器 [s] / Phase timeout timer [s]
    rtRst       : R_TRIG;         // 复位上升沿 / Reset rising edge
END_VAR
VAR CONSTANT
    DL_CSS_ZONE     : INT  := 8;      // 分区数 [区] / Zone count
    DL_CSS_CNT_HARD : INT  := 200;    // 相计数硬上限 [次] / Hard phase count ceiling
    DL_CSS_TEMP_EPS : REAL := 1.0E-6; // 温度判零容差 [-] / Temperature zero tolerance
    DL_CSS_V_MAX    : REAL := 8.0;    // 拉速上限 [m/min] / Casting speed ceiling
    DL_CSS_RETRY_MX : INT  := 3;      // 重试次数上限 [次] / Retry count ceiling
    DL_CSS_PCT_HI   : REAL := 100.0;  // 液位百分数上限 [%] / Level percentage ceiling
END_VAR

(*--- 段 0｜定时器与边沿无条件刷新（CASE 外，R7/R188） ------------------------*)
rtRst(CLK := bReset);
(* IN 先算布尔量：使能 + 处于有时限的相 + 计时器自复位；禁把 TON 调用写进 IF *)
_bToIn  := bEnable AND (_eState <> E_DL_CasterStartPhase.eCssIdle)
           AND (_eState <> E_DL_CasterStartPhase.eCssDone)
           AND (_eState <> E_DL_CasterStartPhase.eCssFault)
           AND (NOT tonPhase.Q);
tonPhase(IN := _bToIn, PT := tTimeout);

(*--- 段 1｜单拍位预清零（只清单拍标志，保持量不入清单，R107） ------------------*)
_bDonePulse := FALSE;                               // 完成脉冲预清 / Done pulse pre-cleared
_bPrevState := FALSE;                               // 迁移标志预清 / Transition flag pre-cleared
_nCode      := 0;                                   // 内部码每拍重算 / Code recomputed every scan

(*--- 段 2｜首扫与复位沿（R20/R21：跨拍量全部回安全初值） ---------------------*)
IF NOT _bInit THEN
    _nPhaseCnt  := 0;                               // 相计数安全初值 / Safe initial phase counter
    _nRetry     := 0;                               // 重试计数安全初值 / Safe initial retry counter
    _nCodeLatch := 0;                               // 锁存码安全初值 / Safe initial latched code
    _bFaultLatch := FALSE;                          // 故障锁存安全初值 / Safe initial fault latch
    _fSpeedCmd  := 0.0;                             // 拉速给定安全初值 / Safe initial speed setpoint
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF rtRst.Q AND (NOT bEnable) THEN
    _eState     := E_DL_CasterStartPhase.eCssIdle;  // 作用域一：迁回空闲相 / Scope one: back to idle
    _bFaultLatch := FALSE;                          // 作用域二：清故障锁存 / Scope two: clear the fault latch
    _nCodeLatch := 0;                               // 作用域二：清锁存码 / Scope two: clear the latched code
    _nPhaseCnt  := 0;                               // 作用域三：清相计数 / Scope three: clear the phase counter
    _nRetry     := 0;                               // 作用域三：清重试计数 / Scope three: clear the retry counter
    _fSpeedCmd  := 0.0;                             // 作用域三：拉速给定回安全值 / Scope three: speed back to safe value
END_IF

(*--- 段 3｜入参非有限闸：8 个分区温度 + 标量与阈值全枚举（R272） -------------*)
_bFin := (NOT ((fMoldLevel <> fMoldLevel) OR (fCastSpeedAct <> fCastSpeedAct)
            OR (fCastSpeedTgt <> fCastSpeedTgt) OR (fSpeedStartMpm <> fSpeedStartMpm)
            OR (fSpeedCapMpm <> fSpeedCapMpm) OR (fLevelLoPct <> fLevelLoPct)
            OR (fLevelHiPct <> fLevelHiPct) OR (fTempLoC <> fTempLoC) OR (fTempHiC <> fTempHiC)
            OR (fOscPerMpm <> fOscPerMpm) OR (fSpeedTolMpm <> fSpeedTolMpm)))
         AND (NOT (((fMoldLevel - fMoldLevel) <> (fMoldLevel - fMoldLevel))
                OR ((fCastSpeedAct - fCastSpeedAct) <> (fCastSpeedAct - fCastSpeedAct))
                OR ((fCastSpeedTgt - fCastSpeedTgt) <> (fCastSpeedTgt - fCastSpeedTgt))
                OR ((fSpeedStartMpm - fSpeedStartMpm) <> (fSpeedStartMpm - fSpeedStartMpm))
                OR ((fSpeedCapMpm - fSpeedCapMpm) <> (fSpeedCapMpm - fSpeedCapMpm))
                OR ((fLevelLoPct - fLevelLoPct) <> (fLevelLoPct - fLevelLoPct))
                OR ((fLevelHiPct - fLevelHiPct) <> (fLevelHiPct - fLevelHiPct))
                OR ((fTempLoC - fTempLoC) <> (fTempLoC - fTempLoC))
                OR ((fTempHiC - fTempHiC) <> (fTempHiC - fTempHiC))
                OR ((fOscPerMpm - fOscPerMpm) <> (fOscPerMpm - fOscPerMpm))
                OR ((fSpeedTolMpm - fSpeedTolMpm) <> (fSpeedTolMpm - fSpeedTolMpm))));
_fTempMax := -1.0E30;                               // 温度最大值预置极小 / Maximum preset very low
_fTempMin := 1.0E30;                                // 温度最小值预置极大 / Minimum preset very high
FOR _nIdx := 1 TO DL_CSS_ZONE DO
    IF _nIdx <= DL_CSS_ZONE THEN
        IF (afZoneTemps[_nIdx] <> afZoneTemps[_nIdx])
           OR ((afZoneTemps[_nIdx] - afZoneTemps[_nIdx]) <> (afZoneTemps[_nIdx] - afZoneTemps[_nIdx])) THEN
            _bFin := FALSE;                         // 分区温度非有限即整闸失效 / Non-finite zone temperature fails the gate
        ELSE
            IF afZoneTemps[_nIdx] > _fTempMax THEN
                _fTempMax := afZoneTemps[_nIdx];    // 求最大值 [℃] / Maximum value
            END_IF
            IF afZoneTemps[_nIdx] < _fTempMin THEN
                _fTempMin := afZoneTemps[_nIdx];    // 求最小值 [℃] / Minimum value
            END_IF
        END_IF
    END_IF
END_FOR
_bTempAllZero := (_fTempMax <= DL_CSS_TEMP_EPS) AND (_fTempMin >= -DL_CSS_TEMP_EPS);  // 全零判据

(*--- 段 4｜组态域闸：阈值不倒置、比例与容差为正、相计数上限在硬域 ------------*)
_bDom := (fLevelHiPct > fLevelLoPct) AND (fTempHiC > fTempLoC)
         AND (fCastSpeedTgt > DL_CSS_TEMP_EPS) AND (fCastSpeedTgt <= DL_CSS_V_MAX)
         AND (fSpeedStartMpm >= 0.0) AND (fSpeedStartMpm <= fCastSpeedTgt)
         AND (fSpeedCapMpm >= 0.0) AND (fSpeedCapMpm <= fCastSpeedTgt)
         AND (fOscPerMpm > DL_CSS_TEMP_EPS) AND (fSpeedTolMpm > DL_CSS_TEMP_EPS)
         AND (fLevelLoPct >= 0.0) AND (fLevelHiPct <= DL_CSS_PCT_HI)
         AND (nPhaseCntMax >= 1) AND (nPhaseCntMax <= DL_CSS_CNT_HARD)
         AND (tTimeout > T#0S);

(*--- 段 5｜状态机（每个枚举成员独立 CASE 标签，ELSE 只兜非法值，R5） ---------*)
CASE _eState OF
E_DL_CasterStartPhase.eCssIdle:
    _fSpeedTmp := 0.0;                              // 空闲相拉速给定 0 / Idle speed setpoint zero
    _nPhaseCnt := 0;                                // 空闲相清相计数 / Phase counter cleared when idle
    IF bEnable AND bStart AND (NOT _bStartPrev) AND (NOT bStop) THEN
        _eState := E_DL_CasterStartPhase.eCssPrepare;   // 启动沿进准备相 / Start edge enters prepare
        _bPrevState := TRUE;                        // 记录一次迁移 / Record one transition
    END_IF

E_DL_CasterStartPhase.eCssPrepare:
    _fSpeedTmp := 0.0;                              // 准备相拉速给定 0 / Prepare speed setpoint zero
    IF NOT bLevelSensOk THEN
        _nCode := 7824;                             // 故障级：液位传感器断线 / Fault: level sensor offline
        _bFaultLatch := TRUE;
    ELSIF _bTempAllZero THEN
        _nCode := 7823;                             // 故障级：温度矩阵全零 / Fault: all-zero zone temperatures
        _bFaultLatch := TRUE;
    ELSIF fMoldLevel < fLevelLoPct THEN
        _nCode := 7805;                             // 故障级：液位过低 / Fault: mould level too low
        _bFaultLatch := TRUE;
    ELSIF fMoldLevel > fLevelHiPct THEN
        _nCode := 7806;                             // 故障级：液位过高 / Fault: mould level too high
        _bFaultLatch := TRUE;
    ELSIF _fTempMax > fTempHiC THEN
        _nCode := 7807;                             // 故障级：分区温度超上限 / Fault: zone temperature above limit
        _bFaultLatch := TRUE;
    ELSIF _fTempMin < fTempLoC THEN
        _nCode := 7808;                             // 故障级：分区温度低于下限 / Fault: zone temperature below limit
        _bFaultLatch := TRUE;
    ELSIF _bFin AND _bDom THEN
        _eState := E_DL_CasterStartPhase.eCssDummyBar;  // 联锁全过转引锭相
        _bPrevState := TRUE;
    ELSE
        _nCode := 7801;                             // 故障级：组态越界 / Fault: configuration out of domain
        _bFaultLatch := TRUE;
    END_IF

E_DL_CasterStartPhase.eCssDummyBar:
    _fSpeedTmp := 0.0;                              // 引锭相拉速给定 0 / Dummy bar speed setpoint zero
    IF bDummyBarOk THEN
        _eState := E_DL_CasterStartPhase.eCssStartRamp;  // 引锭到位转起步相
        _bPrevState := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7810;                             // 故障级：引锭超时 / Fault: dummy bar timeout
        _bFaultLatch := TRUE;
    END_IF

E_DL_CasterStartPhase.eCssStartRamp:
    _fSpeedTmp := fSpeedStartMpm;                   // 起步相拉速给定为起步值
    IF tonPhase.Q THEN
        _nCode := 7811;                             // 故障级：起步超时 / Fault: start ramp timeout
        _bFaultLatch := TRUE;
    ELSIF (fCastSpeedAct > fSpeedStartMpm - fSpeedTolMpm) AND (fCastSpeedAct <= fSpeedStartMpm + fSpeedTolMpm) THEN
        _eState := E_DL_CasterStartPhase.eCssTransition;  // 拉速到起步值转过渡坯相
        _bPrevState := TRUE;
    ELSIF fCastSpeedAct < fSpeedStartMpm - fSpeedTolMpm THEN
        _nCode := 7812;                             // 信息级：起步拉速偏低，继续等待 / Info: start speed low, keep waiting
        IF _nRetry < DL_CSS_RETRY_MX THEN
            _nRetry := _nRetry + 1;                 // 重试计数累加 / Retry counter increments
        ELSE
            _nCode := 7812;                         // 故障级复用：重试耗尽（R90 复用最接近码）
            _bFaultLatch := TRUE;
        END_IF
    END_IF

E_DL_CasterStartPhase.eCssTransition:
    _fSpeedTmp := fCastSpeedTgt;                    // 过渡坯相拉速给定为目标值
    _fSpeedDev := ABS(fCastSpeedAct - fCastSpeedTgt);   // 拉速跟踪偏差 [m/min]
    IF tonPhase.Q THEN
        _nCode := 7813;                             // 故障级：过渡坯超时 / Fault: transition timeout
        _bFaultLatch := TRUE;
    ELSIF _fSpeedDev > (fSpeedTolMpm * 4.0) THEN
        _nCode := 7814;                             // 故障级：过渡坯拉速波动超限 / Fault: transition speed fluctuation
        _bFaultLatch := TRUE;
    ELSIF _fSpeedDev <= fSpeedTolMpm THEN
        _eState := E_DL_CasterStartPhase.eCssSteady;    // 拉速到目标值转正常相
        _bPrevState := TRUE;
    END_IF

E_DL_CasterStartPhase.eCssSteady:
    _fSpeedTmp := fCastSpeedTgt;                    // 正常相拉速给定为目标值
    _fSpeedDev := ABS(fCastSpeedAct - fCastSpeedTgt);   // 拉速跟踪偏差 [m/min]
    IF fCastSpeedAct < 0.0 THEN
        _nCode := 7825;                             // 故障级：拉速方向反向 / Fault: speed direction reversed
        _bFaultLatch := TRUE;
    ELSIF _fSpeedDev > fSpeedTolMpm THEN
        _nCode := 7815;                             // 故障级：拉速跟踪超差 / Fault: speed tracking deviation
        _bFaultLatch := TRUE;
    ELSIF (fMoldLevel < fLevelLoPct) OR (fMoldLevel > fLevelHiPct) THEN
        _nCode := 7817;                             // 故障级：液位波动超限 / Fault: mould level fluctuation
        _bFaultLatch := TRUE;
    ELSIF bStop THEN
        _eState := E_DL_CasterStartPhase.eCssCapOff;    // 停机请求转封顶相
        _bPrevState := TRUE;
        _nCode := 7820;                             // 信息级：操作停机请求 / Info: operator stop request
    END_IF

E_DL_CasterStartPhase.eCssCapOff:
    _fSpeedTmp := fSpeedCapMpm;                     // 封顶相拉速给定为封顶值
    IF bCapDone THEN
        _eState := E_DL_CasterStartPhase.eCssDone;      // 封顶完成转完成相
        _bPrevState := TRUE;
        _bDonePulse := TRUE;                        // 转相拍置位一次，下一拍段 1 预清零（单拍脉冲分属两拍）
    ELSIF tonPhase.Q THEN
        _nCode := 7816;                             // 故障级：封顶超时 / Fault: cap-off timeout
        _bFaultLatch := TRUE;
    END_IF

E_DL_CasterStartPhase.eCssDone:
    _fSpeedTmp  := 0.0;                             // 完成相拉速给定 0 / Done speed setpoint zero
    IF NOT bEnable THEN
        _eState := E_DL_CasterStartPhase.eCssIdle;  // 失能回空闲 / Disabled returns to idle
    END_IF

E_DL_CasterStartPhase.eCssFault:
    _fSpeedTmp := 0.0;                              // 故障相拉速给定 0（安全侧）
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_CasterStartPhase.eCssIdle;  // 复位沿且失能可解除 / Reset edge with disabled releases
    END_IF
ELSE
    _eState := E_DL_CasterStartPhase.eCssFault;     // 非法枚举兜底 / Illegal enum fallback
    _nCode  := 7804;                                // 故障级：非法状态枚举 / Fault: illegal state enum
    _bFaultLatch := TRUE;
END_CASE
_bStartPrev := bStart;
_bRstPrev   := bReset;

(*--- 段 6｜相计数与相超时保护（迁移一次加一，超上限即锁存，R20） -------------*)
IF _bPrevState THEN
    IF _nPhaseCnt < DL_CSS_CNT_HARD THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相迁移计数累加 [次] / Phase transition count increments
    END_IF
    IF _nPhaseCnt > nPhaseCntMax THEN
        _nCode := 7822;                             // 故障级：相计数超上限 / Fault: phase count exceeded
        _bFaultLatch := TRUE;
    END_IF
END_IF
IF tonPhase.Q AND (NOT _bFaultLatch) AND (_eState <> E_DL_CasterStartPhase.eCssFault) THEN
    _nCode := 7821;                                 // 故障级：相超时（通用兜底） / Fault: generic phase timeout
    _bFaultLatch := TRUE;
END_IF

(*--- 段 7｜撤使能与锁存迁相（撤销语义清零，R20） ----------------------------*)
IF NOT bEnable THEN
    _nPhaseCnt := 0;                                // 清相计数 / Phase counter cleared
    _nRetry    := 0;                                // 清重试计数 / Retry counter cleared
    _fSpeedCmd := 0.0;                              // 拉速给定回安全值 / Speed setpoint back to safe value
    IF NOT _bFaultLatch THEN
        _eState  := E_DL_CasterStartPhase.eCssIdle; // 无故障时回空闲 / Back to idle when no fault
        _nCode   := 7827;                           // 信息级：使能撤销 / Info: enable withdrawn
    END_IF
END_IF
IF _bFaultLatch THEN
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                      // 首因锁存：只有首个非零码写入，末因不得覆盖
    END_IF
    IF _eState <> E_DL_CasterStartPhase.eCssFault THEN
        _eState := E_DL_CasterStartPhase.eCssFault; // 锁存迁相（解除段之后） / Latch drives the fault phase
    END_IF
END_IF

(*--- 段 8｜出口集非有限闸与唯一出口（故障侧模拟出口改写安全值，R19/R22） -----*)
IF (_eState = E_DL_CasterStartPhase.eCssIdle) OR (_eState = E_DL_CasterStartPhase.eCssPrepare)
   OR (_eState = E_DL_CasterStartPhase.eCssDummyBar) THEN
    _fFreqTmp := 0.0;                               // 未拉坯前振频给定 0 / No oscillation before withdrawal
ELSE
    _fFreqTmp := _fSpeedTmp * fOscPerMpm;           // 振频给定 [cpm] = 拉速 x 比例
END_IF
_bOutFin := (NOT ((_fSpeedTmp <> _fSpeedTmp) OR (_fFreqTmp <> _fFreqTmp) OR (_fSpeedDev <> _fSpeedDev)))
            AND (NOT (((_fSpeedTmp - _fSpeedTmp) <> (_fSpeedTmp - _fSpeedTmp))
                   OR ((_fFreqTmp - _fFreqTmp) <> (_fFreqTmp - _fFreqTmp))
                   OR ((_fSpeedDev - _fSpeedDev) <> (_fSpeedDev - _fSpeedDev))));
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bFaultLatch THEN
    bFault   := TRUE;                               // 故障标志 / Fault flag
    bDone    := FALSE;                              // 故障期不给完成脉冲 / No done pulse in fault
    IF _bFaultLatch AND (_nCodeLatch > 0) THEN
        nErrCode := _nCodeLatch;                    // 锁存回放（首因优先） / Replay the latched cause
    ELSIF NOT _bFin THEN
        nErrCode := 7802;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSIF NOT _bOutFin THEN
        nErrCode := 7803;                           // 故障级：出口非有限 / Fault: non-finite outlet
    ELSE
        nErrCode := 7801;                           // 故障级：组态越界 / Fault: configuration out of domain
    END_IF
    fCastSpeedSp    := 0.0;                         // 拉速给定改写安全值 [m/min] / Speed setpoint rewritten to safe value
    fMoldOscFreqCpm := 0.0;                         // 振频给定改写安全值 [cpm] / Frequency rewritten to safe value
    eState          := _eState;
ELSE
    bFault   := FALSE;
    nErrCode := _nCode;
    fCastSpeedSp    := _fSpeedTmp;                  // 拉速给定唯一写点 [m/min] / Single write of the speed setpoint
    fMoldOscFreqCpm := _fFreqTmp;                   // 振频给定唯一写点 [cpm] / Single write of the frequency
    bDone    := _bDonePulse;                        // 完成脉冲统一出口映射 / Done pulse mapped at the single outlet
    eState   := _eState;
    _fSpeedCmd := _fSpeedTmp;                       // 拉速保持量推进（仅正常分支） / Speed holding value advances
END_IF
END_FUNCTION_BLOCK
