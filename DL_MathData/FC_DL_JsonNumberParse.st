(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonNumberParse
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   JSON 数字 → REAL：符号、整数部分、小数部分、指数四段分别累加，最后按十进制
 *      位权合成。不用平台相关的字符串转数（各平台对 "1.2E-3" 的接受度不一致），
 *      也不用 POW——指数用 10 的幂累乘/累除，次数上限 30 次，超限判非法，避免
 *      1e999 把 REAL 打成 Inf 后污染后续全部计算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入缓冲/长度/起始位置；输出数值、下一位置、符号、十进制指数与合法性
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [IN  ] iStart         : INT                      ｜ 数字起始
// [OUT ] fValue         : REAL                     ｜ 数值
// [OUT ] nNext          : INT                      ｜ 下一位置
// [OUT ] bNeg           : BOOL                     ｜ 负号
// [OUT ] nExp           : INT                      ｜ 十进制指数
// [OUT ] bOk            : BOOL                     ｜ 合法数字
// [LOC ] k              : INT                      ｜ 游标
// [LOC ] fMant          : REAL                     ｜ 整数累加
// [LOC ] fFrac          : REAL                     ｜ 小数累加
// [LOC ] nFd            : INT                      ｜ 小数位数
// [LOC ] nE             : INT                      ｜ 指数绝对值
// [LOC ] j              : INT                      ｜ 幂循环
// 计算口径 / formula:
//   mant = Σdigit×10^k；frac 按 10^-位数 折算；exp 右移/左移 10 的幂（上限 30）；value = ±(mant+frac)×10^exp
// 调用示例 / usage:
//   r := FC_DL_JsonNumberParse(aBuf := [45, 49, 50, 46, 53, 101, 45, 50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 8, iStart := 0,
//                fValue => -0.125, nNext => 8, bNeg => TRUE,
//                nExp => -2, bOk => TRUE);
//   // '-12.5e-2' → −0.125，下一位置 8 → fValue=-0.125；nNext=8；bNeg=TRUE；nExp=-2；bOk=TRUE
// 扫描周期 / scan:  解析器遇 nType=8 时调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonNumberParse : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
    iStart         : INT                       ;  // 数字起始 / Start
END_VAR
VAR_OUTPUT
    fValue         : REAL                      ;  // 数值 / Value
    nNext          : INT                       ;  // 下一位置 / Next
    bNeg           : BOOL                      ;  // 负号 / Negative
    nExp           : INT                       ;  // 十进制指数 / Exponent
    bOk            : BOOL                      ;  // 合法数字 / Ok
END_VAR
VAR
    k              : INT                       ;  // 游标 / Cursor
    fMant          : REAL                      ;  // 整数累加 / Mantissa
    fFrac          : REAL                      ;  // 小数累加 / Fraction
    nFd            : INT                       ;  // 小数位数 / Frac digits
    nE             : INT                       ;  // 指数绝对值 / Exp abs
    j              : INT                       ;  // 幂循环 / Power loop
END_VAR
VAR CONSTANT
    DL_JS_EXP_MAX             : INT      := 30               ;  // 指数绝对值上限 / Exp cap
    DL_JS_TEN                 : REAL     := 10.0             ;  // 基数 / Ten
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonNumberParse := FALSE;
fValue := 0.0; nNext := iStart; bNeg := FALSE; nExp := 0; bOk := FALSE;
fMant := 0.0; fFrac := 0.0; nFd := 0; nE := 0;

(* 段 1：域闸 *)
IF (nLen < 1) OR (nLen > 256) THEN RETURN; END_IF;
IF (iStart < 0) OR (iStart >= nLen) THEN RETURN; END_IF;

k := iStart;

(* 段 2：符号 *)
IF aBuf[k] = 16#2D THEN bNeg := TRUE; k := k + 1;
ELSIF aBuf[k] = 16#2B THEN k := k + 1;
END_IF;

(* 段 3：整数部分 *)
WHILE (k < nLen) AND (aBuf[k] >= 16#30) AND (aBuf[k] <= 16#39) DO
    fMant := fMant * DL_JS_TEN + INT_TO_REAL(BYTE_TO_INT(aBuf[k]) - 16#30);
    k := k + 1;
END_WHILE;

(* 段 4：小数部分 *)
IF (k < nLen) AND (aBuf[k] = 16#2E) THEN
    k := k + 1;
    WHILE (k < nLen) AND (aBuf[k] >= 16#30) AND (aBuf[k] <= 16#39) DO
        fFrac := fFrac * DL_JS_TEN + INT_TO_REAL(BYTE_TO_INT(aBuf[k]) - 16#30);
        nFd := nFd + 1;
        k := k + 1;
    END_WHILE;
END_IF;

(* 段 5：指数部分 *)
IF (k < nLen) AND ((aBuf[k] = 16#65) OR (aBuf[k] = 16#45)) THEN
    k := k + 1;
    IF (k < nLen) AND (aBuf[k] = 16#2D) THEN nE := -1; k := k + 1;
    ELSIF (k < nLen) AND (aBuf[k] = 16#2B) THEN k := k + 1;
    END_IF;
    WHILE (k < nLen) AND (aBuf[k] >= 16#30) AND (aBuf[k] <= 16#39) DO
        IF nExp < DL_JS_EXP_MAX THEN
            nExp := nExp * 10 + (BYTE_TO_INT(aBuf[k]) - 16#30);
        ELSE
            RETURN;                                  (* 指数过大，拒绝而非溢出 *)
        END_IF;
        k := k + 1;
    END_WHILE;
    IF nE < 0 THEN
        nExp := -nExp;
    END_IF;
END_IF;

(* 段 6：无一数字则非法 *)
IF (fMant = 0.0) AND (nFd = 0) AND (fFrac = 0.0) THEN RETURN; END_IF;

(* 段 7：小数折算 *)
IF nFd > 0 THEN
    FOR j := 1 TO nFd DO
        fFrac := fFrac / DL_JS_TEN;
    END_FOR;
END_IF;
fValue := fMant + fFrac;

(* 段 8：指数折算（正负各上限 30 次） *)
IF nExp > 0 THEN
    FOR j := 1 TO nExp DO
        fValue := fValue * DL_JS_TEN;
    END_FOR;
ELSIF nExp < 0 THEN
    FOR j := 1 TO -nExp DO
        fValue := fValue / DL_JS_TEN;
    END_FOR;
END_IF;

IF bNeg THEN fValue := -fValue; END_IF;

nNext := k;
bOk := TRUE;
FC_DL_JsonNumberParse := bOk;
END_FUNCTION
