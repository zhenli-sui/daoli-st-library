(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterpLinear2D
 * 类型 (Type)           : FC（二维双线性插值）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （双线性插值标准式 f=(1-u)(1-v)f00+u(1-v)f10+(1-u)v f01+u v f11，
 *                          见数值分析教科书；未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 二维标定表（温度-压力补偿曲线、变频器效率 MAP、
 *                         阀门流量特性表）在线查表
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afGrid 8×8 标定表，行=Y 向、列=X 向；fX/fY 归一化坐标 [0,1]
 *   bClamp TRUE=越界钳位到边界 FALSE=越界置 bValid=FALSE
 *   fOut 插值结果；bValid 结果可信；wDiag 诊断字
 *   wDiag 位: 16#0001 坐标越界（钳位） 16#0002 表内出现非有限值
 * 设计约束 (Design)     :
 *   ① 归一化坐标统一映射到 0..7 索引，段内分数 u/v 必在 [0,1)
 *   ② 首列/首行边界段（i=6→7）单独钳位，避免索引 8 越界
 *   ③ 表格单元非有限（NaN/Inf）时不参与线性组合，直接判无效
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fX                 : REAL ｜ 原文无注
// [IN   ] fY                 : REAL ｜ 原文无注
// [IN   ] bClamp             : BOOL := TRUE ｜ 原文无注
// [INOUT] afGrid             : ARRAY[0..7, 0..7] OF REAL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_InterpLinear2D(fX := 1.0, fY := 1.0, bClamp := TRUE, afGrid := aRef, fOut := 1.0, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_InterpLinear2D : BOOL
VAR_IN_OUT
    afGrid : ARRAY[0..7, 0..7] OF REAL;
END_VAR
VAR_INPUT
    fX     : REAL;
    fY     : REAL;
    bClamp : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    fU     : REAL;
    fV     : REAL;
    iX     : INT;
    iY     : INT;
    f00    : REAL;
    f10    : REAL;
    f01    : REAL;
    f11    : REAL;
    bIn    : BOOL;
    bFinite: BOOL;
END_VAR

fOut   := 0.0;
bValid := FALSE;
wDiag  := 16#0000;
bIn    := TRUE;

IF (fX < 0.0) OR (fX > 1.0) OR (fY < 0.0) OR (fY > 1.0) THEN
    bIn := FALSE;
    wDiag := wDiag OR 16#0001;
    IF bClamp THEN
        IF fX < 0.0 THEN
            fU := 0.0;
        ELSIF fX > 1.0 THEN
            fU := 1.0;
        ELSE
            fU := fX;
        END_IF
        IF fY < 0.0 THEN
            fV := 0.0;
        ELSIF fY > 1.0 THEN
            fV := 1.0;
        ELSE
            fV := fY;
        END_IF
    END_IF
END_IF

IF bIn THEN
    fU := fX;
    fV := fY;
END_IF

IF bIn OR bClamp THEN
    (* 归一化坐标 -> 网格索引 *)
    fU := fU * 7.0;
    fV := fV * 7.0;
    iX := REAL_TO_INT(TRUNC(fU));
    iY := REAL_TO_INT(TRUNC(fV));
    IF iX < 0 THEN
        iX := 0;
    END_IF
    IF iY < 0 THEN
        iY := 0;
    END_IF
    IF iX > 6 THEN
        iX := 6;
    END_IF
    IF iY > 6 THEN
        iY := 6;
    END_IF
    fU := fU - INT_TO_REAL(iX);
    fV := fV - INT_TO_REAL(iY);
    IF fU < 0.0 THEN
        fU := 0.0;
    END_IF
    IF fU > 1.0 THEN
        fU := 1.0;
    END_IF
    IF fV < 0.0 THEN
        fV := 0.0;
    END_IF
    IF fV > 1.0 THEN
        fV := 1.0;
    END_IF

    f00 := afGrid[iY, iX];
    f10 := afGrid[iY, iX + 1];
    f01 := afGrid[iY + 1, iX];
    f11 := afGrid[iY + 1, iX + 1];

    (* 有限性检查：任一单元非有限即判无效 *)
    bFinite := TRUE;
    IF (f00 <> f00) OR (f10 <> f10) OR (f01 <> f01) OR (f11 <> f11) THEN
        bFinite := FALSE;
    END_IF
    IF (f00 > 1.0E30) OR (f10 > 1.0E30) OR (f01 > 1.0E30) OR (f11 > 1.0E30) THEN
        bFinite := FALSE;
    END_IF

    IF bFinite THEN
        fOut := f00 * (1.0 - fU) * (1.0 - fV)
              + f10 * fU * (1.0 - fV)
              + f01 * (1.0 - fU) * fV
              + f11 * fU * fV;
        bValid := TRUE;
    ELSE
        wDiag := wDiag OR 16#0002;
    END_IF
END_IF

FC_DL_InterpLinear2D := bValid;
END_FUNCTION
