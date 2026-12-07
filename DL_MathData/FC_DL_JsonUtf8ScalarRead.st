(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonUtf8ScalarRead
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   从字节流读一个 UTF-8 标量：按首字节判长度（C2..DF 两字节、E0..EF 三字节、
 *      F0..F4 四字节），续字节必须是 80..BF。首字节 0xC0/0xC1（超长编码）与 F5 以上
 *      （超出 U+10FFFF）直接判非法——按 RFC 3629 这些序列永远不该出现，放过它们会让
 *      后续偏移错位。非法时返回替换码点 U+FFFD 并只前进 1 字节，保证不卡死。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入缓冲/长度/起始位置；输出码点、消费字节数、非法标志
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [IN  ] iStart         : INT                      ｜ 起始位置
// [OUT ] nCode          : DINT                     ｜ 码点
// [OUT ] nNext          : INT                      ｜ 下一位置
// [OUT ] bInvalid       : BOOL                     ｜ 非法序列
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] b0             : INT                      ｜ 首字节
// [LOC ] nNeed          : INT                      ｜ 续字节数
// [LOC ] k              : INT                      ｜ 续字节游标
// [LOC ] c              : INT                      ｜ 续字节值
// [LOC ] dCp            : DINT                     ｜ 码点累加
// 计算口径 / formula:
//   首字节分段定长度与初值；续字节 (b&0x3F) 左移 6 位累加；任一步非法 → U+FFFD 且只前进 1 字节
// 调用示例 / usage:
//   r := FC_DL_JsonUtf8ScalarRead(aBuf := [230, 184, 169, 229, 186, 166, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 6, iStart := 0,
//                nCode => 28201, nNext => 3, bInvalid => FALSE,
//                bOk => TRUE);
//   // E6 B8 A9 → 码点 28201（U+6E29 '温'），下一位置 3 → nCode=28201；nNext=3；bInvalid=FALSE；bOk=TRUE
// 扫描周期 / scan:  字符串解码的宽字符分支调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonUtf8ScalarRead : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
    iStart         : INT                       ;  // 起始位置 / Start
END_VAR
VAR_OUTPUT
    nCode          : DINT                      ;  // 码点 / Code point
    nNext          : INT                       ;  // 下一位置 / Next
    bInvalid       : BOOL                      ;  // 非法序列 / Invalid
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    b0             : INT                       ;  // 首字节 / First byte
    nNeed          : INT                       ;  // 续字节数 / Continuation
    k              : INT                       ;  // 续字节游标 / Cursor
    c              : INT                       ;  // 续字节值 / Byte value
    dCp            : DINT                      ;  // 码点累加 / Accumulate
END_VAR
VAR CONSTANT
    DL_JS_REPLACEMENT         : DINT     := 65533            ;  // 替换码点 U+FFFD / Replacement
    DL_JS_TWO_MIN             : INT      := 194              ;  // 两字节下限 0xC2 / 2B min
    DL_JS_TWO_MAX             : INT      := 223              ;  // 两字节上限 0xDF / 2B max
    DL_JS_FOUR_MAX            : INT      := 244              ;  // 四字节上限 0xF4 / 4B max
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonUtf8ScalarRead := FALSE;
nCode := 0; nNext := iStart; bInvalid := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF (nLen < 1) OR (nLen > 256) THEN RETURN; END_IF;
IF (iStart < 0) OR (iStart >= nLen) THEN RETURN; END_IF;

b0 := BYTE_TO_INT(aBuf[iStart]);

(* 段 2：单字节 ASCII *)
IF b0 < 16#80 THEN
    nCode := b0;
    nNext := iStart + 1;
    bOk := TRUE;
    FC_DL_JsonUtf8ScalarRead := TRUE;
    RETURN;
END_IF;

(* 段 3：定长度与初值（0xC0/0xC1 与 >0xF4 非法） *)
IF (b0 >= DL_JS_TWO_MIN) AND (b0 <= DL_JS_TWO_MAX) THEN
    nNeed := 1;
    dCp := b0 - 16#C0;
ELSIF (b0 >= 16#E0) AND (b0 <= 16#EF) THEN
    nNeed := 2;
    dCp := b0 - 16#E0;
ELSIF (b0 >= 16#F0) AND (b0 <= DL_JS_FOUR_MAX) THEN
    nNeed := 3;
    dCp := b0 - 16#F0;
ELSE
    nCode := DL_JS_REPLACEMENT;
    nNext := iStart + 1;
    bInvalid := TRUE;
    bOk := TRUE;
    FC_DL_JsonUtf8ScalarRead := FALSE;
    RETURN;
END_IF;

(* 段 4：续字节校验与累加 *)
IF (iStart + nNeed) >= nLen THEN
    nCode := DL_JS_REPLACEMENT;
    nNext := nLen;
    bInvalid := TRUE;
    bOk := TRUE;
    FC_DL_JsonUtf8ScalarRead := FALSE;
    RETURN;
END_IF;

FOR k := 1 TO nNeed DO
    c := BYTE_TO_INT(aBuf[iStart + k]);
    IF (c < 16#80) OR (c > 16#BF) THEN
        nCode := DL_JS_REPLACEMENT;
        nNext := iStart + 1;
        bInvalid := TRUE;
        bOk := TRUE;
        FC_DL_JsonUtf8ScalarRead := FALSE;
        RETURN;
    END_IF;
    dCp := (dCp * 64) + (c - 16#80);
END_FOR;

nCode := dCp;
nNext := iStart + nNeed + 1;
bOk := TRUE;
FC_DL_JsonUtf8ScalarRead := TRUE;
END_FUNCTION
