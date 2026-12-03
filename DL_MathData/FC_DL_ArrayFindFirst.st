(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArrayFindFirst
 * 类型 (Type)           : FC（定长数组首次命中查找）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （顺序查找 / linear scan 取首个命中，经典查找算法定义，
 *                          未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；定长数组 64
 * 适配范围 (Scope)      : 无序表的首件定位（报警码、工位号、配方号）、去重前置判
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用
 * 端口语义 (Interface)  :
 *   返回首次命中的索引 1..nCount；未命中返回 -1（与第五节约定一致）
 *   nFrom 起查位置（默认 1，用于「从上次命中之后继续找」，实现去重遍历）
 *   fTol 命中容差（0=精确）
 * 设计约束 (Design)     :
 *   ① 命中即停，O(n) 最坏；不需要数组有序（与 BinarySearch 分工）
 *   ② nFrom 越界钳位到 [1, nCount]，不因调用方笔误静默返回 -1
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] fKey               : REAL ｜ 原文无注
// [IN   ] nFrom              : INT := 1 ｜ 原文无注
// [IN   ] fTol               : REAL := 0.0 ｜ 原文无注
// [INOUT] afData             : ARRAY[1..64] OF REAL ｜ 原文无注
// [OUT  ] bFound             : BOOL ｜ 原文无注
// [RET  ] <return>           : INT
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ArrayFindFirst(nCount := 1, fKey := 1.0, nFrom := 1, fTol := 1.0, afData := aRef, bFound := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ArrayFindFirst : INT
VAR_IN_OUT
    afData : ARRAY[1..64] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
    fKey   : REAL;
    nFrom  : INT := 1;
    fTol   : REAL := 0.0;
END_VAR
VAR_OUTPUT
    bFound : BOOL;
END_VAR
VAR
    i    : INT;
    nLo  : INT;
    fD   : REAL;
END_VAR

FC_DL_ArrayFindFirst := -1;
bFound := FALSE;

IF (nCount < 1) OR (nCount > 64) THEN
    RETURN;
END_IF;
IF (fKey <> fKey) OR ((fKey - fKey) <> 0.0) THEN
    RETURN;                          (* 查找键非有限：不可能命中 *)
END_IF;
IF fTol < 0.0 THEN
    fTol := -fTol;                   (* 负容差按幅值处理 *)
END_IF;

nLo := nFrom;
IF nLo < 1 THEN
    nLo := 1;
ELSIF nLo > nCount THEN
    nLo := nCount;                   (* 越界钳位：末位起查仍可能命中 *)
END_IF;

FOR i := nLo TO nCount DO
    IF (afData[i] = afData[i]) AND ((afData[i] - afData[i]) = 0.0) THEN
        fD := afData[i] - fKey;
        IF (fD <= fTol) AND (fD >= -fTol) THEN
            FC_DL_ArrayFindFirst := i;
            bFound := TRUE;
            RETURN;                  (* 首次命中即收口 *)
        END_IF;
    END_IF;
END_FOR;
END_FUNCTION
