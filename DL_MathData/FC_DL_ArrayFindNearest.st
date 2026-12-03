(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArrayFindNearest
 * 类型 (Type)           : FC（最近值查找：无序线性扫描 / 有序二分加速）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （nearest-neighbour search 定长数组版本，二分定位
 *                          为经典 lower_bound 变体；未复制任何源码行）
 * 适配范围 (Scope)      : 查表取最近档位（工艺参数表）、断点续跑定位、编码器就近齿位
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afA      数据数组（只读）；nCount 1..256
 *   fKey     目标值；bSorted 为 TRUE 时按升序二分，FALSE 时全扫
 *   nIdx     命中的下标（未命中返回 -1）；fVal 该下标的值；fDev 偏差 fVal-fKey
 *   bTieLow  TRUE 等距时取较小下标，FALSE 取较大下标
 *   wDiag : 16#0001 元素数非法 16#0002 含非有限元（跳过） 16#0004 无有效元素
 * 设计约束 (Design)    :
 *   ① 二分仅在调用方保证升序时使用（不做排序校验，避免每周期 O(n log n)）
 *   ② 等距平局按 bTieLow 确定性取向，避免相邻周期在两点间跳变
 *   ③ 偏差比较用 LREAL，且以「严格小于」更新，保证首个命中优先
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] fKey               : REAL ｜ 原文无注
// [IN   ] bSorted            : BOOL := FALSE ｜ 原文无注
// [IN   ] bTieLow            : BOOL := TRUE ｜ 原文无注
// [INOUT] afA                : ARRAY[0..255] OF REAL ｜ 原文无注
// [OUT  ] nIdx               : INT ｜ 原文无注
// [OUT  ] fVal               : REAL ｜ 原文无注
// [OUT  ] fDev               : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ArrayFindNearest(nCount := 1, fKey := 1.0, bSorted := TRUE, bTieLow := TRUE, afA := aRef, nIdx := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ArrayFindNearest : BOOL
VAR_IN_OUT
    afA : ARRAY[0..255] OF REAL;
END_VAR
VAR_INPUT
    nCount  : INT;
    fKey    : REAL;
    bSorted : BOOL := FALSE;
    bTieLow : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    nIdx  : INT;
    fVal  : REAL;
    fDev  : REAL;
    bValid: BOOL;
    wDiag : WORD;
END_VAR
VAR
    i     : INT;
    lo    : INT;
    hi    : INT;
    mid   : INT;
    n     : INT;
    lrKey : LREAL;
    lrBest: LREAL;
    lrD   : LREAL;
    lrA   : LREAL;
    lrB   : LREAL;
    fV    : REAL;
    bFnd  : BOOL;
END_VAR

nIdx   := -1;
fVal   := 0.0;
fDev   := 0.0;
bValid := FALSE;
wDiag  := 16#0000;

IF (nCount < 1) OR (nCount > 256) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_ArrayFindNearest := FALSE;
    RETURN;
END_IF
n := nCount;

IF (fKey <> fKey) OR (fKey > 1.0E30) OR (fKey < -1.0E30) THEN
    wDiag := wDiag OR 16#0004;
    FC_DL_ArrayFindNearest := FALSE;
    RETURN;
END_IF
lrKey := REAL_TO_LREAL(fKey);

IF bSorted THEN
    lo := 0;
    hi := n - 1;
    WHILE hi - lo > 1 DO
        mid := (lo + hi) / 2;
        fV := afA[mid];
        IF (fV <> fV) THEN
            wDiag := wDiag OR 16#0002;
            lo := mid;                      (* 非有限元无法比较，向右收缩 *)
        ELSIF REAL_TO_LREAL(fV) <= lrKey THEN
            lo := mid;
        ELSE
            hi := mid;
        END_IF
    END_WHILE
    IF lo < 0 THEN
        lo := 0;
    END_IF
    IF hi > n - 1 THEN
        hi := n - 1;
    END_IF
    lrA := REAL_TO_LREAL(afA[lo]);
    lrB := REAL_TO_LREAL(afA[hi]);
    IF (lrA <> lrA) OR (ABS(lrA) > 1.0E30) THEN
        nIdx := hi;
        fVal := afA[hi];
    ELSIF (lrB <> lrB) OR (ABS(lrB) > 1.0E30) THEN
        nIdx := lo;
        fVal := afA[lo];
    ELSIF ABS(lrKey - lrA) < ABS(lrKey - lrB) THEN
        nIdx := lo;
        fVal := afA[lo];
    ELSIF ABS(lrKey - lrB) < ABS(lrKey - lrA) THEN
        nIdx := hi;
        fVal := afA[hi];
    ELSE
        IF bTieLow THEN
            nIdx := lo;
            fVal := afA[lo];
        ELSE
            nIdx := hi;
            fVal := afA[hi];
        END_IF
    END_IF
    fDev := fVal - fKey;
    bValid := TRUE;
    FC_DL_ArrayFindNearest := TRUE;
    RETURN;
END_IF

(* ---- 无序全扫 ---- *)
lrBest := 0.0;
bFnd   := FALSE;
FOR i := 0 TO n - 1 DO
    fV := afA[i];
    IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
    ELSE
        lrD := ABS(REAL_TO_LREAL(fV) - lrKey);
        IF (NOT bFnd) OR (lrD < lrBest) THEN
            lrBest := lrD;
            nIdx := i;
            fVal := fV;
            bFnd := TRUE;
        ELSIF (lrD = lrBest) AND (NOT bTieLow) THEN
            nIdx := i;
            fVal := fV;
        END_IF
    END_IF
END_FOR

IF NOT bFnd THEN
    wDiag := wDiag OR 16#0004;
    FC_DL_ArrayFindNearest := FALSE;
    RETURN;
END_IF

fDev := fVal - fKey;
bValid := TRUE;
FC_DL_ArrayFindNearest := TRUE;
END_FUNCTION
