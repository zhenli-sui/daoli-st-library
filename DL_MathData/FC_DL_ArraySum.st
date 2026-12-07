(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArraySum
 * 类型 (Type)           : FC（单遍求和与符号计数）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：single-pass sum / mean / sign census（线性扫描）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 批次总量、均值的快速统计，附带正负零分布用于工况判别
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : afData 数组；nCount 1..64；fSum/fMean；nPos/nNeg/nZero；bValid；wDiag 16#0001
 * 设计约束 (Design)     : ① 单遍同时输出 5 量；② 均值用 n 归一，n 已校验非零；③ 精确零判据 |x|=0 而非容差（语义明确）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fSum               : REAL ｜ 原文无注
// [OUT  ] fMean              : REAL ｜ 原文无注
// [OUT  ] nPos               : INT ｜ 原文无注
// [OUT  ] nNeg               : INT ｜ 原文无注
// [OUT  ] nZero              : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ArraySum(nCount := 1, afData := aRef, fSum := 1.0, fMean := 1.0, nPos := 1, nNeg := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ArraySum : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
END_VAR
VAR_OUTPUT
    fSum   : REAL;
    fMean  : REAL;
    nPos   : INT;
    nNeg   : INT;
    nZero  : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i : INT;
    n : INT;
END_VAR
bValid := FALSE;
wDiag := 0;
fSum := 0.0;
fMean := 0.0;
nPos := 0;
nNeg := 0;
nZero := 0;
IF (nCount >= 1) AND (nCount <= 64) THEN
    n := nCount;
    FOR i := 0 TO n - 1 DO
        fSum := fSum + afData[i];
        IF afData[i] > 0.0 THEN
            nPos := nPos + 1;
        ELSIF afData[i] < 0.0 THEN
            nNeg := nNeg + 1;
        ELSE
            nZero := nZero + 1;
        END_IF
    END_FOR
    fMean := fSum / INT_TO_REAL(n);
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
END_IF
FC_DL_ArraySum := bValid;
END_FUNCTION
