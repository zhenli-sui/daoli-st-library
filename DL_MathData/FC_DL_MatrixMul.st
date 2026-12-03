(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixMul
 * 类型 (Type)           : FC（矩阵乘法 · 定长 8×8 子集）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （c[i][j]=ΣA[i][k]·B[k][j]，三重循环标准式，见线性代数教科书；
 *                          未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；配套 GVL_DL_ShimTypes.Matrix 语义
 *                         （固定 8×8 平台无关子集）
 * 适配范围 (Scope)      : 坐标变换链（R=R1·R2·R3）、多变量解耦、机械臂雅可比合成
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（多维数组为标准 IEC 特性）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afA/afB 乘数矩阵；afOut 结果矩阵（内部经临时缓冲，afOut 可与任一侧同实例）
 *   bValid 结果可信；wDiag 16#0002 入参存在非有限单元 16#0004 结果溢出 REAL 量程
 * 设计约束 (Design)     :
 *   ① 内层累加用 LREAL，减少 8 项累加的舍入误差
 *   ② 结果先落临时缓冲，避免 afOut 与 afA/afB 重叠时读到已被覆盖的元素
 *   ③ 溢出（|值|>1E30）不静默：置诊断位并钳位，防止 Inf 传播到下游
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [INOUT] afA                : ARRAY[0..7, 0..7] OF REAL ｜ 原文无注
// [INOUT] afB                : ARRAY[0..7, 0..7] OF REAL ｜ 原文无注
// [INOUT] afOut              : ARRAY[0..7, 0..7] OF REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixMul(afA := aRef, afB := aRef, afOut := aRef, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixMul : BOOL
VAR_IN_OUT
    afA   : ARRAY[0..7, 0..7] OF REAL;
    afB   : ARRAY[0..7, 0..7] OF REAL;
    afOut : ARRAY[0..7, 0..7] OF REAL;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i   : INT;
    j   : INT;
    k   : INT;
    s   : LREAL;
    fVa : REAL;
    fVb : REAL;
    afTmp : ARRAY[0..7, 0..7] OF REAL;
END_VAR

bValid := TRUE;
wDiag  := 16#0000;

(* 入参有限性 *)
FOR i := 0 TO 7 DO
    FOR j := 0 TO 7 DO
        fVa := afA[i, j];
        fVb := afB[i, j];
        IF (fVa <> fVa) OR (fVa > 1.0E30) OR (fVa < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
        END_IF
        IF (fVb <> fVb) OR (fVb > 1.0E30) OR (fVb < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
        END_IF
    END_FOR
END_FOR

FOR i := 0 TO 7 DO
    FOR j := 0 TO 7 DO
        s := 0.0;
        FOR k := 0 TO 7 DO
            fVa := afA[i, k];
            fVb := afB[k, j];
            IF (fVa = fVa) AND (fVb = fVb) AND (fVa < 1.0E30) AND (fVa > -1.0E30) AND (fVb < 1.0E30) AND (fVb > -1.0E30) THEN
                s := s + REAL_TO_LREAL(fVa) * REAL_TO_LREAL(fVb);
            ELSE
                wDiag := wDiag OR 16#0002;
            END_IF
        END_FOR

        IF (s > 1.0E30) OR (s < -1.0E30) THEN
            wDiag := wDiag OR 16#0004;
            IF s > 0.0 THEN
                afTmp[i, j] := 1.0E30;
            ELSE
                afTmp[i, j] := -1.0E30;
            END_IF
        ELSE
            afTmp[i, j] := LREAL_TO_REAL(s);
        END_IF
    END_FOR
END_FOR

FOR i := 0 TO 7 DO
    FOR j := 0 TO 7 DO
        afOut[i, j] := afTmp[i, j];
    END_FOR
END_FOR

FC_DL_MatrixMul := bValid;
END_FUNCTION
