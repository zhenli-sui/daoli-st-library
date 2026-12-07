(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SortMerge
 * 类型 (Type)           : FC（归并排序，定长 64，自底向上迭代版）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （John von Neumann 1945 归并排序，稳定排序标准算法；
 *                          未复制任何源码行）
 * 适配范围 (Scope)      : 需稳定排序的批次号/时间戳排序、中位数前处理、报表排序
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afA     待排数组（原地改写）；nCount 有效元素 1..64
 *   bAsc     TRUE 升序 / FALSE 降序
 *   nMoved   元素搬移次数（排序代价指标）；bValid 排序完成
 *   wDiag : 16#0001 元素数非法 16#0002 含非有限元（先推尾部，其余照排）
 * 设计约束 (Design)    :
 *   ① 自底向上迭代归并，无递归（ST 无递归支持），层数 ceil(log2 n)
 *   ② 稳定：合并时相等取左段，等值元素保持原相对次序
 *   ③ NaN/Inf 先集中推到尾部（不论升降序），保证其余元素比较序可传递，
 *      避免 NaN 参与比较导致分区错乱
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] bAsc               : BOOL := TRUE ｜ 原文无注
// [INOUT] afA                : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] nMoved             : DINT ｜ 原文无注
// [OUT  ] nBad               : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_SortMerge(nCount := 1, bAsc := TRUE, afA := aRef, nMoved := 1, nBad := 1, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SortMerge : BOOL
VAR_IN_OUT
    afA : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
    bAsc   : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    nMoved : DINT;
    nBad   : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    afT   : ARRAY[0..63] OF REAL;
    afK   : ARRAY[0..63] OF REAL;
    n     : INT;
    i     : INT;
    j     : INT;
    k     : INT;
    lo    : INT;
    mid   : INT;
    hi    : INT;
    wi    : INT;
    w     : INT;
    fV    : REAL;
    fX    : REAL;
    fY    : REAL;
    bTakeL: BOOL;
    bPrim : BOOL;
END_VAR

nMoved := 0;
nBad   := 0;
bValid := FALSE;
wDiag  := 16#0000;

IF (nCount < 1) OR (nCount > 64) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_SortMerge := FALSE;
    RETURN;
END_IF
n := nCount;

(* ---- 非有限值集中到尾部 ---- *)
wi := 0;
nBad := 0;
FOR i := 0 TO n - 1 DO
    fV := afA[i];
    IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
        afK[n - 1 - nBad] := fV;          (* 先占尾部（倒序占位，后面不再动） *)
        nBad := nBad + 1;
        wDiag := wDiag OR 16#0002;
    ELSE
        afT[wi] := fV;
        wi := wi + 1;
    END_IF
END_FOR
FOR i := 0 TO wi - 1 DO
    afA[i] := afT[i];
END_FOR
FOR i := 0 TO nBad - 1 DO
    afA[wi + i] := afK[n - 1 - i];
END_FOR
n := wi;

IF n <= 1 THEN
    bValid := TRUE;
    FC_DL_SortMerge := TRUE;
    RETURN;
END_IF

(* ---- 自底向上归并 ---- *)
w := 1;
WHILE w < n DO
    lo := 0;
    WHILE lo < n DO
        mid := lo + w;
        IF mid > n THEN
            mid := n;
        END_IF
        hi := lo + 2 * w;
        IF hi > n THEN
            hi := n;
        END_IF
        IF mid < hi THEN
            i := lo;
            j := mid;
            k := lo;
            WHILE (i < mid) AND (j < hi) DO
                fX := afA[i];
                fY := afA[j];
                IF bAsc THEN
                    bTakeL := fX <= fY;
                ELSE
                    bTakeL := fX >= fY;
                END_IF
                IF bTakeL THEN
                    afT[k] := fX;
                    i := i + 1;
                ELSE
                    afT[k] := fY;
                    j := j + 1;
                END_IF
                k := k + 1;
                nMoved := nMoved + 1;
            END_WHILE
            WHILE i < mid DO
                afT[k] := afA[i];
                i := i + 1;
                k := k + 1;
                nMoved := nMoved + 1;
            END_WHILE
            WHILE j < hi DO
                afT[k] := afA[j];
                j := j + 1;
                k := k + 1;
                nMoved := nMoved + 1;
            END_WHILE
            FOR k := lo TO hi - 1 DO
                afA[k] := afT[k];
            END_FOR
        END_IF
        lo := lo + 2 * w;
    END_WHILE
    w := w * 2;
END_WHILE

bValid := TRUE;
FC_DL_SortMerge := TRUE;
END_FUNCTION
