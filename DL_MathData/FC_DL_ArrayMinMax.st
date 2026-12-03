(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArrayMinMax
 * 类型 (Type)           : FC（单遍极值与位置）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：single-pass min/max with argmin/argmax（标准线性扫描）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 批次统计、量程自适应、异常点定位
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : afData 数组；nCount 1..64；fMin/fMax 极值；nIdxMin/nIdxMax 首次出现下标；bValid
 * 设计约束 (Design)     : ① 单遍扫描同时求四量；② 首元初始化，避免 0 假设污染全正/全负数据集
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fMin               : REAL ｜ 原文无注
// [OUT  ] fMax               : REAL ｜ 原文无注
// [OUT  ] nIdxMin            : INT ｜ 原文无注
// [OUT  ] nIdxMax            : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ArrayMinMax(nCount := 1, afData := aRef, fMin := 1.0, fMax := 1.0, nIdxMin := 1, nIdxMax := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ArrayMinMax : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
END_VAR
VAR_OUTPUT
    fMin    : REAL;
    fMax    : REAL;
    nIdxMin : INT;
    nIdxMax : INT;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    i : INT;
    n : INT;
END_VAR
bValid := FALSE;
wDiag := 0;
IF (nCount >= 1) AND (nCount <= 64) THEN
    n := nCount;
    fMin := afData[0];
    fMax := afData[0];
    nIdxMin := 0;
    nIdxMax := 0;
    FOR i := 1 TO n - 1 DO
        IF afData[i] < fMin THEN
            fMin := afData[i];
            nIdxMin := i;
        END_IF
        IF afData[i] > fMax THEN
            fMax := afData[i];
            nIdxMax := i;
        END_IF
    END_FOR
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
    fMin := 0.0;
    fMax := 0.0;
    nIdxMin := -1;
    nIdxMax := -1;
END_IF
FC_DL_ArrayMinMax := bValid;
END_FUNCTION
