(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SortQuick
 * 类型 (Type)           : FC（快速排序 · 迭代实现）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Hoare 分区 + 显式栈消递归，见 Knuth TAOCP Vol.3 §5.2.2；
 *                          未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 定长 64 元素数组升/降序排序；适用于采样窗口、
 *                         报警优先级队列、批量配方排序
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afData 原地排序（闭区间 0..63）；iCount 有效元素数 1..64
 *   bAscending TRUE=升序 FALSE=降序；iSwaps 交换次数；iDepth 栈峰值深度
 *   bValid FALSE 表示入参非法（未改动数组）
 * 设计约束 (Design)     :
 *   ① 显式栈代替递归，避免 PLC 无深递归/无栈检查问题
 *   ② 无哨兵越界风险：枢轴取自区间内元素，内层 WHILE 必然在界内停止
 *   ③ 栈深上限 63 层并做溢出保护（超限置 bValid=FALSE 并跳出）
 *   ④ iCount < 2 视为已有序，直接返回 TRUE
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] iCount             : INT ｜ 原文无注
// [IN   ] bAscending         : BOOL := TRUE ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] iSwaps             : INT ｜ 原文无注
// [OUT  ] iDepth             : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_SortQuick(iCount := 1, bAscending := TRUE, afData := aRef, iSwaps := 1, iDepth := 1, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SortQuick : BOOL
VAR_IN_OUT
    afData     : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    iCount     : INT;
    bAscending : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    iSwaps     : INT;
    iDepth     : INT;
    bValid     : BOOL;
END_VAR
VAR
    aiLo   : ARRAY[0..63] OF INT;
    aiHi   : ARRAY[0..63] OF INT;
    iTop   : INT;
    iL     : INT;
    iH     : INT;
    i      : INT;
    j      : INT;
    fPivot : REAL;
    fTmp   : REAL;
    bRun   : BOOL;
    bOver  : BOOL;
END_VAR

iSwaps := 0;
iDepth := 0;
bValid := FALSE;
bOver  := FALSE;
bRun   := FALSE;

IF (iCount >= 1) AND (iCount <= 64) THEN
    bValid := TRUE;
    bRun   := TRUE;
END_IF

IF bRun AND (iCount >= 2) THEN
    iTop := 0;
    aiLo[0] := 0;
    aiHi[0] := iCount - 1;

    WHILE (iTop >= 0) AND NOT bOver DO
        iL := aiLo[iTop];
        iH := aiHi[iTop];
        iTop := iTop - 1;
        IF iTop + 1 > iDepth THEN
            iDepth := iTop + 1;
        END_IF

        (* 本区间分区，右半段在当前循环内继续，左半段压栈 *)
        WHILE iL < iH DO
            fPivot := afData[(iL + iH) / 2];
            i := iL;
            j := iH;

            WHILE i <= j DO
                IF bAscending THEN
                    WHILE afData[i] < fPivot DO
                        i := i + 1;
                    END_WHILE
                    WHILE afData[j] > fPivot DO
                        j := j - 1;
                    END_WHILE
                ELSE
                    WHILE afData[i] > fPivot DO
                        i := i + 1;
                    END_WHILE
                    WHILE afData[j] < fPivot DO
                        j := j - 1;
                    END_WHILE
                END_IF

                IF i <= j THEN
                    IF i <> j THEN
                        fTmp := afData[i];
                        afData[i] := afData[j];
                        afData[j] := fTmp;
                        iSwaps := iSwaps + 1;
                    END_IF
                    i := i + 1;
                    j := j - 1;
                END_IF
            END_WHILE

            IF iL < j THEN
                IF iTop < 62 THEN
                    iTop := iTop + 1;
                    aiLo[iTop] := iL;
                    aiHi[iTop] := j;
                ELSE
                    bOver := TRUE;
                    bValid := FALSE;
                END_IF
            END_IF

            iL := i;
        END_WHILE
    END_WHILE
END_IF

FC_DL_SortQuick := bValid;
END_FUNCTION
