(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YardCraneTravelOptimize
 * 类型 (Type)           : FC（港口：场桥移机顺序优化，就近端进入 + 反向标志）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 场桥（RTG/RMG）每移一次大车要几十秒，空行程是堆场能耗
 *                         与效率的主要浪费。每个作业其实有两个端口（起始贝与结束贝），
 *                         从哪一端进入决定了本段空行程：图省事一律从"起始贝"进，
 *                         会出现"从 5 贝跑到 20 贝，作业完又要回 6 贝"的折返。
 *                         本件用贪心最近邻，但在每步同时比较"进起始端"与"进结束端"
 *                         两个选项，取空行程更短者，并输出该作业是否需要反向施工
 *                         （司机需要知道先做哪一端）。8 个点内一次扫描即可，行为
 *                         可预测、可解释，不必上 TSP 枚举。
 *                         与既有循环时间估算件的差异点：本件只做**排序与进出端选择**，
 *                         不估时间、不含箱量假设，也不替代防摇控制。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据最近邻（nearest neighbour）
 *                         启发式与场桥"就近端进入、另一端退出"减少空行程的作业
 *                         惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 贝位为 INT（已归一化到统一基准，允许负值但必须同基准）。
 *                         aFromBay/aToBay 成对描述一个作业的两端（同一贝则相等）。
 *                         输出 nOrder 为作业下标序列（0 基）；bReversed[i]=TRUE
 *                         表示该作业应从 aToBay 进入、向 aFromBay 方向作业。
 *                         rTotalTravel 单位＝贝位数（绝对空行程之和，不含作业内跨度）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aFromBay : ARRAY[0..7] OF INT ｜ 各作业起始贝位
// [IN   ] aToBay   : ARRAY[0..7] OF INT ｜ 各作业结束贝位
// [IN   ] nJobs    : INT   ｜ 作业数 1~8
// [IN   ] nStartBay: INT   ｜ 场桥当前贝位
// [IN   ] bAllowRev: BOOL  ｜ 是否允许反向施工（部分工艺不允许掉头）
// [OUT  ] nOrder   : ARRAY[0..7] OF INT   ｜ 访问顺序（作业下标）
// [OUT  ] bReversed: ARRAY[0..7] OF BOOL  ｜ 按顺序，各作业是否反向
// [OUT  ] rTotalTravel : REAL ｜ 空行程合计（贝位）
// [OUT  ] nRevCount: INT   ｜ 反向作业数（掉头次数参考）
// [OUT  ] bValid   : BOOL  ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_YardCraneTravelOptimize(aFromBay := aJobFrom,
//     aToBay := aJobTo, nJobs := 6, nStartBay := nCraneBay, bAllowRev := TRUE,
//     nOrder => aSeq, bReversed => aRev, rTotalTravel => rDist,
//     nRevCount => nRev, bValid => bOk);
//   FOR k := 0 TO 5 DO 按 aSeq[k] 派工，aRev[k] 决定先做哪一端 END_FOR
// 扫描周期 / scan:   纯函数；派工前算一次即可，最坏 8×8 次整数比较
// 运行环境 / env:   IEC 61131-3 标准 ST；ABS/MIN 用整数运算即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_YardCraneTravelOptimize : INT
VAR_INPUT
    aFromBay  : ARRAY[0..7] OF INT;
    aToBay    : ARRAY[0..7] OF INT;
    nJobs     : INT;
    nStartBay : INT;
    bAllowRev : BOOL;
END_VAR
VAR_OUTPUT
    nOrder       : ARRAY[0..7] OF INT;
    bReversed    : ARRAY[0..7] OF BOOL;
    rTotalTravel : REAL;
    nRevCount    : INT;
    bValid       : BOOL;
END_VAR
VAR
    aUsed   : ARRAY[0..7] OF BOOL;
    i       : INT;
    k       : INT;
    nCur    : INT;
    nPick   : INT;
    nBest   : INT;
    dF      : INT;
    dT      : INT;
    dBest   : INT;
    bRevSel : BOOL;
    bRevTmp : BOOL;
    nTravel : INT;
END_VAR

FC_DL_YardCraneTravelOptimize := 0;
rTotalTravel := 0.0;
nRevCount := 0;
bValid := FALSE;
FOR i := 0 TO 7 DO
    aUsed[i] := FALSE;
    nOrder[i] := -1;
    bReversed[i] := FALSE;
END_FOR

IF (nJobs < 1) OR (nJobs > 8) THEN
    FC_DL_YardCraneTravelOptimize := 1;
    RETURN;
END_IF

nCur := nStartBay;
nTravel := 0;

FOR k := 0 TO nJobs - 1 DO
    nPick := -1;
    dBest := 0;
    bRevSel := FALSE;

    FOR i := 0 TO nJobs - 1 DO
        IF NOT aUsed[i] THEN
            dF := ABS(aFromBay[i] - nCur);      (* 从起始端进入的空行程 *)
            dT := ABS(aToBay[i] - nCur);        (* 从结束端进入的空行程 *)

            (* 1) 先在两个进入端之间取短者；不允许反向时强制从起始端进 *)
            IF bAllowRev THEN
                IF dT < dF THEN
                    bRevTmp := TRUE;
                ELSE
                    bRevTmp := FALSE;
                END_IF
            ELSE
                bRevTmp := FALSE;
            END_IF

            IF bRevTmp THEN
                dF := dT;
            END_IF

            (* 2) 与当前最优比较 *)
            IF (nPick < 0) OR (dF < dBest) THEN
                nPick := i;
                dBest := dF;
                bRevSel := bRevTmp;
            END_IF
        END_IF
    END_FOR

    IF nPick < 0 THEN
        (* 理论不可达（剩余作业一定存在），防御性退出 *)
        FC_DL_YardCraneTravelOptimize := 2;
        bValid := FALSE;
        RETURN;
    END_IF

    nOrder[k] := nPick;
    bReversed[k] := bRevSel;
    aUsed[nPick] := TRUE;
    nTravel := nTravel + dBest;

    (* 3) 出口在另一端：反向作业从起始端出，正常作业从结束端出 *)
    IF bRevSel THEN
        nCur := aFromBay[nPick];
        nRevCount := nRevCount + 1;
    ELSE
        nCur := aToBay[nPick];
    END_IF
END_FOR

rTotalTravel := INT_TO_REAL(nTravel);
bValid := TRUE;

END_FUNCTION
