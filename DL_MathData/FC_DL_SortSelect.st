(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SortSelect
 * 类型 (Type)           : FC（选择排序 · 定长数组 · 升降序可选）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （selection sort：每轮选出剩余区最小/最大元置于区首，
 *                          算法教科书标准描述，未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含
 * 适配范围 (Scope)      : 中小批量测量值排序（≤64 点）、中位值/分位数前置、
 *                         报警优先级排队
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 直接可用
 * 端口语义 (Interface)  :
 *   afData 待排数组（原地排序）；nCount 有效元素数 0..64
 *   bDescending TRUE=降序
 *   nSwaps 实际交换次数（可观测排序代价）；bValid 数组无 NaN
 *   wDiag : 16#0001 nCount 越界 16#0002 含 NaN（该元被移到末尾并排除出有效区）
 * 设计约束 (Design)     :
 *   ① 交换次数恒 ≤ n-1，比冒泡的 O(n²) 写次数更适合掉电保存场景
 *   ② NaN 不参与比较：先扫一遍把 NaN 推到尾部并缩减有效区，保证比较序传递
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] bDescending        : BOOL ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] nSwaps             : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_SortSelect(nCount := 1, bDescending := TRUE, afData := aRef, nSwaps := 1, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SortSelect : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount      : INT;
    bDescending : BOOL;
END_VAR
VAR_OUTPUT
    nSwaps : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i     : INT;
    j     : INT;
    k     : INT;
    n     : INT;
    iBest : INT;
    fTmp  : REAL;
    fCur  : REAL;
    fBest : REAL;
    bPend : BOOL;
END_VAR

nSwaps := 0;
bValid := FALSE;
wDiag  := 16#0000;

IF (nCount < 0) OR (nCount > 64) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_SortSelect := FALSE;
    RETURN;
END_IF
n := nCount;
IF n < 2 THEN
    bValid := TRUE;
    FC_DL_SortSelect := TRUE;
    RETURN;
END_IF

(* NaN 清理：逐轮把首个 NaN 与有效区末元交换，有效区收缩 *)
bPend := TRUE;
k := n - 1;
WHILE bPend AND (k >= 0) DO
    bPend := FALSE;
    FOR i := 0 TO k DO
        fCur := afData[i];
        IF fCur <> fCur THEN
            fTmp := afData[i];
            afData[i] := afData[k];
            afData[k] := fTmp;
            wDiag := wDiag OR 16#0002;
            k := k - 1;
            bPend := TRUE;
            EXIT;
        END_IF
    END_FOR
END_WHILE
n := k + 1;

FOR i := 0 TO n - 2 DO
    iBest := i;
    fBest := afData[i];
    FOR j := i + 1 TO n - 1 DO
        fCur := afData[j];
        IF bDescending THEN
            IF fCur > fBest THEN
                fBest := fCur;
                iBest := j;
            END_IF
        ELSE
            IF fCur < fBest THEN
                fBest := fCur;
                iBest := j;
            END_IF
        END_IF
    END_FOR
    IF iBest <> i THEN
        fTmp := afData[i];
        afData[i] := afData[iBest];
        afData[iBest] := fTmp;
        nSwaps := nSwaps + 1;
    END_IF
END_FOR

bValid := TRUE;
FC_DL_SortSelect := TRUE;
END_FUNCTION
