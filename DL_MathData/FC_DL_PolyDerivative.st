(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolyDerivative
 * 类型 (Type)           : FC（多项式形式求导）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：polynomial differentiation（升幂系数 b[i]=(i+1)·a[i+1]）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 工艺曲线斜率、增益调度曲线、凸轮速度曲线由位置多项式直接导出
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : afA 升幂系数（0 次在前）；nOrder 项数 2..64；afB 导数系数（nOrder-1 项）；nOutOrder；bValid；wDiag 16#0001 项数非法
 * 设计约束 (Design)     : ① 升幂系数直接映射，无除法无精度损失（区别于数值差分）；② 常数多项式导数为空集，nOutOrder=0
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nOrder             : INT ｜ 原文无注
// [INOUT] afA                : ARRAY[0..63] OF REAL ｜ 原文无注
// [INOUT] afB                : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] nOutOrder          : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_PolyDerivative(nOrder := 1, afA := aRef, afB := aRef, nOutOrder := 1, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PolyDerivative : BOOL
VAR_IN_OUT
    afA : ARRAY[0..63] OF REAL;
    afB : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nOrder : INT;
END_VAR
VAR_OUTPUT
    nOutOrder : INT;
    bValid    : BOOL;
    wDiag     : WORD;
END_VAR
VAR
    i : INT;
END_VAR
bValid := FALSE;
wDiag := 0;
nOutOrder := 0;
IF (nOrder >= 2) AND (nOrder <= 64) THEN
    FOR i := 0 TO nOrder - 2 DO
        afB[i] := INT_TO_REAL(i + 1) * afA[i + 1];
    END_FOR
    nOutOrder := nOrder - 1;
    bValid := TRUE;
ELSIF (nOrder = 1) THEN
    nOutOrder := 0;
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
END_IF
FC_DL_PolyDerivative := bValid;
END_FUNCTION
