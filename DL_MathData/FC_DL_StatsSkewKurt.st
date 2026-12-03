(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StatsSkewKurt
 * 类型 (Type)           : FC（偏度 / 峰度统计）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （三阶/四阶中心矩标准化：偏度 m3/σ³，
 *                          超额峰度 m4/σ⁴-3；见统计学教科书；未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 质量分布形态判异（双峰/长尾）、异常批次筛查、
 *                         非正态过程早期预警
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afData/iCount 样本；fMean 均值；fStd 样本标准差(n-1)
 *   fSkew 偏度（0=对称，正=右偏）；fKurt 超额峰度（0=正态，>0 尖峰）
 *   bValid 结果可信；wDiag 16#0001 样本不足(需≥4) 16#0004 方差为零 16#0008 非有限样本
 * 设计约束 (Design)     :
 *   ① 两遍法：先均值后中心矩，避免 E[x²]-E[x]² 的相消误差
 *   ② n<4 时四阶矩无意义，直接判无效（不返回假峰度）
 *   ③ σ==0（常量样本）偏度峰度无定义，判无效而非返回 0
 *   ④ 偏度/峰度按总体矩口径（除以 n），与主流 SPC 软件默认一致
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] iCount             : INT ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fMean              : REAL ｜ 原文无注
// [OUT  ] fStd               : REAL ｜ 原文无注
// [OUT  ] fSkew              : REAL ｜ 原文无注
// [OUT  ] fKurt              : REAL ｜ 原文无注
// [OUT  ] iUsed              : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_StatsSkewKurt(iCount := 1, afData := aRef, fMean := 1.0, fStd := 1.0, fSkew := 1.0, fKurt := 1.0);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_StatsSkewKurt : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    iCount : INT;
END_VAR
VAR_OUTPUT
    fMean  : REAL;
    fStd   : REAL;
    fSkew  : REAL;
    fKurt  : REAL;
    iUsed  : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    k     : INT;
    n     : LREAL;
    s     : LREAL;
    m2    : LREAL;
    m3    : LREAL;
    m4    : LREAL;
    mu    : LREAL;
    d     : LREAL;
    sd    : LREAL;
    sVar  : LREAL;
    fV    : REAL;
    bOk   : BOOL;
END_VAR

fMean  := 0.0;
fStd   := 0.0;
fSkew  := 0.0;
fKurt  := 0.0;
iUsed  := 0;
bValid := FALSE;
wDiag  := 16#0000;
bOk    := TRUE;

IF (iCount < 4) OR (iCount > 64) THEN
    wDiag := wDiag OR 16#0001;
    bOk := FALSE;
END_IF

IF bOk THEN
    n := 0.0;
    s := 0.0;
    FOR k := 0 TO iCount - 1 DO
        fV := afData[k];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            wDiag := wDiag OR 16#0008;
        ELSE
            n := n + 1.0;
            s := s + fV;
        END_IF
    END_FOR

    iUsed := LREAL_TO_INT(n);

    IF n < 4.0 THEN
        wDiag := wDiag OR 16#0001;
    ELSE
        mu := s / n;
        m2 := 0.0;
        m3 := 0.0;
        m4 := 0.0;

        FOR k := 0 TO iCount - 1 DO
            fV := afData[k];
            IF (fV = fV) AND (fV < 1.0E30) AND (fV > -1.0E30) THEN
                d := fV - mu;
                m2 := m2 + d * d;
                m3 := m3 + d * d * d;
                m4 := m4 + d * d * d * d;
            END_IF
        END_FOR

        m2 := m2 / n;
        m3 := m3 / n;
        m4 := m4 / n;

        IF m2 <= 1.0E-20 THEN
            wDiag := wDiag OR 16#0004;
        ELSE
            sVar := m2 * n / (n - 1.0);
            sd := LREAL_TO_REAL(SQRT(LREAL_TO_REAL(m2)));
            fMean := LREAL_TO_REAL(mu);
            fStd  := SQRT(LREAL_TO_REAL(sVar));
            fSkew := LREAL_TO_REAL(m3) / (sd * sd * sd);
            fKurt := LREAL_TO_REAL(m4 / (m2 * m2) - 3.0);
            bValid := TRUE;
        END_IF
    END_IF
END_IF

FC_DL_StatsSkewKurt := bValid;
END_FUNCTION
