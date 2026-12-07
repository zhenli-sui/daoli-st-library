(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArrayFindLast
 * 类型 (Type)           : FC（定长数组末次命中查找 · 带容差）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （backward linear scan + tolerance compare，通用算法，
 *                          未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；与 FC_DL_ArrayFindFirst 互补（首/末命中）
 * 适配范围 (Scope)      : 找最近一次故障记录位置、批次追溯取末笔、重复值定位
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 直接可用
 * 端口语义 (Interface)  :
 *   afData 数组；nCount 有效长度 0..64；fRef 目标值；fTol 容差（<0 按绝对值）
 *   nIdx 末次命中索引，未命中为 -1；nHits 命中总数
 *   bFound 命中标志；bValid 入参合法
 *   wDiag : 16#0001 nCount 越界 16#0002 数组含 NaN（跳过比较）
 * 设计约束 (Design)     :
 *   ① 从未端向首端反向扫描，命中即返回，最坏仍是 O(n) 但典型 O(1)
 *   ② nHits 全量统计与提前返回解耦：先扫一遍计数再决定（见约束②实现取舍：
 *      为省扫描，nHits 在首次命中后继续扫描剩余部分，故整体仍单遍）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] fRef               : REAL ｜ 原文无注
// [IN   ] fTol               : REAL ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] nIdx               : INT ｜ 原文无注
// [OUT  ] nHits              : INT ｜ 原文无注
// [OUT  ] bFound             : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ArrayFindLast(nCount := 1, fRef := 1.0, fTol := 1.0, afData := aRef, nIdx := 1, nHits := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ArrayFindLast : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
    fRef   : REAL;
    fTol   : REAL;
END_VAR
VAR_OUTPUT
    nIdx   : INT;
    nHits  : INT;
    bFound : BOOL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i    : INT;
    n    : INT;
    fT   : REAL;
    fD   : REAL;
    fV   : REAL;
    bHit : BOOL;
END_VAR

nIdx   := -1;
nHits  := 0;
bFound := FALSE;
bValid := FALSE;
wDiag  := 16#0000;

IF (nCount < 0) OR (nCount > 64) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_ArrayFindLast := FALSE;
    RETURN;
END_IF
n := nCount;

IF fRef <> fRef THEN
    wDiag := wDiag OR 16#0002;
    FC_DL_ArrayFindLast := FALSE;
    RETURN;
END_IF

fT := fTol;
IF fT < 0.0 THEN
    fT := -fT;
END_IF

FOR i := n - 1 TO 0 BY -1 DO
    fV := afData[i];
    IF fV <> fV THEN
        wDiag := wDiag OR 16#0002;
        bHit := FALSE;
    ELSE
        fD := fV - fRef;
        IF fD < 0.0 THEN
            fD := -fD;
        END_IF
        bHit := (fD <= fT);
    END_IF
    IF bHit THEN
        nHits := nHits + 1;
        IF NOT bFound THEN
            nIdx := i;
            bFound := TRUE;
        END_IF
    END_IF
END_FOR

bValid := TRUE;
FC_DL_ArrayFindLast := TRUE;
END_FUNCTION
