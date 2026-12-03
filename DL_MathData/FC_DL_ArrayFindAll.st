(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArrayFindAll
 * 类型 (Type)           : FC（数组全命中查找）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （线性扫描 + 容差比较，顺序查找标准式，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 报警码全命中扫描、批次号全匹配、阈值越限点定位
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afData/iCount 输入区间；fTarget 目标值；fTol 容差（>=0）
 *   bAbsolute TRUE=按 |x-target|<=fTol 判定 FALSE=按相对误差 <=fTol
 *   aiIdx 命中下标表（未使用槽位填 -1）；iHits 命中个数；bFound 是否命中
 * 设计约束 (Design)     :
 *   ① 未命中统一返回 -1（与 FC_DL_BinarySearch 口径一致）
 *   ② 最大命中数 = 输入长度上限 64，不溢出 aiIdx
 *   ③ 相对误差模式下 target=0 退化为绝对比较，避免除零
 *   ④ 入参非法时不写输出表，bFound=FALSE、iHits=0
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] iCount             : INT ｜ 原文无注
// [IN   ] fTarget            : REAL ｜ 原文无注
// [IN   ] fTol               : REAL := 1.0E-6 ｜ 原文无注
// [IN   ] bAbsolute          : BOOL := TRUE ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] aiIdx              : ARRAY[0..63] OF INT ｜ 原文无注
// [OUT  ] iHits              : INT ｜ 原文无注
// [OUT  ] bFound             : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ArrayFindAll(iCount := 1, fTarget := 1.0, fTol := 1.0, bAbsolute := TRUE, afData := aRef, aiIdx := aRef);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ArrayFindAll : BOOL
VAR_IN_OUT
    afData  : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    iCount    : INT;
    fTarget   : REAL;
    fTol      : REAL := 1.0E-6;
    bAbsolute : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    aiIdx  : ARRAY[0..63] OF INT;
    iHits  : INT;
    bFound : BOOL;
    bValid : BOOL;
END_VAR
VAR
    k     : INT;
    fD    : REAL;
    fRef  : REAL;
    bHit  : BOOL;
END_VAR

iHits  := 0;
bFound := FALSE;
bValid := FALSE;
FOR k := 0 TO 63 DO
    aiIdx[k] := -1;
END_FOR

IF (iCount >= 1) AND (iCount <= 64) AND (fTol >= 0.0) THEN
    bValid := TRUE;

    FOR k := 0 TO iCount - 1 DO
        fD := afData[k] - fTarget;
        IF fD < 0.0 THEN
            fD := -fD;
        END_IF

        IF bAbsolute THEN
            bHit := fD <= fTol;
        ELSE
            fRef := fTarget;
            IF fRef < 0.0 THEN
                fRef := -fRef;
            END_IF
            IF fRef > 1.0E-12 THEN
                bHit := (fD / fRef) <= fTol;
            ELSE
                bHit := fD <= fTol;
            END_IF
        END_IF

        IF bHit THEN
            aiIdx[iHits] := k;
            iHits := iHits + 1;
        END_IF
    END_FOR

    IF iHits > 0 THEN
        bFound := TRUE;
    END_IF
END_IF

FC_DL_ArrayFindAll := bFound;
END_FUNCTION
