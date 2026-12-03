(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BinarySearch
 * 类型 (Type)           : FC（有序数组二分查找）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （二分查找：折半收缩区间，经典查找算法定义，
 *                          未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；定长数组 64
 * 适配范围 (Scope)      : 断点表/分段线性化拐点定位、报警码区间归并
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用
 * 端口语义 (Interface)  :
 *   返回命中索引 1..nCount；未命中返回 -1（约定与指令第五节一致）
 *   bFound 输出命中标志（与返回值冗余，便于 CASE/IF 直接判）
 *   bAscending 声明数组的排序方向，必须与调用方一致，否则结果无意义
 * 设计约束 (Design)     :
 *   ① 区间用 [lo,hi] 闭区间 + WHILE，避免整数中点无限循环（lo<=hi 条件收敛）
 *   ② 浮点等值判断用容差 fTol，默认 0（要求精确命中位表）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION FC_DL_BinarySearch : INT
VAR_IN_OUT
    afData : ARRAY[1..64] OF REAL;   (* 已排序数组 *)
END_VAR
VAR_INPUT
    nCount     : INT;
    fKey       : REAL;
    bAscending : BOOL := TRUE;
    fTol       : REAL := 0.0;        (* 命中容差，0=精确 *)
END_VAR
VAR_OUTPUT
    bFound : BOOL;
END_VAR
VAR
    nLo  : INT;
    nHi  : INT;
    nMid : INT;
    fD   : REAL;
    bOk  : BOOL;
END_VAR

FC_DL_BinarySearch := -1;
bFound := FALSE;

IF (nCount < 1) OR (nCount > 64) THEN
    RETURN;
END_IF;
IF (fKey <> fKey) OR ((fKey - fKey) <> 0.0) THEN
    RETURN;                          (* 查找键非有限：直接未命中 *)
END_IF;

bOk := TRUE;
FOR nMid := 1 TO nCount DO
    IF (afData[nMid] <> afData[nMid]) OR ((afData[nMid] - afData[nMid]) <> 0.0) THEN
        bOk := FALSE;
    END_IF;
END_FOR;
IF NOT bOk THEN
    RETURN;
END_IF;

nLo := 1;
nHi := nCount;

WHILE nLo <= nHi DO
    nMid := (nLo + nHi) / 2;
    fD := afData[nMid] - fKey;

    IF ((fD <= fTol) AND (fD >= -fTol)) THEN
        bFound := TRUE;
        FC_DL_BinarySearch := nMid;
        nLo := nHi + 1;              (* 命中即收口，退出循环 *)
    ELSIF bAscending THEN
        IF fD < 0.0 THEN
            nLo := nMid + 1;         (* 中值偏小，往右半找 *)
        ELSE
            nHi := nMid - 1;
        END_IF;
    ELSE
        IF fD > 0.0 THEN
            nLo := nMid + 1;         (* 降序：中值偏大，往右半找 *)
        ELSE
            nHi := nMid - 1;
        END_IF;
    END_IF;
END_WHILE;
END_FUNCTION
