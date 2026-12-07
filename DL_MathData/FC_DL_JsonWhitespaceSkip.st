(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonWhitespaceSkip
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   从指定位置跳过 JSON 空白（空格 0x20、制表 0x09、换行 0x0A、回车 0x0D），
 *      返回下一个有效字节的位置。RFC 8259 只允许这四种空白，垂直制表/换页都必须
 *      报错而不是静默跳过——放过它们，后面所有偏移都会错位一格。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入字节缓冲、有效长度、起始位置；输出下一个非空白位置与是否到达末尾
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度 1..256
// [IN  ] iStart         : INT                      ｜ 起始位置
// [OUT ] nNext          : INT                      ｜ 下一有效位置
// [OUT ] bEof           : BOOL                     ｜ 已到末尾
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] k              : INT                      ｜ 扫描游标
// 计算口径 / formula:
//   i 自 start 递增，跳过 0x20/0x09/0x0A/0x0D；nNext = 首个非空白位置；nNext ≥ nLen 即 EOF
// 调用示例 / usage:
//   r := FC_DL_JsonWhitespaceSkip(aBuf := [32, 9, 123, 34, 107, 34, 58, 49, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 8, iStart := 0,
//                nNext => 2, bEof => FALSE, bOk => TRUE);
//   // 跳过 2 个空白，下一有效位置 2（'{'） → nNext=2；bEof=FALSE；bOk=TRUE
// 扫描周期 / scan:  解析器内部逐 token 调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonWhitespaceSkip : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 1..256 / Length
    iStart         : INT                       ;  // 起始位置 / Start
END_VAR
VAR_OUTPUT
    nNext          : INT                       ;  // 下一有效位置 / Next
    bEof           : BOOL                      ;  // 已到末尾 / EOF
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    k              : INT                       ;  // 扫描游标 / Cursor
END_VAR
VAR CONSTANT
    DL_JS_SP                  : BYTE     := 16#20            ;  // 空格 / Space
    DL_JS_TAB                 : BYTE     := 16#09            ;  // 制表 / Tab
    DL_JS_LF                  : BYTE     := 16#0A            ;  // 换行 / LF
    DL_JS_CR                  : BYTE     := 16#0D            ;  // 回车 / CR
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonWhitespaceSkip := FALSE;
nNext := 0; bEof := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF (nLen < 1) OR (nLen > 256) THEN RETURN; END_IF;
IF (iStart < 0) OR (iStart > nLen) THEN RETURN; END_IF;

(* 段 2：仅四种法定空白，越界即停 *)
k := iStart;
WHILE k < nLen DO
    IF (aBuf[k] = DL_JS_SP) OR (aBuf[k] = DL_JS_TAB)
       OR (aBuf[k] = DL_JS_LF) OR (aBuf[k] = DL_JS_CR) THEN
        k := k + 1;
    ELSE
        EXIT;
    END_IF;
END_WHILE;

nNext := k;
bEof := k >= nLen;
bOk := TRUE;
FC_DL_JsonWhitespaceSkip := bOk;
END_FUNCTION
