(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterpStep1D
 * 类型 (Type)           : FC（一维分段常值/阶梯插值 · 前值保持）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开定义
 *                         （piecewise constant / zero-order hold 插值，数值方法
 *                          教科书标准描述，未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含
 * 适配范围 (Scope)      : 分段量程标定（档位系数表）、查表式死区补偿、
 *                         工艺曲线台阶给定（不允许线性过渡的场合）
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 直接可用
 * 端口语义 (Interface)  :
 *   afX 横坐标表（须单调递增，长度≤64）；afY 纵坐标表
 *   nCount 表长；lrX 查询点；bExtrapolate 越界时是否按端点值外推
 *   lrY 结果；nIdx 命中区间左端索引；bInRange 查询点是否在表域内
 *   wDiag : 16#0001 表长/单调性非法 16#0002 表中含 NaN 16#0020 越界且禁止外推
 * 设计约束 (Design)     :
 *   ① 先校验单调性，非单调直接判无效（阶梯查表错位比报错更难排查）
 *   ② 二分查找定位区间（O(log n)），命中后取左端值实现 zero-order hold
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] lrX                : LREAL ｜ 原文无注
// [IN   ] bExtrapolate       : BOOL ｜ 原文无注
// [INOUT] afX                : ARRAY[0..63] OF REAL ｜ 原文无注
// [INOUT] afY                : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] lrY                : LREAL ｜ 原文无注
// [OUT  ] nIdx               : INT ｜ 原文无注
// [OUT  ] bInRange           : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_InterpStep1D(nCount := 1, lrX := 1.0, bExtrapolate := TRUE, afX := aRef, afY := aRef, lrY := 1.0);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_InterpStep1D : BOOL
VAR_IN_OUT
    afX : ARRAY[0..63] OF REAL;
    afY : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount       : INT;
    lrX          : LREAL;
    bExtrapolate : BOOL;
END_VAR
VAR_OUTPUT
    lrY       : LREAL;
    nIdx      : INT;
    bInRange  : BOOL;
    bValid    : BOOL;
    wDiag     : WORD;
END_VAR
VAR
    i     : INT;
    n     : INT;
    iLo   : INT;
    iHi   : INT;
    iMid  : INT;
    lrXc  : LREAL;
    fA    : REAL;
    fB    : REAL;
END_VAR

lrY := 0.0;
nIdx := 0;
bInRange := FALSE;
bValid := FALSE;
wDiag := 16#0000;

IF (nCount < 1) OR (nCount > 64) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_InterpStep1D := FALSE;
    RETURN;
END_IF
n := nCount;

(* 表校验：有限性 + 单调递增 *)
FOR i := 0 TO n - 1 DO
    fA := afX[i];
    fB := afY[i];
    IF (fA <> fA) OR (fB <> fB) OR (fA > 1.0E30) OR (fA < -1.0E30) OR (fB > 1.0E30) OR (fB < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
        FC_DL_InterpStep1D := FALSE;
        RETURN;
    END_IF
    IF i > 0 THEN
        IF fA <= afX[i - 1] THEN
            wDiag := wDiag OR 16#0001;
            FC_DL_InterpStep1D := FALSE;
            RETURN;
        END_IF
    END_IF
END_FOR

lrXc := lrX;
IF (lrXc <> lrXc) THEN
    wDiag := wDiag OR 16#0002;
    FC_DL_InterpStep1D := FALSE;
    RETURN;
END_IF

(* 域外处理 *)
IF lrXc < REAL_TO_LREAL(afX[0]) THEN
    IF NOT bExtrapolate THEN
        wDiag := wDiag OR 16#0020;
        FC_DL_InterpStep1D := FALSE;
        RETURN;
    END_IF
    lrY := REAL_TO_LREAL(afY[0]);
    nIdx := 0;
    bInRange := FALSE;
    bValid := TRUE;
    FC_DL_InterpStep1D := TRUE;
    RETURN;
END_IF

IF lrXc >= REAL_TO_LREAL(afX[n - 1]) THEN
    IF NOT bExtrapolate AND (lrXc > REAL_TO_LREAL(afX[n - 1])) THEN
        wDiag := wDiag OR 16#0020;
        FC_DL_InterpStep1D := FALSE;
        RETURN;
    END_IF
    lrY := REAL_TO_LREAL(afY[n - 1]);
    nIdx := n - 1;
    bInRange := (lrXc <= REAL_TO_LREAL(afX[n - 1]));
    bValid := TRUE;
    FC_DL_InterpStep1D := TRUE;
    RETURN;
END_IF

(* 二分查找最大 i 使 afX[i] <= lrXc *)
iLo := 0;
iHi := n - 1;
WHILE (iHi - iLo) > 1 DO
    iMid := (iLo + iHi) / 2;
    IF REAL_TO_LREAL(afX[iMid]) <= lrXc THEN
        iLo := iMid;
    ELSE
        iHi := iMid;
    END_IF
END_WHILE

lrY := REAL_TO_LREAL(afY[iLo]);
nIdx := iLo;
bInRange := TRUE;
bValid := TRUE;
FC_DL_InterpStep1D := TRUE;
END_FUNCTION
