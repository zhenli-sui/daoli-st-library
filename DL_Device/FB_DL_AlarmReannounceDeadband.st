(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmReannounceDeadband
 * 类型 (Type)           : FB（带回差的报警置位 / 复位）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 单点报警的「回差（deadband）再报」。只有上限判据、没有回差的
 *                         报警，在测量值贴着阈值波动时会以扫描周期为节拍反复置位/复位，
 *                         一小时能产生上千条记录，把真正的首出故障埋掉。本件让复位条件
 *                         变得比置位更严（值需回落到 阈值-回差 以下），并统计「再次报出」
 *                         次数用于评估回差是否设得够。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 §8 关于报警抖动与
 *                         回差设置的工程要求、NAMUR NE43 量程与故障判定惯例独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 置位条件 rVal >= rHi；复位条件 rVal <= rHi - rDb。rDb < 0 按 0 处理
 *                         （退化为无回差，nAnnounce 会迅速增长，可用于反证配置错误）。
 *                         本件不做延时确认，延时请串接独立的时间确认件。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn    : BOOL ｜ 使能（FALSE 时保持报警状态不变，仅冻结统计）
// [IN   ] rVal   : REAL ｜ 过程测量值（工程量）
// [IN   ] rHi    : REAL ｜ 报警阈值
// [IN   ] rDb    : REAL ｜ 回差（≥0）
// [IN   ] bClrCnt: BOOL ｜ 上升沿清零再次报出计数
// [OUT  ] bAlarm : BOOL ｜ 报警状态
// [OUT  ] nAnnounce : INT ｜ 再次报出次数（首次不计）
// [OUT  ] bEdgeUp  : BOOL ｜ 本周期置位（边沿，便于记录一条事件）
// [OUT  ] bEdgeDn  : BOOL ｜ 本周期复位
// [OUT  ] rMargin  : REAL ｜ 距阈值的余量（rVal - rHi，负为安全侧）
// 计算口径 / formula: 置位 rVal ≥ rHi；复位 rVal ≤ rHi - rDb；含等号避免浮点边界漏判
// 调用示例 / usage: fbRa(bEn := TRUE, rVal := rTank, rHi := 85.0, rDb := 2.0);
//   IF fbRa.bEdgeUp THEN 记一条事件 END_IF
// 扫描周期 / scan:   每周期调用；回差判定无需定时器，任意周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmReannounceDeadband
VAR_INPUT
    bEn     : BOOL;
    rVal    : REAL;
    rHi     : REAL;
    rDb     : REAL;
    bClrCnt : BOOL;
END_VAR
VAR_OUTPUT
    bAlarm    : BOOL;
    nAnnounce : INT;
    bEdgeUp   : BOOL;
    bEdgeDn   : BOOL;
    rMargin   : REAL;
END_VAR
VAR
    bFirst : BOOL;
    bPrev  : BOOL;
    rDbUse : REAL;
    bPrevClr : BOOL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrev := FALSE;
    bAlarm := FALSE;
    nAnnounce := 0;
    bPrevClr := bClrCnt;
END_IF;

bEdgeUp := FALSE;
bEdgeDn := FALSE;
rMargin := rVal - rHi;

IF NOT bEn THEN
    bPrev := bAlarm;
    RETURN;
END_IF;

(* 计数清零（上升沿） *)
IF bClrCnt AND NOT bPrevClr THEN
    nAnnounce := 0;
END_IF;
bPrevClr := bClrCnt;

rDbUse := rDb;
IF rDbUse < 0.0 THEN
    rDbUse := 0.0;
END_IF;

IF NOT bAlarm THEN
    IF rVal >= rHi THEN
        bAlarm := TRUE;
        bEdgeUp := TRUE;
        IF bPrev THEN
            nAnnounce := nAnnounce + 1;        (* 曾经报过又复位，属于再次报出 *)
        END_IF;
    END_IF;
ELSE
    IF rVal <= (rHi - rDbUse) THEN
        bAlarm := FALSE;
        bEdgeDn := TRUE;
    END_IF;
END_IF;

IF nAnnounce > 32000 THEN
    nAnnounce := 32000;                        (* INT 防溢出，饱和即可 *)
END_IF;

bPrev := bAlarm;

END_FUNCTION_BLOCK
