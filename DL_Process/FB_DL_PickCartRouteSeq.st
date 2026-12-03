(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PickCartRouteSeq
 * 类型 (Type)           : FB（蛇形巷道顺序发生器）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 拣货小车/拣货员的蛇形（S 形）巷道顺序：从入口进、走完一条巷道到
 *                         头、横移到相邻巷道反向走回，避免「跳巷道」式的重复往返。手推车
 *                         拣货占总拣货工时的大头，顺序差一档就是 20% 的行走距离差；这条
 *                         规则必须由系统算，靠老员工记不住 30 个巷道。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据仓储拣货路径优化的 S 形（serpentine）
 *                         走行策略与 GB/T 18354 拣选作业定义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；整数运算。
 * 接口约定 (Contract)   : nAisleCount ≥1；bNext 上升沿推进一个巷道；到末端后自动反向，
 *                         并置 bEndReached 一个周期；bReset 回到入口侧首个巷道。
 *                         nDirection=1 正向（巷道号递增），-1 反向。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] bNext       : BOOL ｜ 完成当前巷道，请求下一巷道（上升沿）
// [IN   ] bReset      : BOOL ｜ 回到起点（上升沿）
// [IN   ] nAisleCount : INT ｜ 巷道总数（如 12）
// [IN   ] nStartAisle : INT ｜ 起始巷道号 0..n-1
// [OUT  ] nCurAisle   : INT ｜ 当前巷道号
// [OUT  ] nDirection  : INT ｜ 1 递增 / -1 递减
// [OUT  ] bEndReached : BOOL ｜ 已到末端（下一周期将反向）
// [OUT  ] nVisited    : INT ｜ 本轮已访问巷道数
// [OUT  ] rProgress   : REAL ｜ 本轮进度 0~1
// 调用示例 / usage: fbRt(bEn := TRUE, bNext := bAisleDone, bReset := bNewTote,
//   nAisleCount := 12, nStartAisle := 0); nGo := fbRt.nCurAisle;
// 扫描周期 / scan:  每周期调用；推进由 bNext 上升沿驱动，与扫描周期无关
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PickCartRouteSeq
VAR_INPUT
    bEn         : BOOL;
    bNext       : BOOL;
    bReset      : BOOL;
    nAisleCount : INT;
    nStartAisle : INT;
END_VAR
VAR_OUTPUT
    nCurAisle   : INT;
    nDirection  : INT;
    bEndReached : BOOL;
    nVisited    : INT;
    rProgress   : REAL;
END_VAR
VAR
    nCnt    : INT;
    bPrevNx : BOOL;
    bPrevRs : BOOL;
    bFirst  : BOOL;
    nStart  : INT;
END_VAR

bEndReached := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

nCnt := nAisleCount;
IF nCnt < 1 THEN
    nCnt := 1;
END_IF;
nStart := nStartAisle;
IF nStart < 0 THEN
    nStart := 0;
END_IF;
IF nStart >= nCnt THEN
    nStart := nCnt - 1;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    nCurAisle := nStart;
    nDirection := 1;
    nVisited := 1;
    bPrevNx := bNext;
    bPrevRs := bReset;
END_IF;

IF bReset AND NOT bPrevRs THEN
    nCurAisle := nStart;
    nDirection := 1;
    nVisited := 1;
END_IF;
bPrevRs := bReset;

IF bNext AND NOT bPrevNx THEN
    IF nDirection > 0 THEN
        IF nCurAisle >= (nCnt - 1) THEN
            nDirection := -1;                      (* 到头，掉头 *)
            bEndReached := TRUE;
        ELSE
            nCurAisle := nCurAisle + 1;
            nVisited := nVisited + 1;
        END_IF;
    ELSE
        IF nCurAisle <= 0 THEN
            nDirection := 1;
            bEndReached := TRUE;
        ELSE
            nCurAisle := nCurAisle - 1;
            nVisited := nVisited + 1;
        END_IF;
    END_IF;
END_IF;
bPrevNx := bNext;

IF nVisited > nCnt THEN
    rProgress := 1.0;
ELSE
    rProgress := INT_TO_REAL(nVisited) / INT_TO_REAL(nCnt);
END_IF;

END_FUNCTION_BLOCK
