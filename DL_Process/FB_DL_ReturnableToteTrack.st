(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ReturnableToteTrack
 * 类型 (Type)           : FB（进出计数 + 在途平衡）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 可循环周转箱（料箱/托盘箱）台账平衡：进场加、出场减，输出在库数
 *                         与在途缺口，并给出周转率与呆滞判定。周转箱的价值不在单价，而在
 *                         「丢了就不够用」——账面对不上时，现场通常靠再买一批解决，一个
 *                         月后继续丢。必须在系统里能做到「差多少、差在哪个环节」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据可循环包装器具（returnable container）
 *                         的收发货台账平衡与周转率定义（周转次数 = 出库量 / 平均在库量），
 *                         GB/T 18354 物流术语；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；整数计数。
 * 接口约定 (Contract)   : bIn/bOut 上升沿计一次；nQtyPerEvent 为单事件件数（默认 1）；
 *                         在库数为负时钳到 0 并置 bNegative（说明出场记录多于进场，
 *                         属录入错误或漏登记，必须人工核）；bStagnant 在连续
 *                         nStagnantScans 次无进出后置位，提示呆滞箱占用场地。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn            : BOOL ｜ 使能
// [IN   ] bIn            : BOOL ｜ 进场（回收）脉冲
// [IN   ] bOut           : BOOL ｜ 出场（发运）脉冲
// [IN   ] nQtyPerEvent   : INT ｜ 单事件件数（如整托 20 只）
// [IN   ] nStagnantScans : INT ｜ 呆滞判定周期数（如 864000 = 24 h@100 ms）
// [IN   ] bClear         : BOOL ｜ 清零台账（盘点后重新建账）
// [OUT  ] nInStock       : DINT ｜ 当前在库数
// [OUT  ] nInTotal       : DINT ｜ 累计进场
// [OUT  ] nOutTotal      : DINT ｜ 累计出场
// [OUT  ] rTurnRatio     : REAL ｜ 周转比（出场/在库，>0 有效）
// [OUT  ] bNegative      : BOOL ｜ 台账为负（数据异常）
// [OUT  ] bStagnant      : BOOL ｜ 长期无进出
// 调用示例 / usage: fbTote(bEn := TRUE, bIn := bReturnPulse, bOut := bShipPulse,
//   nQtyPerEvent := 20, nStagnantScans := 864000, bClear := bStocktake);
//   IF fbTote.bNegative THEN bDataCheck := TRUE; END_IF
// 扫描周期 / scan:  每周期调用；呆滞判定按调用次数计，任务周期变更需重算阈值
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ReturnableToteTrack
VAR_INPUT
    bEn            : BOOL;
    bIn            : BOOL;
    bOut           : BOOL;
    nQtyPerEvent   : INT;
    nStagnantScans : INT;
    bClear         : BOOL;
END_VAR
VAR_OUTPUT
    nInStock   : DINT;
    nInTotal   : DINT;
    nOutTotal  : DINT;
    rTurnRatio : REAL;
    bNegative  : BOOL;
    bStagnant  : BOOL;
END_VAR
VAR
    bPrevIn  : BOOL;
    bPrevOut : BOOL;
    bFirst   : BOOL;
    nQty     : DINT;
    nIdle    : DINT;
END_VAR

rTurnRatio := 0.0;
bNegative := FALSE;
bStagnant := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevIn := bIn;
    bPrevOut := bOut;
    nIdle := 0;
END_IF;

IF bClear THEN
    nInStock := 0;
    nInTotal := 0;
    nOutTotal := 0;
    nIdle := 0;
END_IF;

nQty := INT_TO_DINT(nQtyPerEvent);
IF nQty < 1 THEN
    nQty := 1;
END_IF;

IF bIn AND NOT bPrevIn THEN
    nInTotal := nInTotal + nQty;
    nInStock := nInStock + nQty;
    nIdle := 0;
END_IF;

IF bOut AND NOT bPrevOut THEN
    nOutTotal := nOutTotal + nQty;
    nInStock := nInStock - nQty;
    nIdle := 0;
END_IF;

bPrevIn := bIn;
bPrevOut := bOut;

IF nInStock < 0 THEN
    nInStock := 0;
    bNegative := TRUE;                             (* 出场多于进场：必是漏登记 *)
END_IF;

nIdle := nIdle + 1;
IF (nStagnantScans > 0) AND (nIdle >= INT_TO_DINT(nStagnantScans)) THEN
    bStagnant := TRUE;
END_IF;

IF nInStock > 0 THEN
    rTurnRatio := DINT_TO_REAL(nOutTotal) / DINT_TO_REAL(nInStock);
END_IF;

END_FUNCTION_BLOCK
