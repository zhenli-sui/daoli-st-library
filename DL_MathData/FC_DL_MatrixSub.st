(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixSub
 * 类型 (Type)           : FC（矩阵减法（同维逐元））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：matrix subtraction（同型矩阵逐元相减）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 模型偏差矩阵、协方差增量、差分滤波器的矩阵形式
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : mA/mB 同型矩阵（Matrix，依赖 Shim 层）；mOut 结果可为入参同实例；bValid；wDiag 16#0001 维度不等；fMaxAbs 结果最大绝对值
 * 设计约束 (Design)     : ① 维数校验先行（rows/cols 相等且 ≤64）；② 支持原位写回；③ 编译单元须并入 Shim 类型文件
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [INOUT] mA                 : Matrix ｜ 原文无注
// [INOUT] mB                 : Matrix ｜ 原文无注
// [OUT  ] mOut               : Matrix ｜ 原文无注
// [OUT  ] fMaxAbs            : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixSub(mA := stTmp, mB := stTmp, mOut := stTmp, fMaxAbs := 1.0, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixSub : BOOL
VAR_IN_OUT
    mA : Matrix;
    mB : Matrix;
END_VAR
VAR_OUTPUT
    mOut   : Matrix;
    fMaxAbs : LREAL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i : UINT;
    j : UINT;
    t : LREAL;
END_VAR
bValid := FALSE;
wDiag := 0;
fMaxAbs := 0.0;
IF (mA.rows <> mB.rows) OR (mA.cols <> mB.cols) THEN
    wDiag := 16#0001;
ELSIF (mA.rows > 64) OR (mA.cols > 64) THEN
    wDiag := 16#0001;
ELSE
    mOut.rows := mA.rows;
    mOut.cols := mA.cols;
    FOR i := 0 TO mA.rows - 1 DO
        FOR j := 0 TO mA.cols - 1 DO
            t := mA.data[i, j] - mB.data[i, j];
            mOut.data[i, j] := t;
            IF ABS(t) > fMaxAbs THEN
                fMaxAbs := ABS(t);
            END_IF
        END_FOR
    END_FOR
    bValid := TRUE;
END_IF
FC_DL_MatrixSub := bValid;
END_FUNCTION
