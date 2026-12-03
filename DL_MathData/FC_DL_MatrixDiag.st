(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixDiag
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 取 n×n 矩阵主对角线元素到定长数组（特征值粗判、迹/稳定性
 *                         初筛的前置运算）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开数学定义 matrix diagonal（线性代数标准定义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 依赖 DL_Base/GVL_DL_ShimTypes
 *                         的 Matrix DUT（rows/cols/data[0..63,0..63]），编译单元须并入
 *                         shim 层（bundle 模式）
 * 接口约定 (Contract)   : n>64 或 n=0 时 bValid=FALSE；未用元素清零
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 取 n×n 矩阵主对角线元素到定长数组（特征值粗判、迹/稳定性
// [IN   ] m                  : Matrix ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixDiag(m := stTmp, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixDiag : BOOL
VAR_INPUT
    m : Matrix;
    n : UINT;                                  (* 方阵维数 *)
END_VAR
VAR_OUTPUT
    pDiag  : ARRAY[0..63] OF LREAL;            (* 对角线元素 *)
    bValid : BOOL;
END_VAR
VAR
    i : UINT;
END_VAR

bValid := TRUE;
FOR i := 0 TO 63 DO
    pDiag[i] := 0.0;
END_FOR;

IF (n = 0) OR (n > 64) THEN
    bValid := FALSE;
ELSE
    FOR i := 0 TO 63 DO
        IF i < n THEN
            pDiag[i] := m.data[i, i];
        END_IF;
    END_FOR;
END_IF;

FC_DL_MatrixDiag := bValid;
END_FUNCTION
