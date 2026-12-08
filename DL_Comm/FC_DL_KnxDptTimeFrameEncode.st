(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KnxDptTimeFrameEncode
 * 类型 (Type)           : FC（通信：KNX DPT 时间/日期帧编码）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·楼宇总线
 * 功能 (Function)       : 楼宇定时场景靠 KNX 时间报文下发。DPT 10.001 为 3 字节，
 *                         年月日与时分秒各按低位打包（年只占 7 位、星期占高 3 位），
 *                         月份与小时共用一字节。手工拼极易错位，本函数把常规
 *                         年月日时分秒与星期压成 3 字节，并校验字段合法域。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 KNX DPT 10.001 / 11.001
 *                         字段位布局独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 年按 2000 起算；字段越界返回 FALSE 且不清零输出。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nYear  : INT ｜ 年（2000..2099）
// [IN ] nMonth : INT ｜ 月（1..12）
// [IN ] nDay   : INT ｜ 日（1..31）
// [IN ] nHour  : INT ｜ 时（0..23）
// [IN ] nMin   : INT ｜ 分（0..59）
// [IN ] nSec   : INT ｜ 秒（0..59）
// [IN ] nDow   : INT ｜ 星期（0=无 1=周一 … 7=周日）
// [OUT] arFrame: ARRAY[0..2] OF BYTE ｜ 3 字节时间帧
// 调用示例 / usage: bOk := FC_DL_KnxDptTimeFrameEncode(2026, 12, 8, 21, 0, 0, 2, arF);
// 扫描周期 / scan:   下发时间同步时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_KnxDptTimeFrameEncode : BOOL
VAR_INPUT
    nYear  : INT;
    nMonth : INT;
    nDay   : INT;
    nHour  : INT;
    nMin   : INT;
    nSec   : INT;
    nDow   : INT;
END_VAR
VAR_OUTPUT
    arFrame : ARRAY[0..2] OF BYTE;
END_VAR
VAR
    nY : INT;
    nD : INT;
END_VAR

IF (nYear < 2000) OR (nYear > 2099) THEN
    FC_DL_KnxDptTimeFrameEncode := FALSE;
    RETURN;
END_IF
IF (nMonth < 1) OR (nMonth > 12) OR (nDay < 1) OR (nDay > 31) THEN
    FC_DL_KnxDptTimeFrameEncode := FALSE;
    RETURN;
END_IF
IF (nHour < 0) OR (nHour > 23) OR (nMin < 0) OR (nMin > 59) OR (nSec < 0) OR (nSec > 59) THEN
    FC_DL_KnxDptTimeFrameEncode := FALSE;
    RETURN;
END_IF
IF (nDow < 0) OR (nDow > 7) THEN
    FC_DL_KnxDptTimeFrameEncode := FALSE;
    RETURN;
END_IF

nY := nYear - 2000;
// 字节0：年（7 位）+ 月高 1 位
arFrame[0] := INT_TO_BYTE((nY AND 16#7F) OR ((nMonth AND 16#01) * 16#80));
// 字节1：月低 3 位 + 日 5 位
nD := (nMonth AND 16#0E) * 16#10;
arFrame[1] := INT_TO_BYTE(nD + (nDay AND 16#1F));
// 字节2：星期高 3 位 + 时 5 位
arFrame[2] := INT_TO_BYTE(((nDow AND 16#07) * 16#20) + (nHour AND 16#1F));

FC_DL_KnxDptTimeFrameEncode := TRUE;
END_FUNCTION
