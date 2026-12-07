(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iso8601TimeFrameParse
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   从 6 个 ASCII 数字字节（HHMMSS，无分隔符）解析时分秒并按范围校核，用于报文内时间字段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；仅接受 '0'..'9'（16#30..16#39），任一非法字节即置无效并清零输出
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBuf           : ARRAY[0..5] OF BYTE      ｜ HHMMSS 六字节 ASCII
// [OUT ] nHour          : INT                      ｜ 时 0..23
// [OUT ] nMinute        : INT                      ｜ 分 0..59
// [OUT ] nSecond        : INT                      ｜ 秒 0..59
// [OUT ] bValid         : BOOL                     ｜ 格式与范围是否合法
// [LOC ] nI             : INT                      ｜ 循环下标
// [LOC ] bDigOk         : BOOL                     ｜ 数字字符合法
// 计算口径 / formula:
//   hour=(b0-0x30)*10+(b1-0x30)；范围 hour<24, min<60, sec<60
// 调用示例 / usage:
//   r := FC_DL_Iso8601TimeFrameParse(rBuf := [16#31, 16#34, 16#32, 16#35, 16#30, 16#39], nHour => 14, nMinute => 25,
//                nSecond => 9, bValid => TRUE);
//   // "142509" → 14:25:09，合法 → nHour=14；nMinute=25；nSecond=9；bValid=TRUE
// 扫描周期 / scan:  每帧解析一次；不做闰秒处理，秒值 60 视为非法（PTP/NTP 闰秒另行标志）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iso8601TimeFrameParse : BOOL
VAR_INPUT
    rBuf           : ARRAY[0..5] OF BYTE       ;  // HHMMSS 六字节 ASCII / 
END_VAR
VAR_OUTPUT
    nHour          : INT                       ;  // 时 0..23 / 
    nMinute        : INT                       ;  // 分 0..59 / 
    nSecond        : INT                       ;  // 秒 0..59 / 
    bValid         : BOOL                      ;  // 格式与范围是否合法 / 
END_VAR
VAR
    nI             : INT                       ;  // 循环下标 / 
    bDigOk         : BOOL                      ;  // 数字字符合法 / 
END_VAR
VAR CONSTANT
    ASCII_0                   : BYTE     := 16#30            ;  // 字符 '0' / ascii zero
    ASCII_9                   : BYTE     := 16#39            ;  // 字符 '9' / ascii nine
END_VAR
bDigOk := TRUE;
FOR nI := 0 TO 5 DO
    IF (rBuf[nI] < ASCII_0) OR (rBuf[nI] > ASCII_9) THEN
        bDigOk := FALSE;
    END_IF;
END_FOR;
IF NOT bDigOk THEN
    nHour := 0;
    nMinute := 0;
    nSecond := 0;
    bValid := FALSE;
    RETURN;
END_IF;
nHour := BYTE_TO_INT(rBuf[0] - ASCII_0) * 10 + BYTE_TO_INT(rBuf[1] - ASCII_0);
nMinute := BYTE_TO_INT(rBuf[2] - ASCII_0) * 10 + BYTE_TO_INT(rBuf[3] - ASCII_0);
nSecond := BYTE_TO_INT(rBuf[4] - ASCII_0) * 10 + BYTE_TO_INT(rBuf[5] - ASCII_0);
bValid := (nHour < 24) AND (nMinute < 60) AND (nSecond < 60);
END_FUNCTION
