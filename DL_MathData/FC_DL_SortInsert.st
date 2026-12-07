(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SortInsert
 * 类型 (Type)           : FC（插入排序）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （插入排序：将第 i 个元素前插到已排序前缀中，
 *                          经典排序算法定义，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；定长数组 64（不依赖动态内存）
 * 适配范围 (Scope)      : ≤64 元素的工艺曲线点、故障码表、抽样窗口排序
 *                         小数组且基本有序时优于快排（ST 环境无递归，插入排序最稳）
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用（无平台依赖）
 * 端口语义 (Interface)  :
 *   返回值 TRUE=排序完成 / FALSE=入参非法（点数越界或含 NaN/Inf），此时数组不改动
 *   bAscending: TRUE 升序 / FALSE 降序；稳定性：相等元素保持原相对次序
 * 设计约束 (Design)     :
 *   ① 先全量校验再交换，避免「排一半发现坏数据」把数组弄成半序
 *   ② 复杂度 O(n^2)，n>64 请改用 SortHeap
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION FC_DL_SortInsert : BOOL
VAR_IN_OUT
    afData : ARRAY[1..64] OF REAL;   (* 待排序数组（原地排序）*)
END_VAR
VAR_INPUT
    nCount     : INT;                (* 有效点数 0..64 *)
    bAscending : BOOL := TRUE;
END_VAR
VAR
    i      : INT;
    j      : INT;
    fKey   : REAL;
    bOk    : BOOL;
END_VAR

FC_DL_SortInsert := FALSE;

(* ---- 入参闸：点数区间 ---- *)
IF (nCount < 0) OR (nCount > 64) THEN
    RETURN;
END_IF;
IF nCount <= 1 THEN
    FC_DL_SortInsert := TRUE;        (* 0/1 元素天然有序 *)
    RETURN;
END_IF;

(* ---- 全量有限性校验：坏数据一律不排序，避免半序数组 ---- *)
bOk := TRUE;
FOR i := 1 TO nCount DO
    IF (afData[i] <> afData[i]) OR ((afData[i] - afData[i]) <> 0.0) THEN
        bOk := FALSE;
    END_IF;
END_FOR;
IF NOT bOk THEN
    RETURN;
END_IF;

(* ---- 插入排序 ---- *)
FOR i := 2 TO nCount DO
    fKey := afData[i];
    j := i - 1;
    IF bAscending THEN
        WHILE (j >= 1) AND (afData[j] > fKey) DO
            afData[j + 1] := afData[j];
            j := j - 1;
        END_WHILE;
    ELSE
        WHILE (j >= 1) AND (afData[j] < fKey) DO
            afData[j + 1] := afData[j];
            j := j - 1;
        END_WHILE;
    END_IF;
    afData[j + 1] := fKey;
END_FOR;

FC_DL_SortInsert := TRUE;
END_FUNCTION
