(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonBraceBalanceCheck
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   全串括号配平与最大嵌套深度校验：花括号与方括号分别计数，引号内的括号不参与
 *      （字符串里放 '{' 是合法的），反斜杠转义时引号不结束字符串。深度先减后判负，
 *      能在第一个多余的 } 处定位错误而不是等到末尾"总数相等"就放行——总数相等但
 *      顺序错（}{）的报文，很多实现会误判通过。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入整段缓冲；输出配平结果、最大深度、首个错误位置（无错时为 nLen）
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [OUT ] bBalanced      : BOOL                     ｜ 配平通过
// [OUT ] nMaxDepth      : INT                      ｜ 最大嵌套深度
// [OUT ] nErrPos        : INT                      ｜ 首个错误位置
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] k              : INT                      ｜ 扫描游标
// [LOC ] nDepth         : INT                      ｜ 当前深度
// [LOC ] nCo            : INT                      ｜ { 计数
// [LOC ] nCc            : INT                      ｜ } 计数
// [LOC ] nAo            : INT                      ｜ [ 计数
// [LOC ] nAc            : INT                      ｜ ] 计数
// [LOC ] nErr           : INT                      ｜ 错误位置哨兵
// [LOC ] bIn            : BOOL                     ｜ 串内标志
// [LOC ] bEsc           : BOOL                     ｜ 转义标志
// 计算口径 / formula:
//   引号外：{ [ 深度+1 且计数；} ] 深度−1，深度<0 记错位；配平 = 四种计数相等 且 终深度 0 且 无错 且 未停在串中
// 调用示例 / usage:
//   r := FC_DL_JsonBraceBalanceCheck(aBuf := [123, 34, 97, 34, 58, 91, 49, 44, 50, 93, 125, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 11, bBalanced => TRUE,
//                nMaxDepth => 2, nErrPos => 11, bOk => TRUE);
//   // '{"a":[1,2]}' 配平通过，最大深度 2 → bBalanced=TRUE；nMaxDepth=2；nErrPos=11；bOk=TRUE
// 扫描周期 / scan:  每条报文接收后先跑一次（预检），无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonBraceBalanceCheck : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
END_VAR
VAR_OUTPUT
    bBalanced      : BOOL                      ;  // 配平通过 / Balanced
    nMaxDepth      : INT                       ;  // 最大嵌套深度 / Max depth
    nErrPos        : INT                       ;  // 首个错误位置 / Error position
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    k              : INT                       ;  // 扫描游标 / Cursor
    nDepth         : INT                       ;  // 当前深度 / Depth
    nCo            : INT                       ;  // { 计数 / Curly open
    nCc            : INT                       ;  // } 计数 / Curly close
    nAo            : INT                       ;  // [ 计数 / Array open
    nAc            : INT                       ;  // ] 计数 / Array close
    nErr           : INT                       ;  // 错误位置哨兵 / Err sentinel
    bIn            : BOOL                      ;  // 串内标志 / In string
    bEsc           : BOOL                      ;  // 转义标志 / Escaped
END_VAR
VAR CONSTANT
    DL_JS_DEPTH_MAX           : INT      := 32               ;  // 允许最大深度 / Depth cap
    DL_JS_QUOTE               : BYTE     := 16#22            ;  // 双引号 / Quote
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonBraceBalanceCheck := FALSE;
bBalanced := FALSE; nMaxDepth := 0; nErrPos := nLen; bOk := FALSE;
nDepth := 0; nCo := 0; nCc := 0; nAo := 0; nAc := 0; nErr := -1;
bIn := FALSE; bEsc := FALSE;

(* 段 1：域闸 *)
IF (nLen < 1) OR (nLen > 256) THEN RETURN; END_IF;

(* 段 2：单遍扫描 *)
FOR k := 0 TO nLen - 1 DO
    IF bIn THEN
        IF bEsc THEN
            bEsc := FALSE;
        ELSIF aBuf[k] = 16#5C THEN
            bEsc := TRUE;
        ELSIF aBuf[k] = DL_JS_QUOTE THEN
            bIn := FALSE;
        END_IF;
    ELSE
        IF aBuf[k] = DL_JS_QUOTE THEN
            bIn := TRUE;
        ELSIF aBuf[k] = 16#7B THEN
            nCo := nCo + 1; nDepth := nDepth + 1;
            IF nDepth > nMaxDepth THEN nMaxDepth := nDepth; END_IF;
        ELSIF aBuf[k] = 16#7D THEN
            nCc := nCc + 1; nDepth := nDepth - 1;
            IF (nDepth < 0) AND (nErr < 0) THEN nErr := k; END_IF;
        ELSIF aBuf[k] = 16#5B THEN
            nAo := nAo + 1; nDepth := nDepth + 1;
            IF nDepth > nMaxDepth THEN nMaxDepth := nDepth; END_IF;
        ELSIF aBuf[k] = 16#5D THEN
            nAc := nAc + 1; nDepth := nDepth - 1;
            IF (nDepth < 0) AND (nErr < 0) THEN nErr := k; END_IF;
        END_IF;
    END_IF;
END_FOR;

(* 段 3：错误位置与结论（深度超限按错误处理） *)
IF nErr >= 0 THEN
    nErrPos := nErr;
ELSIF nDepth > DL_JS_DEPTH_MAX THEN
    nErrPos := nLen;
END_IF;

bBalanced := (nCo = nCc) AND (nAo = nAc) AND (nDepth = 0)
             AND (nErr < 0) AND (NOT bIn) AND (nMaxDepth <= DL_JS_DEPTH_MAX);
bOk := TRUE;
FC_DL_JsonBraceBalanceCheck := bBalanced;
END_FUNCTION
