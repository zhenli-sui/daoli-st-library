(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixAdd
 * 类型 (Type)           : FC（矩阵加法/减法 · 同维逐元）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开定义
 *                         （C=A±B 逐元运算，线性代数标准定义）
 * 装配说明 (Assembly)   : 单 POU 自包含
 * 适配范围 (Scope)      : 多轴误差矩阵叠加、协方差累加、模型偏差修正
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 直接可用
 * 端口语义 (Interface)  :
 *   afA/afB 加数（只读）；afOut 结果（可与 afA/afB 同实例，逐元写无冲突）
 *   nDim 1..16；bSubtract=TRUE 时按 A-B 计算
 *   wDiag : 16#0001 维数非法 16#0002 入参非有限 16#0004 结果溢出
 * 设计约束 (Design)     :
 *   ① 逐元直接写 afOut，无临时缓冲——同实例入出安全（i,j 双向只读一次）
 *   ② 溢出钳位 1E30 并置位，不做静默 Inf
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nDim               : INT ｜ 原文无注
// [IN   ] bSubtract          : BOOL ｜ 原文无注
// [INOUT] afA                : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [INOUT] afB                : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [INOUT] afOut              : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixAdd(nDim := 1, bSubtract := TRUE, afA := aRef, afB := aRef, afOut := aRef, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixAdd : BOOL
VAR_IN_OUT
    afA   : ARRAY[0..15, 0..15] OF REAL;
    afB   : ARRAY[0..15, 0..15] OF REAL;
    afOut : ARRAY[0..15, 0..15] OF REAL;
END_VAR
VAR_INPUT
    nDim      : INT;
    bSubtract : BOOL;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i  : INT;
    j  : INT;
    n  : INT;
    lr : LREAL;
    fA : REAL;
    fB : REAL;
END_VAR

bValid := FALSE;
wDiag  := 16#0000;

IF (nDim < 1) OR (nDim > 16) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_MatrixAdd := FALSE;
    RETURN;
END_IF
n := nDim;

FOR i := 0 TO n - 1 DO
    FOR j := 0 TO n - 1 DO
        fA := afA[i, j];
        fB := afB[i, j];
        IF (fA <> fA) OR (fB <> fB) OR (fA > 1.0E30) OR (fA < -1.0E30) OR (fB > 1.0E30) OR (fB < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
            lr := 0.0;
        ELSE
            lr := REAL_TO_LREAL(fA);
            IF bSubtract THEN
                lr := lr - REAL_TO_LREAL(fB);
            ELSE
                lr := lr + REAL_TO_LREAL(fB);
            END_IF
        END_IF
        IF (lr > 1.0E30) OR (lr < -1.0E30) THEN
            wDiag := wDiag OR 16#0004;
            IF lr > 0.0 THEN
                afOut[i, j] := 1.0E30;
            ELSE
                afOut[i, j] := -1.0E30;
            END_IF
        ELSE
            afOut[i, j] := LREAL_TO_REAL(lr);
        END_IF
    END_FOR
END_FOR

bValid := TRUE;
FC_DL_MatrixAdd := TRUE;
END_FUNCTION
