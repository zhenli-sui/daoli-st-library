(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixSymmetrize
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 对称化 (A + Aᵀ)/2，用于把数值噪声导致的不对称协方差/刚度阵
 *                         投影回对称空间（Cholesky 分解前置）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开数学定义 symmetrization (A+Aᵀ)/2（数值线性代数标准做法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 依赖 shim Matrix DUT，bundle 编译
 * 接口约定 (Contract)   : n=0 或 n>64 时 bValid=FALSE 且输出全零；rows/cols 同步置 n
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 对称化 (A + Aᵀ)/2，用于把数值噪声导致的不对称协方差/刚度阵
// [IN   ] m                  : Matrix ｜ 原文无注
// [IN   ] n                  : UINT ｜ 原文无注
// [OUT  ] r                  : Matrix ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixSymmetrize(m := stTmp, n := 1, r := stTmp, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixSymmetrize : BOOL
VAR_INPUT
    m : Matrix;
    n : UINT;
END_VAR
VAR_OUTPUT
    r      : Matrix;
    bValid : BOOL;
END_VAR
VAR
    i : UINT;
    j : UINT;
END_VAR

bValid := TRUE;
r.rows := n;
r.cols := n;
FOR i := 0 TO 63 DO
    FOR j := 0 TO 63 DO
        r.data[i, j] := 0.0;
    END_FOR;
END_FOR;

IF (n = 0) OR (n > 64) THEN
    bValid := FALSE;
ELSE
    FOR i := 0 TO 63 DO
        IF i < n THEN
            FOR j := 0 TO 63 DO
                IF j < n THEN
                    r.data[i, j] := (m.data[i, j] + m.data[j, i]) * 0.5;
                END_IF;
            END_FOR;
        END_IF;
    END_FOR;
END_IF;

FC_DL_MatrixSymmetrize := bValid;
END_FUNCTION
