(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonTokenScan
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   单 token 词法扫描：调用方先把游标跳到非空白处（见 JsonWhitespaceSkip），本件
 *      识别结构符、字符串、数字、字面量四类，返回类型码与起止偏移（End 为开区间）。
 *      字符串必须处理反斜杠转义——`\"` 里的引号不结束字符串，漏判会让后面整段
 *      报文的括号配对全错，这是手写 JSON 解析器最常见的第一个 bug。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入缓冲/长度/起始位置；输出类型码（0 错 1..6 结构符 7 串 8 数 9 字面量）、起止偏移
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [IN  ] iStart         : INT                      ｜ 起始位置（非空白）
// [OUT ] nType          : INT                      ｜ 类型码
// [OUT ] nBegin         : INT                      ｜ 起始偏移
// [OUT ] nEnd           : INT                      ｜ 结束偏移（不含）
// [OUT ] bOk            : BOOL                     ｜ 扫描成功
// [LOC ] k              : INT                      ｜ 扫描游标
// 计算口径 / formula:
//   按首字节分派：{ } [ ] : , 为单字节结构符；" 起串扫到未转义引号；-或数字起数；t/f/n 起字面量
// 调用示例 / usage:
//   r := FC_DL_JsonTokenScan(aBuf := [32, 34, 118, 34, 58, 45, 49, 50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 8, iStart := 1,
//                nType => 7, nBegin => 1, nEnd => 4,
//                bOk => TRUE);
//   // 位置 1 为 '"'：nType=7，串结束于 4（不含），nEnd=4 → nType=7；nBegin=1；nEnd=4；bOk=TRUE
// 扫描周期 / scan:  解析器主循环逐 token 调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonTokenScan : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
    iStart         : INT                       ;  // 起始位置（非空白） / Start
END_VAR
VAR_OUTPUT
    nType          : INT                       ;  // 类型码 / Type
    nBegin         : INT                       ;  // 起始偏移 / Begin
    nEnd           : INT                       ;  // 结束偏移（不含） / End
    bOk            : BOOL                      ;  // 扫描成功 / Ok
END_VAR
VAR
    k              : INT                       ;  // 扫描游标 / Cursor
END_VAR
VAR CONSTANT
    DL_JS_QUOTE               : BYTE     := 16#22            ;  // 双引号 / Quote
    DL_JS_ESC                 : BYTE     := 16#5C            ;  // 反斜杠 / Backslash
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonTokenScan := FALSE;
nType := 0; nBegin := iStart; nEnd := iStart; bOk := FALSE;

(* 段 1：域闸 *)
IF (nLen < 1) OR (nLen > 256) THEN RETURN; END_IF;
IF (iStart < 0) OR (iStart >= nLen) THEN RETURN; END_IF;

nBegin := iStart;

(* 段 2：单字节结构符 *)
IF aBuf[iStart] = 16#7B THEN nType := 1; nEnd := iStart + 1; bOk := TRUE; RETURN; END_IF;
IF aBuf[iStart] = 16#7D THEN nType := 2; nEnd := iStart + 1; bOk := TRUE; RETURN; END_IF;
IF aBuf[iStart] = 16#5B THEN nType := 3; nEnd := iStart + 1; bOk := TRUE; RETURN; END_IF;
IF aBuf[iStart] = 16#5D THEN nType := 4; nEnd := iStart + 1; bOk := TRUE; RETURN; END_IF;
IF aBuf[iStart] = 16#3A THEN nType := 5; nEnd := iStart + 1; bOk := TRUE; RETURN; END_IF;
IF aBuf[iStart] = 16#2C THEN nType := 6; nEnd := iStart + 1; bOk := TRUE; RETURN; END_IF;

(* 段 3：字符串（转义跳两字节） *)
IF aBuf[iStart] = DL_JS_QUOTE THEN
    k := iStart + 1;
    WHILE k < nLen DO
        IF aBuf[k] = DL_JS_ESC THEN
            k := k + 2;
        ELSIF aBuf[k] = DL_JS_QUOTE THEN
            nType := 7; nEnd := k + 1; bOk := TRUE;
            FC_DL_JsonTokenScan := TRUE;
            RETURN;
        ELSE
            k := k + 1;
        END_IF;
    END_WHILE;
    nEnd := nLen;
    RETURN;
END_IF;

(* 段 4：数字（含 + - . e E 的松散集合，严格校验交给 NumberParse） *)
IF (aBuf[iStart] = 16#2D) OR ((aBuf[iStart] >= 16#30) AND (aBuf[iStart] <= 16#39)) THEN
    k := iStart;
    WHILE k < nLen DO
        IF ((aBuf[k] >= 16#30) AND (aBuf[k] <= 16#39))
           OR (aBuf[k] = 16#2B) OR (aBuf[k] = 16#2D)
           OR (aBuf[k] = 16#2E) OR (aBuf[k] = 16#45) OR (aBuf[k] = 16#65) THEN
            k := k + 1;
        ELSE
            EXIT;
        END_IF;
    END_WHILE;
    nType := 8; nEnd := k; bOk := TRUE;
    FC_DL_JsonTokenScan := TRUE;
    RETURN;
END_IF;

(* 段 5：字面量 true/false/null *)
IF (aBuf[iStart] = 16#74) OR (aBuf[iStart] = 16#66) OR (aBuf[iStart] = 16#6E) THEN
    k := iStart;
    WHILE k < nLen DO
        IF (aBuf[k] >= 16#61) AND (aBuf[k] <= 16#7A) THEN
            k := k + 1;
        ELSE
            EXIT;
        END_IF;
    END_WHILE;
    nType := 9; nEnd := k; bOk := TRUE;
    FC_DL_JsonTokenScan := TRUE;
    RETURN;
END_IF;

(* 段 6：非法首字节 —— 保持 nType=0，不猜测 *)
END_FUNCTION
