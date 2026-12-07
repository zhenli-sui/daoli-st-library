(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StatsMedianAbsDev
 * 类型 (Type)           : FC（中位数绝对偏差 MAD 与稳健 sigma）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：median absolute deviation（Hampel 1974）；一致性系数 1.4826
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 抗离群点的过程波动估计，替代标准差用于报警阈值自适应
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : afData 样本；nCount 2..64；fMedian/fMad；fSigmaRobust=1.4826*MAD；bValid；wDiag
 * 设计约束 (Design)     : ① 内部两份 64 长缓冲：样本副本与偏差副本；② 插入排序各一次，偶数样本取中间两值均值；③ MAD=0 时 sigma 置 0 并置诊断位 16#0004（常数序列，非错误）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fMedian            : REAL ｜ 原文无注
// [OUT  ] fMad               : REAL ｜ 原文无注
// [OUT  ] fSigmaRobust       : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_StatsMedianAbsDev(nCount := 1, afData := aRef, fMedian := 1.0, fMad := 1.0, fSigmaRobust := 1.0, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_StatsMedianAbsDev : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
END_VAR
VAR_OUTPUT
    fMedian      : REAL;
    fMad         : REAL;
    fSigmaRobust : REAL;
    bValid       : BOOL;
    wDiag        : WORD;
END_VAR
VAR
    afBuf : ARRAY[0..63] OF REAL;
    afDev : ARRAY[0..63] OF REAL;
    i     : INT;
    j     : INT;
    n     : INT;
    nHalf : INT;
    fTmp  : REAL;
END_VAR
bValid := FALSE;
wDiag := 0;
fMedian := 0.0;
fMad := 0.0;
fSigmaRobust := 0.0;
IF (nCount >= 2) AND (nCount <= 64) THEN
    n := nCount;
    FOR i := 0 TO n - 1 DO
        afBuf[i] := afData[i];
    END_FOR
    FOR i := 1 TO n - 1 DO
        fTmp := afBuf[i];
        j := i;
        WHILE (j > 0) AND (afBuf[j - 1] > fTmp) DO
            afBuf[j] := afBuf[j - 1];
            j := j - 1;
        END_WHILE
        afBuf[j] := fTmp;
    END_FOR
    nHalf := n / 2;
    IF (n MOD 2) = 0 THEN
        fMedian := (afBuf[nHalf - 1] + afBuf[nHalf]) * 0.5;
    ELSE
        fMedian := afBuf[nHalf];
    END_IF
    FOR i := 0 TO n - 1 DO
        afDev[i] := ABS(afData[i] - fMedian);
    END_FOR
    FOR i := 1 TO n - 1 DO
        fTmp := afDev[i];
        j := i;
        WHILE (j > 0) AND (afDev[j - 1] > fTmp) DO
            afDev[j] := afDev[j - 1];
            j := j - 1;
        END_WHILE
        afDev[j] := fTmp;
    END_FOR
    IF (n MOD 2) = 0 THEN
        fMad := (afDev[nHalf - 1] + afDev[nHalf]) * 0.5;
    ELSE
        fMad := afDev[nHalf];
    END_IF
    fSigmaRobust := 1.4826 * fMad;
    IF fMad = 0.0 THEN
        wDiag := 16#0004;
    END_IF
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
END_IF
FC_DL_StatsMedianAbsDev := bValid;
END_FUNCTION
