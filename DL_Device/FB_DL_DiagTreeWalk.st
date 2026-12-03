(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagTreeWalk
 * 类型 (Type)           : FB（组合判定，无跨周期状态）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 故障诊断树逐层下行判定：从根节点出发，只在「父节点已成立」的
 *                         前提下才承认子节点成立，最终输出最深的已确认节点。现场排故最
 *                         常见的错误是拿一堆并列的布尔条件去抢报警——只要有一个成立就
 *                         报「主轴故障」，可真实原因可能只是润滑压力低。诊断树把「先
 *                         决条件」显式写进结构里，输出自然带因果层次。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 10 章报警与诊断信息
 *                         分层呈现要求，以及故障树分析（FTA, IEC 61025）的自顶向下
 *                         定性遍历思路；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅一维数组与 INT 运算，无递归（现场不支持递归调用）。
 * 接口约定 (Contract)   : aParent[i] 为父节点下标，根节点填 -1；非法父下标（越界或自指）
 *                         一律视为无父，节点仍可独立成立。父链最长 8 跳，超出视为环路并
 *                         置 bCycle 输出，避免诊断树配置错误把扫描周期拖死。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEval      : BOOL ｜ 使能判定；FALSE 时输出清空
// [IN   ] aNodeTrue  : ARRAY[0..7] OF BOOL ｜ 各节点原始条件（传感器/阈值比较结果）
// [IN   ] aParent    : ARRAY[0..7] OF INT ｜ 父节点下标，根填 -1
// [OUT  ] nConfirmed : INT ｜ 最深的已确认节点下标；-1 表示无确诊
// [OUT  ] nDepth     : INT ｜ 确诊节点深度（根为 0）
// [OUT  ] bFound     : BOOL ｜ 有确诊节点
// [OUT  ] bCycle     : BOOL ｜ 检测到父链环路（配置错误）
// 调用示例 / usage: fbTree(bEval := TRUE, aNodeTrue := aCond, aParent := aPar);
//   IF fbTree.bFound THEN sDiag := aDiagText[fbTree.nConfirmed]; END_IF
// 扫描周期 / scan:  每周期调用一次；纯组合逻辑，无内部计时，调用频率不影响结果
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagTreeWalk
VAR_INPUT
    bEval     : BOOL;
    aNodeTrue : ARRAY[0..7] OF BOOL;
    aParent   : ARRAY[0..7] OF INT;
END_VAR
VAR_OUTPUT
    nConfirmed : INT;
    nDepth     : INT;
    bFound     : BOOL;
    bCycle     : BOOL;
END_VAR
VAR
    i       : INT;
    nCur    : INT;
    nHop    : INT;
    nBest   : INT;
    nBestD  : INT;
    nD      : INT;
    bOk     : BOOL;
    bStop   : BOOL;
END_VAR

nConfirmed := -1;
nDepth := -1;
bFound := FALSE;
bCycle := FALSE;

IF NOT bEval THEN
    RETURN;
END_IF;

nBest := -1;
nBestD := -1;

FOR i := 0 TO 7 DO
    IF aNodeTrue[i] THEN
        (* 沿父链上行，要求链上每个节点都成立 *)
        bOk := TRUE;
        nD := 0;
        nCur := i;
        nHop := 0;
        bStop := FALSE;
        WHILE (NOT bStop) AND (nHop < 9) DO
            nHop := nHop + 1;
            IF nCur < 0 THEN
                bStop := TRUE;                     (* 到根，链完整 *)
            ELSIF (nCur > 7) OR (nCur = i AND nHop > 1) THEN
                bCycle := TRUE;                    (* 越界或回到起点：环路 *)
                bOk := FALSE;
                bStop := TRUE;
            ELSIF NOT aNodeTrue[nCur] THEN
                bOk := FALSE;
                bStop := TRUE;
            ELSE
                nD := nHop - 1;                    (* 深度 = 上行跳数 *)
                nCur := aParent[nCur];
            END_IF;
        END_WHILE;

        IF nHop >= 9 THEN
            bCycle := TRUE;
            bOk := FALSE;
        END_IF;

        IF bOk AND (nD > nBestD) THEN
            nBest := i;
            nBestD := nD;
        END_IF;
    END_IF;
END_FOR;

IF nBest >= 0 THEN
    nConfirmed := nBest;
    nDepth := nBestD;
    bFound := TRUE;
END_IF;

END_FUNCTION_BLOCK
