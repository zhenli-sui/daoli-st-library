(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsepticZonePressureGuard
 * 类型 (Type)           : FB（食品饮料：无菌区压差级联与破坏联动）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料无菌灌装
 * 功能 (Function)       : 无菌灌装靠"正压阶梯"挡住外界空气：无菌腔压力 > 灌装区 >
 *                         缓冲间 > 非洁净区，每一级都必须保持正向压差且顺序不能
 *                         颠倒。单看某一级的绝对值会漏掉最危险的情况——两级都"合格"
 *                         但梯度反了（缓冲间比灌装区还高），此时污染空气会从产品
 *                         出口倒灌。本件同时判两件事：① 每级压差不低于下限；
 *                         ② 级间梯度不得反向递减。任一不满足并持续确认时间即判
 *                         破坏，锁存并给出首破级号，供联动停止灌装与 H₂O₂ 灭菌。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据无菌灌装隔离器正压阶梯
 *                         （cascade differential pressure）与压差破坏即停灌的
 *                         通行要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 压差均为"该区相对外界的正压"（Pa）。rDp1 为最高级
 *                         （无菌腔），rDp3 为最低级。bBreach 锁存，需 bReset。
 *                         nBreachStage: 1/2/3 表示该级压差不足，4 表示梯度反序。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable     : BOOL ｜ 使能监视
// [IN   ] rDp1        : REAL ｜ 无菌腔压差（Pa）
// [IN   ] rDp2        : REAL ｜ 灌装区压差（Pa）
// [IN   ] rDp3        : REAL ｜ 缓冲间压差（Pa）
// [IN   ] rMinDp      : REAL ｜ 每级最小压差（Pa）
// [IN   ] rMinGrade   : REAL ｜ 相邻级最小梯度（Pa，>0）
// [IN   ] nConfirmMs  : INT  ｜ 破坏确认时间（ms，防开门瞬时扰动误停）
// [IN   ] nCycleMs    : INT  ｜ 任务周期（ms）
// [IN   ] bReset      : BOOL ｜ 复位锁存
// [OUT  ] bBreach     : BOOL ｜ 压差破坏（锁存）
// [OUT  ] bBreachRaw  : BOOL ｜ 即时判据
// [OUT  ] nBreachStage : INT ｜ 首破级号（1/2/3 级，4 梯度反序）
// [OUT  ] rWorstDp    : REAL ｜ 最低一级压差
// [OUT  ] rWorstGrade : REAL ｜ 最小级间梯度（负值即反序）
// [OUT  ] nBreachCount : DINT｜ 累计破坏次数
// 调用示例 / usage:
//   fbAz(bEnable := TRUE, rDp1 := rDpSterile, rDp2 := rDpFill, rDp3 := rDpBuf,
//        rMinDp := 15.0, rMinGrade := 5.0, nConfirmMs := 2000, nCycleMs := 100,
//        bReset := bAck);
//   IF fbAz.bBreach THEN bStopFilling := TRUE; END_IF
// 扫描周期 / scan:   100 ms 调用；确认时间按周期累加
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 比较，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AsepticZonePressureGuard
VAR_INPUT
    bEnable    : BOOL;
    rDp1       : REAL;
    rDp2       : REAL;
    rDp3       : REAL;
    rMinDp     : REAL := 15.0;
    rMinGrade  : REAL := 5.0;
    nConfirmMs : INT := 2000;
    nCycleMs   : INT := 100;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    bBreach      : BOOL;
    bBreachRaw   : BOOL;
    nBreachStage : INT;
    rWorstDp     : REAL;
    rWorstGrade  : REAL;
    nBreachCount : DINT;
END_VAR
VAR
    nHoldMs   : DINT;
    nStageNow : INT;
    bPrevBreach : BOOL;
    rG12 : REAL;
    rG23 : REAL;
END_VAR

bBreachRaw := FALSE;
rWorstDp := rDp3;
rWorstGrade := 0.0;

IF bReset THEN
    bBreach := FALSE;
END_IF
IF (NOT bEnable) OR (nCycleMs < 1) THEN
    nBreachStage := 0;
    nHoldMs := 0;
    RETURN;
END_IF

// 1) 每级压差下限
nStageNow := 0;
IF rDp1 < rMinDp THEN
    nStageNow := 1;
ELSIF rDp2 < rMinDp THEN
    nStageNow := 2;
ELSIF rDp3 < rMinDp THEN
    nStageNow := 3;
END_IF

// 2) 级间梯度：必须逐级递减，反序即污染倒灌通道
rG12 := rDp1 - rDp2;
rG23 := rDp2 - rDp3;
rWorstGrade := rG12;
IF rG23 < rG12 THEN
    rWorstGrade := rG23;
END_IF
IF (nStageNow = 0) AND (rWorstGrade < rMinGrade) THEN
    nStageNow := 4;
END_IF

// 3) 最差压差（用于趋势显示）
rWorstDp := rDp1;
IF rDp2 < rWorstDp THEN
    rWorstDp := rDp2;
END_IF
IF rDp3 < rWorstDp THEN
    rWorstDp := rDp3;
END_IF

// 4) 确认与锁存
IF nStageNow <> 0 THEN
    bBreachRaw := TRUE;
    nHoldMs := nHoldMs + nCycleMs;
    nBreachStage := nStageNow;
    IF nHoldMs >= nConfirmMs THEN
        bBreach := TRUE;
        IF NOT bPrevBreach THEN
            nBreachCount := nBreachCount + 1;
        END_IF
    END_IF
ELSE
    nHoldMs := 0;
    IF NOT bBreach THEN
        nBreachStage := 0;
    END_IF
END_IF

bPrevBreach := bBreach;

END_FUNCTION_BLOCK
