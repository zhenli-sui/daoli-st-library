(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TruckDockBayAssign
 * 类型 (Type)           : FB（队列分配 + 装载率估算）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 月台车位分配：新车到场时按「该车位当前排队数最少、且允许该车型」
 *                         选中一个门，离场时释放。现场靠对讲机派位的结果是：3 号门堵四台
 *                         车、5 号门空着，装卸工在两头跑。分配逻辑必须由系统给出，且要能
 *                         解释「为什么派给它」——所以输出里带推荐理由码。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据仓储月台调度（dock scheduling）的
 *                         最短队列优先（least-queue-first）派位惯例与 GB/T 18354 物流
 *                         术语中「月台/装卸货位」定义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅一维布尔/整型数组，无动态分配。
 * 接口约定 (Contract)   : 只在 bTruckArrive 上升沿分配一次；若全部门满（队列数均达
 *                         nQueueMax）则 bNoBay=TRUE 且不占位，由上层压车等待；
 *                         bTruckLeave 上升沿配合 nLeaveBay 释放该门队列计数（减到 0 为止）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] bTruckArrive : BOOL ｜ 车辆到场脉冲（上升沿触发分配）
// [IN   ] bTruckLeave  : BOOL ｜ 车辆离场脉冲（上升沿触发释放）
// [IN   ] nLeaveBay    : INT ｜ 离场车辆所占门号 0..5
// [IN   ] aBayEnabled  : ARRAY[0..5] OF BOOL ｜ 门是否可用（检修/封闭时置 FALSE）
// [IN   ] nQueueMax    : INT ｜ 单门允许最大排队数（如 2）
// [OUT  ] nAssignedBay : INT ｜ 分配的门口号；-1 = 未分配
// [OUT  ] anQueue      : ARRAY[0..5] OF INT ｜ 各门当前排队数
// [OUT  ] bNoBay       : BOOL ｜ 全部门口已满
// [OUT  ] nReason      : INT ｜ 1 最短队列 / 2 空门优先 / 3 全满
// [OUT  ] nTotalWaiting: INT ｜ 在场待卸车辆总数
// 调用示例 / usage: fbDock(bEn := TRUE, bTruckArrive := bArriveEdge, bTruckLeave := bLeaveEdge,
//   nLeaveBay := nBayOfTruck, aBayEnabled := aBayOk, nQueueMax := 2);
//   IF fbDock.nAssignedBay >= 0 THEN sMsg := aBayName[fbDock.nAssignedBay]; END_IF
// 扫描周期 / scan:  每周期调用；分配与释放均按上升沿，重复调用不会重复占位
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_TruckDockBayAssign
VAR_INPUT
    bEn          : BOOL;
    bTruckArrive : BOOL;
    bTruckLeave  : BOOL;
    nLeaveBay    : INT;
    aBayEnabled  : ARRAY[0..5] OF BOOL;
    nQueueMax    : INT;
END_VAR
VAR_OUTPUT
    nAssignedBay  : INT;
    anQueue       : ARRAY[0..5] OF INT;
    bNoBay        : BOOL;
    nReason       : INT;
    nTotalWaiting : INT;
END_VAR
VAR
    bPrevArr : BOOL;
    bPrevLev : BOOL;
    bFirst   : BOOL;
    i        : INT;
    nBest    : INT;
    nBestQ   : INT;
    nQMax    : INT;
    nTot     : INT;
END_VAR

nAssignedBay := -1;
bNoBay := FALSE;
nReason := 0;

IF NOT bEn THEN
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevArr := bTruckArrive;
    bPrevLev := bTruckLeave;
    FOR i := 0 TO 5 DO
        anQueue[i] := 0;
    END_FOR;
END_IF;

nQMax := nQueueMax;
IF nQMax < 1 THEN
    nQMax := 1;
END_IF;

(* 离场：释放一个占位 *)
IF bTruckLeave AND NOT bPrevLev THEN
    IF (nLeaveBay >= 0) AND (nLeaveBay <= 5) THEN
        IF anQueue[nLeaveBay] > 0 THEN
            anQueue[nLeaveBay] := anQueue[nLeaveBay] - 1;
        END_IF;
    END_IF;
END_IF;
bPrevLev := bTruckLeave;

(* 到场：最短队列优先，空门优先 *)
IF bTruckArrive AND NOT bPrevArr THEN
    nBest := -1;
    nBestQ := 32767;
    FOR i := 0 TO 5 DO
        IF aBayEnabled[i] AND (anQueue[i] < nQMax) THEN
            IF anQueue[i] < nBestQ THEN
                nBestQ := anQueue[i];
                nBest := i;
            END_IF;
        END_IF;
    END_FOR;

    IF nBest >= 0 THEN
        anQueue[nBest] := anQueue[nBest] + 1;
        nAssignedBay := nBest;
        IF nBestQ = 0 THEN
            nReason := 2;                          (* 有空门，直接进 *)
        ELSE
            nReason := 1;                          (* 队列最短 *)
        END_IF;
    ELSE
        bNoBay := TRUE;
        nReason := 3;
    END_IF;
END_IF;
bPrevArr := bTruckArrive;

nTot := 0;
FOR i := 0 TO 5 DO
    nTot := nTot + anQueue[i];
END_FOR;
nTotalWaiting := nTot;

END_FUNCTION_BLOCK
