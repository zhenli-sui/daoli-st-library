(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Histogram
 * 类型 (Type)           : FC（直方图统计）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （等宽分箱计数，统计学标准做法；未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 质量特性分布（尺寸/重量/温度）在线分箱、
 *                         过程能力 Cp/Cpk 前置统计
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afData/iCount 样本；fMin/fMax 分箱上下界（fMax>fMin）；iBins 箱数 1..16
 *   auiBin 箱计数；iUnder/iOver 越界样本数（不计入箱）
 *   bValid 入参是否合法；wDiag 诊断字
 *   wDiag 位: 16#0001 箱界非法 16#0002 箱数非法 16#0008 存在非有限样本（已跳过）
 * 设计约束 (Design)     :
 *   ① 右端闭区间归入最后一箱（x==fMax 不判越界）
 *   ② 每拍先清零全部 16 箱，避免上一轮残留
 *   ③ 非有限样本跳过并置诊断位，不污染分布
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] iCount             : INT ｜ 原文无注
// [IN   ] fMin               : REAL ｜ 原文无注
// [IN   ] fMax               : REAL ｜ 原文无注
// [IN   ] iBins              : INT := 8 ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [INOUT] auiBin             : ARRAY[0..15] OF UDINT ｜ 原文无注
// [OUT  ] iUnder             : INT ｜ 原文无注
// [OUT  ] iOver              : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_Histogram(iCount := 1, fMin := 1.0, fMax := 1.0, iBins := 1, afData := aRef, auiBin := aRef);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Histogram : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
    auiBin : ARRAY[0..15] OF UDINT;
END_VAR
VAR_INPUT
    iCount : INT;
    fMin   : REAL;
    fMax   : REAL;
    iBins  : INT := 8;
END_VAR
VAR_OUTPUT
    iUnder : INT;
    iOver  : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    k      : INT;
    iIdx   : INT;
    fW     : REAL;
    fV     : REAL;
    bOk    : BOOL;
END_VAR

FOR k := 0 TO 15 DO
    auiBin[k] := 0;
END_FOR
iUnder := 0;
iOver  := 0;
bValid := FALSE;
wDiag  := 16#0000;
bOk    := TRUE;

IF fMax <= fMin THEN
    wDiag := wDiag OR 16#0001;
    bOk := FALSE;
END_IF
IF (iBins < 1) OR (iBins > 16) THEN
    wDiag := wDiag OR 16#0002;
    bOk := FALSE;
END_IF
IF (iCount < 1) OR (iCount > 64) THEN
    bOk := FALSE;
END_IF

IF bOk THEN
    bValid := TRUE;
    fW := (fMax - fMin) / INT_TO_REAL(iBins);

    FOR k := 0 TO iCount - 1 DO
        fV := afData[k];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            wDiag := wDiag OR 16#0008;
        ELSIF fV < fMin THEN
            iUnder := iUnder + 1;
        ELSIF fV > fMax THEN
            iOver := iOver + 1;
        ELSE
            iIdx := REAL_TO_INT(TRUNC((fV - fMin) / fW));
            IF iIdx >= iBins THEN
                iIdx := iBins - 1;
            END_IF
            IF iIdx < 0 THEN
                iIdx := 0;
            END_IF
            auiBin[iIdx] := auiBin[iIdx] + 1;
        END_IF
    END_FOR
END_IF

FC_DL_Histogram := bValid;
END_FUNCTION
