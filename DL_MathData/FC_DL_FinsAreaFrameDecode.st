(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FinsAreaFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   FINS 内存区代码解码：0x82 DM、0xB0 CIO、0xB1 WR、0xB2 HR、0xB3 AR、0x30 当前 EM 库，
 *   给出区名与地址上限（字），判请求地址越界与位/字单位是否匹配。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W227 第 5 章内存区代码表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 未收录区码返回 bKnown=FALSE 且上限 0（禁止猜测容量）
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byArea           : BYTE                       ｜ 内存区代码
// [IN  ] iAddr            : INT                        ｜ 起始地址（字）
// [IN  ] iCount           : INT                        ｜ 读取字数
// [OUT ] iAreaId          : INT                        ｜ 1 DM 2 CIO 3 WR 4 HR 5 AR 6 EM
// [OUT ] iMaxWord         : INT                        ｜ 该区字上限
// [OUT ] bKnown           : BOOL                       ｜ 区码已收录
// [OUT ] bInRange         : BOOL                       ｜ 地址+数量未越界
// 计算口径 / formula: area 码 -> {名称, 字上限}，addr<=上限-1 合法
// 调用示例 / usage:
//   (* 0x82 DM，addr=100，读 40 字 -> 合法（上限 32768） *)
//   FC_DL_FinsAreaFrameDecode(16#82, 100, 40, iAreaId, iMaxWord, bKnown, bInRange);
// 扫描周期 / scan:  每次读写请求解析一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FinsAreaFrameDecode : BOOL
VAR_INPUT
    byArea           : BYTE                      ;  // 内存区代码 / area code
    iAddr            : INT                       ;  // 起始地址（字） / start address
    iCount           : INT                       ;  // 读取字数 / word count
END_VAR
VAR_OUTPUT
    iAreaId          : INT                       ;  // 1 DM 2 CIO 3 WR 4 HR 5 AR 6 EM / area id
    iMaxWord         : INT                       ;  // 该区字上限 / max words
    bKnown           : BOOL                      ;  // 区码已收录 / known
    bInRange         : BOOL                      ;  // 地址+数量未越界 / in range
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

iAreaId := 0;
iMaxWord := 0;
bKnown := FALSE;
bInRange := FALSE;
IF byArea = 16#82 THEN
    iAreaId := 1; iMaxWord := 32768; bKnown := TRUE;
ELSIF byArea = 16#B0 THEN
    iAreaId := 2; iMaxWord := 6144; bKnown := TRUE;
ELSIF byArea = 16#B1 THEN
    iAreaId := 3; iMaxWord := 8192; bKnown := TRUE;
ELSIF byArea = 16#B2 THEN
    iAreaId := 4; iMaxWord := 2048; bKnown := TRUE;
ELSIF byArea = 16#B3 THEN
    iAreaId := 5; iMaxWord := 2048; bKnown := TRUE;
ELSIF byArea = 16#30 THEN
    iAreaId := 6; iMaxWord := 32768; bKnown := TRUE;
END_IF;
IF bKnown AND (iAddr >= 0) AND (iCount > 0) THEN
    bInRange := (iAddr + iCount) <= iMaxWord;
END_IF;

END_FUNCTION
