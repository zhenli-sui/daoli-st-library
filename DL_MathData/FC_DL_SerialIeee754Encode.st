(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialIeee754Encode
 * 类型 (Type)           : FC（通信：REAL → IEEE754 单精度位域，最近偶数舍入）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 把内部 REAL 发到只认 binary32 的对端时，必须自己完成
 *                         ①规格化 ②就近取偶（round-half-to-even）③溢出饱和为
 *                         无穷 ④欠位落入非规格化 ⑤把位域拼成 32 位字。直接用
 *                         平台"隐式转换"会有两个后果：不同 CPU 的舍入方向不一致
 *                         （同一设定值在不同批次设备间差 1 ULP，对端判断阈值就抖），
 *                         以及下溢时被静默刷成 0 而无人知晓。本件把每一步显式化，
 *                         并输出 bExact 表示"是否可被 binary32 精确表示"。
 *                         现场价值：跨平台报文一致，且下溢可被看见。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 754-2019 第 4.3 节
 *                         （roundTiesToEven 舍入属性）与第 3.3 节 binary32 位域
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 仅处理有限与非有限两类输入；±0 统一编码为 +0（符号零
 *                         在通信侧无工程意义，会被对端当"等于 0 处理"）。非规格化
 *                         结果照常输出（不刷零），欠位情况由 nClass=1 表达。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rIn        : REAL  ｜ 待编码值
// [OUT  ] dwBits     : DWORD ｜ 32 位 binary32 位域
// [OUT  ] nClass     : INT   ｜ 0 零 1 非规格化 2 规格化 3 溢出为无穷 4 NaN 输入
// [OUT  ] bExact     : BOOL  ｜ 值可被 binary32 精确表示（无舍入损失）
// [OUT  ] nExpField  : INT   ｜ 实际写入的阶码字段 0~255
// [OUT  ] diMantissa : DINT  ｜ 实际写入的 23 位尾数
// [OUT  ] bValid     : BOOL  ｜ 编码可交付（NaN 输入时 FALSE）
// 调用示例 / usage: nRc := FC_DL_SerialIeee754Encode(rIn := rSetFlow,
//     dwBits => dwTx, nClass => nCls, bExact => bExact, nExpField => nEf,
//     diMantissa => diMan, bValid => bOk);
//   IF bOk AND NOT bExact THEN 记"设定值超出对端表示精度" END_IF
//   IF nCls = 3 THEN 拒绝下发并提示"数值超出 binary32 量程" END_IF
// 扫描周期 / scan:   纯函数；下发报文前调用，最多 2 个 WHILE 循环（各 ≤200 次）
// 运行环境 / env:   IEC 61131-3 标准 ST；WHILE + 整↔实转换即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialIeee754Encode : INT
VAR_INPUT
    rIn : REAL;
END_VAR
VAR_OUTPUT
    dwBits     : DWORD;
    nClass     : INT;
    bExact     : BOOL;
    nExpField  : INT;
    diMantissa : DINT;
    bValid     : BOOL;
END_VAR
VAR
    rAbs   : REAL;
    rMan   : REAL;
    rDelta : REAL;
    nE     : INT;
    nMan   : DINT;
    bNeg   : BOOL;
END_VAR

FC_DL_SerialIeee754Encode := 0;
dwBits := 0;
nClass := 0;
bExact := FALSE;
nExpField := 0;
diMantissa := 0;
bValid := FALSE;

(* 1) NaN 输入：自反比较为假即 NaN（IEC 语义下 NaN <> NaN 成立） *)
IF rIn <> rIn THEN
    nClass := 4;
    dwBits := 16#7FC00000;
    nExpField := 255;
    bValid := FALSE;
    FC_DL_SerialIeee754Encode := 2;
    RETURN;
END_IF

bNeg := (rIn < 0.0);
rAbs := ABS(rIn);

(* 2) 零：统一为 +0，符号零不下发 *)
IF rAbs = 0.0 THEN
    dwBits := 0;
    nClass := 0;
    bExact := TRUE;
    bValid := TRUE;
    RETURN;
END_IF

(* 3) 规格化：把 rAbs 归到 [1,2)，nE 记实际阶 *)
nE := 0;
WHILE (rAbs >= 2.0) AND (nE < 200) DO
    rAbs := rAbs / 2.0;
    nE := nE + 1;
END_WHILE
WHILE (rAbs < 1.0) AND (nE > -200) DO
    rAbs := rAbs * 2.0;
    nE := nE - 1;
END_WHILE

IF nE > 127 THEN
    (* 4a) 溢出：饱和为无穷，绝不回绕成负数 *)
    nClass := 3;
    dwBits := 16#7F800000;
    IF bNeg THEN
        dwBits := dwBits OR 16#80000000;
    END_IF
    nExpField := 255;
    bValid := TRUE;
    FC_DL_SerialIeee754Encode := 3;
    RETURN;
END_IF

IF nE < -126 THEN
    (* 4b) 欠位区间：按非规格化表示，尾数 = 值 / 2^-149 *)
    rMan := rAbs * EXPT(2.0, INT_TO_REAL(nE + 149));
    nExpField := 0;
    nClass := 1;
ELSE
    rMan := (rAbs - 1.0) * 8388608.0;
    nExpField := nE + 127;
    nClass := 2;
END_IF

(* 5) 就近取偶：先截断，再看小数部分 *)
nMan := REAL_TO_DINT(rMan);
rDelta := rMan - DINT_TO_REAL(nMan);
IF rDelta > 0.5 THEN
    nMan := nMan + 1;
ELSIF rDelta = 0.5 THEN
    IF (nMan MOD 2) <> 0 THEN
        nMan := nMan + 1;
    END_IF
END_IF

(* 6) 进位溢出到下一阶（8388608 即 2^23，尾数域容不下） *)
IF nMan >= 8388608 THEN
    nMan := 0;
    nExpField := nExpField + 1;
    IF nExpField >= 255 THEN
        nClass := 3;
        dwBits := 16#7F800000;
        IF bNeg THEN
            dwBits := dwBits OR 16#80000000;
        END_IF
        nExpField := 255;
        bValid := TRUE;
        FC_DL_SerialIeee754Encode := 3;
        RETURN;
    END_IF
    IF nExpField = 1 THEN
        nClass := 1;
    END_IF
END_IF

(* 7) 拼位域 *)
dwBits := SHL(INT_TO_DWORD(nExpField), 23) OR DINT_TO_DWORD(nMan);
IF bNeg THEN
    dwBits := dwBits OR 16#80000000;
END_IF
diMantissa := nMan;
bExact := (rDelta = 0.0);
bValid := TRUE;

END_FUNCTION
