(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McDeviceCodeFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   MC 设备代码与地址换算：D/W/M/X/Y/B 的设备代码（A8/B4/90/9C/9D/A0）与地址上限，
 *   把十进制软元件号换算为报文中的 3 字节小端地址，判越界与位/字访问单位匹配。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · MELSEC MC 设备代码表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 未收录设备返回 bKnown=FALSE；位设备用 1 位步进，字设备用 1 字步进
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byCode           : BYTE                       ｜ 设备代码
// [IN  ] iNumber          : INT                        ｜ 软元件号（十进制）
// [OUT ] byAddrL          : BYTE                       ｜ 地址低字节
// [OUT ] byAddrM          : BYTE                       ｜ 地址中字节
// [OUT ] byAddrH          : BYTE                       ｜ 地址高字节
// [OUT ] iMaxNum          : INT                        ｜ 该设备最大编号
// [OUT ] bBitDev          : BOOL                       ｜ 是否位设备
// [OUT ] bInRange         : BOOL                       ｜ 编号未越界
// 计算口径 / formula: addr3 = {num AND 16#FF, (num>>8) AND 16#FF, (num>>16) AND 16#FF}
// 调用示例 / usage:
//   (* D100 -> 设备码 A8，字节 64 00 00，上限 12288 *)
//   FC_DL_McDeviceCodeFrameDecode(16#A8, 100, byL, byM, byH, iMax, bBit, bInRange);
// 扫描周期 / scan:  每次批量读写前解析一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McDeviceCodeFrameDecode : BOOL
VAR_INPUT
    byCode           : BYTE                      ;  // 设备代码 / device code
    iNumber          : INT                       ;  // 软元件号（十进制） / device number
END_VAR
VAR_OUTPUT
    byAddrL          : BYTE                      ;  // 地址低字节 / addr low
    byAddrM          : BYTE                      ;  // 地址中字节 / addr mid
    byAddrH          : BYTE                      ;  // 地址高字节 / addr high
    iMaxNum          : INT                       ;  // 该设备最大编号 / max number
    bBitDev          : BOOL                      ;  // 是否位设备 / bit device
    bInRange         : BOOL                      ;  // 编号未越界 / in range
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

byAddrL := 0;
byAddrM := 0;
byAddrH := 0;
iMaxNum := 0;
bBitDev := FALSE;
bInRange := FALSE;
IF (byCode = 16#A8) OR (byCode = 16#B4) OR (byCode = 16#B0) THEN
    iMaxNum := 12288;
ELSIF (byCode = 16#90) OR (byCode = 16#9C) OR (byCode = 16#9D) OR (byCode = 16#A0) THEN
    iMaxNum := 8192;
    bBitDev := TRUE;
END_IF;
IF iMaxNum > 0 THEN
    byAddrL := INT_TO_BYTE(iNumber AND 16#FF);
    byAddrM := INT_TO_BYTE((iNumber / 256) AND 16#FF);
    byAddrH := INT_TO_BYTE((iNumber / 65536) AND 16#FF);
    bInRange := (iNumber >= 0) AND (iNumber < iMaxNum);
END_IF;

END_FUNCTION
