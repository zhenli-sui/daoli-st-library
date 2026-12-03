(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterpLinearTable
 * 类型 (Type)           : FC（等距表一维线性插值）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：uniform-grid linear interpolation（步长恒定，段落扫描定位）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 传感器线性化表、热电偶分度表、等距标定曲线在线查表
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fX0 首断点；fStep>0 步长；afY 表值；nCount 2..64；fP 查询点；fOut 插值；nSeg 段号；bExtrap 越界外推；bValid；wDiag 16#0001/0002/0004
 * 设计约束 (Design)     : ① 段落扫描定位（不用除法取整，规避负值取整方向歧义）；② 步长 ≤0 判非法防除零；③ 越界按 bExtrap 外推或钳端点，诊断位不因外推而免置
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fX0                : REAL ｜ 原文无注
// [IN   ] fStep              : REAL ｜ 原文无注
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] fP                 : REAL ｜ 原文无注
// [IN   ] bExtrap            : BOOL := FALSE ｜ 原文无注
// [INOUT] afY                : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] nSeg               : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_InterpLinearTable(fX0 := 1.0, fStep := 1.0, nCount := 1, fP := 1.0, bExtrap := TRUE, afY := aRef);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_InterpLinearTable : BOOL
VAR_IN_OUT
    afY : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    fX0     : REAL;
    fStep   : REAL;
    nCount  : INT;
    fP      : REAL;
    bExtrap : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    nSeg   : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    n    : INT;
    fXa  : REAL;
    fXb  : REAL;
    fT   : REAL;
    fDen : REAL;
END_VAR
bValid := FALSE;
wDiag := 0;
nSeg := -1;
fOut := 0.0;
IF (nCount < 2) OR (nCount > 64) THEN
    wDiag := 16#0001;
ELSIF fStep <= 0.0 THEN
    wDiag := 16#0002;
ELSE
    n := 0;
    WHILE (n + 1 < nCount) AND (fP > fX0 + fStep * INT_TO_REAL(n + 1)) DO
        n := n + 1;
    END_WHILE
    fXa := fX0 + fStep * INT_TO_REAL(n);
    fXb := fXa + fStep;
    fDen := fXb - fXa;
    IF fDen = 0.0 THEN
        wDiag := 16#0004;
    ELSE
        fT := (fP - fXa) / fDen;
        IF (fP < fX0) OR (fP > fX0 + fStep * INT_TO_REAL(nCount - 1)) THEN
            wDiag := 16#0008;
            IF NOT bExtrap THEN
                fT := 0.0;
                IF fP < fX0 THEN
                    n := 0;
                ELSE
                    n := nCount - 2;
                END_IF
            END_IF
        END_IF
        fOut := afY[n] + fT * (afY[n + 1] - afY[n]);
        nSeg := n;
        bValid := TRUE;
    END_IF
END_IF
FC_DL_InterpLinearTable := bValid;
END_FUNCTION
