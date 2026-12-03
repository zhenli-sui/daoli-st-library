(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SortHeap
 * 类型 (Type)           : FC（堆排序，迭代式，无递归）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （二叉堆建堆 + 逐次摘顶下沉，Floyd sift-down；
 *                          经典堆排序定义，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；定长数组 64；下沉用 WHILE 循环实现
 * 适配范围 (Scope)      : n 较大（32~64）时的 O(n log n) 排序；ST 无递归，堆排是首选
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用
 * 端口语义 (Interface)  :
 *   返回值 TRUE=成功 / FALSE=入参非法或含非有限值（数组不改动）
 *   升序 => 建最大堆；降序 => 建最小堆（比较方向随 bAscending 翻转）
 * 设计约束 (Design)     :
 *   ① 数组下标 1..n，左子 2i、右子 2i+1 ② 无递归，栈深恒定
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION FC_DL_SortHeap : BOOL
VAR_IN_OUT
    afData : ARRAY[1..64] OF REAL;
END_VAR
VAR_INPUT
    nCount     : INT;
    bAscending : BOOL := TRUE;
END_VAR
VAR
    i        : INT;
    nHeap    : INT;                  (* 当前堆有效长度 *)
    iRoot    : INT;
    iChild   : INT;
    iSwap    : INT;
    fTmp     : REAL;
    bDown    : BOOL;                 (* 仍需下沉 *)
    bPick    : BOOL;                 (* 选中子结点是否应上浮 *)
    bOk      : BOOL;
END_VAR

FC_DL_SortHeap := FALSE;

IF (nCount < 0) OR (nCount > 64) THEN
    RETURN;
END_IF;
IF nCount <= 1 THEN
    FC_DL_SortHeap := TRUE;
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

(* ---- 建堆：从最后一个非叶结点倒序 sift-down ---- *)
FOR i := (nCount / 2) TO 1 BY -1 DO
    iRoot := i;
    bDown := TRUE;
    WHILE bDown AND ((iRoot * 2) <= nCount) DO
        iChild := iRoot * 2;
        (* 在左右子中选「更该上浮」的一个 *)
        IF (iChild + 1) <= nCount THEN
            IF bAscending THEN
                bPick := afData[iChild + 1] > afData[iChild];
            ELSE
                bPick := afData[iChild + 1] < afData[iChild];
            END_IF;
            IF bPick THEN
                iChild := iChild + 1;
            END_IF;
        END_IF;
        (* 子是否优于父 *)
        IF bAscending THEN
            bPick := afData[iChild] > afData[iRoot];
        ELSE
            bPick := afData[iChild] < afData[iRoot];
        END_IF;
        IF bPick THEN
            fTmp := afData[iRoot];
            afData[iRoot] := afData[iChild];
            afData[iChild] := fTmp;
            iRoot := iChild;
        ELSE
            bDown := FALSE;
        END_IF;
    END_WHILE;
END_FOR;

(* ---- 逐次摘顶：堆顶与末元素交换，堆长减一后对新顶下沉 ---- *)
FOR nHeap := nCount TO 2 BY -1 DO
    fTmp := afData[1];
    afData[1] := afData[nHeap];
    afData[nHeap] := fTmp;

    iRoot := 1;
    bDown := TRUE;
    WHILE bDown AND ((iRoot * 2) <= (nHeap - 1)) DO
        iChild := iRoot * 2;
        IF (iChild + 1) <= (nHeap - 1) THEN
            IF bAscending THEN
                bPick := afData[iChild + 1] > afData[iChild];
            ELSE
                bPick := afData[iChild + 1] < afData[iChild];
            END_IF;
            IF bPick THEN
                iChild := iChild + 1;
            END_IF;
        END_IF;
        IF bAscending THEN
            bPick := afData[iChild] > afData[iRoot];
        ELSE
            bPick := afData[iChild] < afData[iRoot];
        END_IF;
        IF bPick THEN
            iSwap := iRoot;          (* 复用变量名以保持单出口清晰 *)
            fTmp := afData[iRoot];
            afData[iRoot] := afData[iChild];
            afData[iChild] := fTmp;
            iRoot := iChild;
            iSwap := iSwap;          (* 无副作用，仅保持变量被引用 *)
        ELSE
            bDown := FALSE;
        END_IF;
    END_WHILE;
END_FOR;

FC_DL_SortHeap := TRUE;
END_FUNCTION
