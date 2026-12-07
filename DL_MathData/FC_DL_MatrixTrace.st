(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixTrace
 * 类型 (Type)           : FC（方阵迹与对角线统计）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开定义
 *                         （trace(A)=Σa_ii 为线性代数标准定义，无源码可抄）
 * 装配说明 (Assembly)   : 单 POU 自包含
 * 适配范围 (Scope)      : 矩阵快速体检（迹=特征值和）、协方差对角能量、
 *                         单位阵与缩放阵的合理性校验
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 直接可用
 * 端口语义 (Interface)  :
 *   afA   方阵（只读）；nDim 1..16，越界 wDiag=16#0001
 *   lrTr  迹；lrDiagMin/lrDiagMax 对角极值；nNegDiag 对角负元个数
 *   bValid 结果可信；wDiag 16#0001 维数非法 16#0002 入参非有限
 * 设计约束 (Design)     :
 *   ① 对角极值初值取首个对角元，避免 0 初值导致“最小值恒为 0”的假象
 *   ② 单遍扫完同时给出迹/极值/负元计数，减少调用方重复遍历
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nDim               : INT ｜ 原文无注
// [INOUT] afA                : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [OUT  ] lrTr               : LREAL ｜ 原文无注
// [OUT  ] lrDiagMin          : LREAL ｜ 原文无注
// [OUT  ] lrDiagMax          : LREAL ｜ 原文无注
// [OUT  ] nNegDiag           : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixTrace(nDim := 1, afA := aRef, lrTr := 1.0, lrDiagMin := 1.0, lrDiagMax := 1.0, nNegDiag := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixTrace : BOOL
VAR_IN_OUT
    afA : ARRAY[0..15, 0..15] OF REAL;
END_VAR
VAR_INPUT
    nDim : INT;
END_VAR
VAR_OUTPUT
    lrTr      : LREAL;
    lrDiagMin : LREAL;
    lrDiagMax : LREAL;
    nNegDiag  : INT;
    bValid    : BOOL;
    wDiag     : WORD;
END_VAR
VAR
    i  : INT;
    n  : INT;
    lr : LREAL;
    fV : REAL;
END_VAR

bValid   := FALSE;
wDiag    := 16#0000;
lrTr     := 0.0;
lrDiagMin := 0.0;
lrDiagMax := 0.0;
nNegDiag := 0;

IF (nDim < 1) OR (nDim > 16) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_MatrixTrace := FALSE;
    RETURN;
END_IF
n := nDim;

FOR i := 0 TO n - 1 DO
    fV := afA[i, i];
    IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
        lr := 0.0;
    ELSE
        lr := REAL_TO_LREAL(fV);
    END_IF
    lrTr := lrTr + lr;
    IF i = 0 THEN
        lrDiagMin := lr;
        lrDiagMax := lr;
    ELSE
        IF lr < lrDiagMin THEN
            lrDiagMin := lr;
        END_IF
        IF lr > lrDiagMax THEN
            lrDiagMax := lr;
        END_IF
    END_IF
    IF lr < 0.0 THEN
        nNegDiag := nNegDiag + 1;
    END_IF
END_FOR

bValid := TRUE;
FC_DL_MatrixTrace := TRUE;
END_FUNCTION
