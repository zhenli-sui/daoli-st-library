(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StatsHarmonicMean
 * 类型 (Type)           : FC（调和平均）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：harmonic mean（H = n / Σ(1/x)，仅正数域）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 流量/速度类比率的平均，避免算术平均对低速段高估
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : afData 样本；nCount 1..64；bAllPositive 全正判据；fHMean；bValid；wDiag 16#0001 计数非法 16#0002 存在非正元（调和平均无定义）
 * 设计约束 (Design)     : ① 分母累加 1/x；② 出现 ≤0 元素直接判无定义，不返回 0 假值；③ 分母为 0 时二次防护
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fHMean             : REAL ｜ 原文无注
// [OUT  ] bAllPositive       : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_StatsHarmonicMean(nCount := 1, afData := aRef, fHMean := 1.0, bAllPositive := TRUE, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_StatsHarmonicMean : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
END_VAR
VAR_OUTPUT
    fHMean       : REAL;
    bAllPositive : BOOL;
    bValid       : BOOL;
    wDiag        : WORD;
END_VAR
VAR
    i     : INT;
    n     : INT;
    fSum  : REAL;
END_VAR
bValid := FALSE;
wDiag := 0;
fHMean := 0.0;
bAllPositive := FALSE;
IF (nCount >= 1) AND (nCount <= 64) THEN
    n := nCount;
    fSum := 0.0;
    bAllPositive := TRUE;
    FOR i := 0 TO n - 1 DO
        IF afData[i] <= 0.0 THEN
            bAllPositive := FALSE;
        ELSE
            fSum := fSum + 1.0 / afData[i];
        END_IF
    END_FOR
    IF bAllPositive THEN
        IF fSum > 0.0 THEN
            fHMean := INT_TO_REAL(n) / fSum;
            bValid := TRUE;
        ELSE
            wDiag := 16#0004;
        END_IF
    ELSE
        wDiag := 16#0002;
    END_IF
ELSE
    wDiag := 16#0001;
END_IF
FC_DL_StatsHarmonicMean := bValid;
END_FUNCTION
