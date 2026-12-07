(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SortBubble
 * 类型 (Type)           : FC（冒泡排序，带提前收敛标志）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （冒泡排序 + swapped 提前退出优化，经典排序算法定义，
 *                          未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；定长数组 64
 * 适配范围 (Scope)      : 教学/校验基准、极小数组（n≤16）、与插入排序互做交叉验证
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用
 * 端口语义 (Interface)  :
 *   返回值 TRUE=成功 / FALSE=入参非法或含非有限值（数组不改动）
 *   nSwaps 输出实际交换次数（0 表示原本有序，可用于快速判定有序性）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] bAscending         : BOOL := TRUE ｜ 原文无注
// [INOUT] afData             : ARRAY[1..64] OF REAL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_SortBubble(nCount := 1, bAscending := TRUE, afData := aRef);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SortBubble : BOOL
VAR_IN_OUT
    afData : ARRAY[1..64] OF REAL;
END_VAR
VAR_INPUT
    nCount     : INT;
    bAscending : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    nSwaps : INT;                    (* 交换次数 *)
END_VAR
VAR
    i      : INT;
    j      : INT;
    nLimit : INT;
    fTmp   : REAL;
    bSwapped : BOOL;
    bNeed    : BOOL;
    bOk      : BOOL;
END_VAR

FC_DL_SortBubble := FALSE;
nSwaps := 0;

IF (nCount < 0) OR (nCount > 64) THEN
    RETURN;
END_IF;
IF nCount <= 1 THEN
    FC_DL_SortBubble := TRUE;
    RETURN;
END_IF;

bOk := TRUE;
FOR i := 1 TO nCount DO
    IF (afData[i] <> afData[i]) OR ((afData[i] - afData[i]) <> 0.0) THEN
        bOk := FALSE;
    END_IF;
END_FOR;
IF NOT bOk THEN
    RETURN;
END_IF;

nLimit := nCount;
REPEAT
    bSwapped := FALSE;
    FOR j := 1 TO (nLimit - 1) DO
        IF bAscending THEN
            bNeed := afData[j] > afData[j + 1];
        ELSE
            bNeed := afData[j] < afData[j + 1];
        END_IF;
        IF bNeed THEN
            fTmp := afData[j];
            afData[j] := afData[j + 1];
            afData[j + 1] := fTmp;
            bSwapped := TRUE;
            nSwaps := nSwaps + 1;
        END_IF;
    END_FOR;
    nLimit := nLimit - 1;            (* 末端已就位，下一趟少比一次 *)
UNTIL (NOT bSwapped) OR (nLimit <= 1)
END_REPEAT;

FC_DL_SortBubble := TRUE;
END_FUNCTION
