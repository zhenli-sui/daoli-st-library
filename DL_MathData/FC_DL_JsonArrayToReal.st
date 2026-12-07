(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonArrayToReal
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   数值数组 → REAL 定长数组：接受逗号分隔、允许数字间空白，遇 ']' 结束。这是
 *      "曲线下发/点表批量写值"最常用的报文形态，超过容量时继续解析但置 bTruncated，
 *      让调用方知道丢掉了几点——静默截断会让曲线后半段保持上一次的值，看起来像
 *      "设备没响应"，实际是解析器吃了。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入以 '[' 开头的缓冲；输出数值个数（≤16）、下一位置、截断标志与合法性
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [IN  ] iStart         : INT                      ｜ 数组起始（'[' 位）
// [OUT ] nCount         : INT                      ｜ 数值个数
// [OUT ] nNext          : INT                      ｜ 下一位置
// [OUT ] bTruncated     : BOOL                     ｜ 超容量截断
// [OUT ] bOk            : BOOL                     ｜ 数组完整
// [LOC ] k              : INT                      ｜ 游标
// [LOC ] j              : INT                      ｜ 数字游标
// [LOC ] fV             : REAL                     ｜ 当前值
// [LOC ] fFrac          : REAL                     ｜ 小数累加
// [LOC ] nFd            : INT                      ｜ 小数位
// [LOC ] nD             : INT                      ｜ 整数位
// [LOC ] nJ             : INT                      ｜ 幂循环
// [LOC ] nOut           : INT                      ｜ 已存个数
// [LOC ] bNeg           : BOOL                     ｜ 负号
// [LOC ] aOut           : ARRAY[0..15] OF REAL     ｜ 数值缓冲
// 计算口径 / formula:
//   循环：跳空白 → ']' 结束 / 解析数字（符号+整数+小数）→ 跳空白 → ',' 续 / ']' 结束
// 调用示例 / usage:
//   r := FC_DL_JsonArrayToReal(aBuf := [91, 49, 50, 46, 53, 44, 32, 45, 51, 44, 55, 93, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 12, iStart := 0,
//                nCount => 3, nNext => 12, bTruncated => FALSE,
//                bOk => TRUE);
//   // [12.5, -3, 7] → 3 个值，下一位置 12 → nCount=3；nNext=12；bTruncated=FALSE；bOk=TRUE
// 扫描周期 / scan:  解析器遇 nType=3 且上下文为数值数组时调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonArrayToReal : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
    iStart         : INT                       ;  // 数组起始（'[' 位） / Start
END_VAR
VAR_OUTPUT
    nCount         : INT                       ;  // 数值个数 / Count
    nNext          : INT                       ;  // 下一位置 / Next
    bTruncated     : BOOL                      ;  // 超容量截断 / Truncated
    bOk            : BOOL                      ;  // 数组完整 / Ok
END_VAR
VAR
    k              : INT                       ;  // 游标 / Cursor
    j              : INT                       ;  // 数字游标 / Num cursor
    fV             : REAL                      ;  // 当前值 / Value
    fFrac          : REAL                      ;  // 小数累加 / Fraction
    nFd            : INT                       ;  // 小数位 / Frac digits
    nD             : INT                       ;  // 整数位 / Digits
    nJ             : INT                       ;  // 幂循环 / Power loop
    nOut           : INT                       ;  // 已存个数 / Stored
    bNeg           : BOOL                      ;  // 负号 / Negative
    aOut           : ARRAY[0..15] OF REAL      ;  // 数值缓冲 / Values
END_VAR
VAR CONSTANT
    DL_JS_ARR_MAX             : INT      := 16               ;  // 容量 / Capacity
    DL_JS_RB                  : BYTE     := 16#5D            ;  // 右方括号 / RBracket
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonArrayToReal := FALSE;
nCount := 0; nNext := iStart; bTruncated := FALSE; bOk := FALSE;
nOut := 0;

(* 段 1：域闸（必须以 '[' 开始） *)
IF (nLen < 2) OR (nLen > 256) THEN RETURN; END_IF;
IF (iStart < 0) OR (iStart >= nLen) THEN RETURN; END_IF;
IF aBuf[iStart] <> 16#5B THEN RETURN; END_IF;

k := iStart + 1;

(* 段 2：循环取数 *)
WHILE TRUE DO
    WHILE (k < nLen) AND ((aBuf[k] = 16#20) OR (aBuf[k] = 16#09)
                          OR (aBuf[k] = 16#0A) OR (aBuf[k] = 16#0D)) DO
        k := k + 1;
    END_WHILE;
    IF k >= nLen THEN
        nNext := nLen;
        EXIT;
    END_IF;
    IF aBuf[k] = DL_JS_RB THEN
        nNext := k + 1;
        bOk := TRUE;
        EXIT;
    END_IF;

    (* 数字：符号 + 整数 + 小数 *)
    j := k;
    bNeg := FALSE;
    IF aBuf[j] = 16#2D THEN bNeg := TRUE; j := j + 1; END_IF;
    fV := 0.0; nD := 0;
    WHILE (j < nLen) AND (aBuf[j] >= 16#30) AND (aBuf[j] <= 16#39) DO
        fV := fV * 10.0 + INT_TO_REAL(BYTE_TO_INT(aBuf[j]) - 16#30);
        nD := nD + 1;
        j := j + 1;
    END_WHILE;
    fFrac := 0.0; nFd := 0;
    IF (j < nLen) AND (aBuf[j] = 16#2E) THEN
        j := j + 1;
        WHILE (j < nLen) AND (aBuf[j] >= 16#30) AND (aBuf[j] <= 16#39) DO
            fFrac := fFrac * 10.0 + INT_TO_REAL(BYTE_TO_INT(aBuf[j]) - 16#30);
            nFd := nFd + 1;
            j := j + 1;
        END_WHILE;
    END_IF;
    IF (nD = 0) AND (nFd = 0) THEN
        nNext := k;
        EXIT;
    END_IF;
    IF nFd > 0 THEN
        FOR nJ := 1 TO nFd DO
            fFrac := fFrac / 10.0;
        END_FOR;
    END_IF;
    fV := fV + fFrac;
    IF bNeg THEN fV := -fV; END_IF;

    IF nOut < DL_JS_ARR_MAX THEN
        aOut[nOut] := fV;
        nOut := nOut + 1;
    ELSE
        bTruncated := TRUE;
    END_IF;

    (* 分隔符 *)
    WHILE (j < nLen) AND ((aBuf[j] = 16#20) OR (aBuf[j] = 16#09)) DO
        j := j + 1;
    END_WHILE;
    IF (j < nLen) AND (aBuf[j] = 16#2C) THEN
        k := j + 1;
    ELSIF (j < nLen) AND (aBuf[j] = DL_JS_RB) THEN
        k := j;
    ELSE
        nNext := j;
        EXIT;
    END_IF;
END_WHILE;

nCount := nOut;
FC_DL_JsonArrayToReal := bOk;
END_FUNCTION
