(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixTranspose
 * 类型 (Type)           : FC（矩阵转置 · 定长 8×8）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （方阵转置标准定义 b[i][j]=a[j][i]；未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；配套 GVL_DL_ShimTypes.Matrix 语义
 *                         （固定 8×8 平台无关子集，非 FULL 型 Matrix）
 * 适配范围 (Scope)      : 坐标系变换、标定矩阵求逆前的预处理、
 *                         多变量解耦矩阵整理
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（多维数组为标准 IEC 特性）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afIn 源矩阵；afOut 转置结果（可传同一实例做原地转置，内部经临时缓冲）
 *   bValid 入参是否合法；wDiag 16#0002 存在非有限单元
 * 设计约束 (Design)     :
 *   ① 先写入内部临时缓冲再整体搬出，允许 afIn 与 afOut 指向同一矩阵
 *   ② 固定方阵 8×8，维度在类型里静态表达，不做运行时维数检查
 *   ③ 非有限单元照实搬移但置诊断位（转置本身不改变数值）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [INOUT] afIn               : ARRAY[0..7, 0..7] OF REAL ｜ 原文无注
// [INOUT] afOut              : ARRAY[0..7, 0..7] OF REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixTranspose(afIn := aRef, afOut := aRef, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixTranspose : BOOL
VAR_IN_OUT
    afIn  : ARRAY[0..7, 0..7] OF REAL;
    afOut : ARRAY[0..7, 0..7] OF REAL;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i : INT;
    j : INT;
    fT : REAL;
    afTmp : ARRAY[0..7, 0..7] OF REAL;
END_VAR

bValid := TRUE;
wDiag  := 16#0000;

FOR i := 0 TO 7 DO
    FOR j := 0 TO 7 DO
        fT := afIn[i, j];
        afTmp[j, i] := fT;
        IF (fT <> fT) OR (fT > 1.0E30) OR (fT < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
        END_IF
    END_FOR
END_FOR

FOR i := 0 TO 7 DO
    FOR j := 0 TO 7 DO
        afOut[i, j] := afTmp[i, j];
    END_FOR
END_FOR

FC_DL_MatrixTranspose := bValid;
END_FUNCTION
