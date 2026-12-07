(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FinsCommandFrameClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   FINS 主/子命令码分派：0101 内存区读、0102 参数区读、0201 内存区写、0202 参数区写、
 *   0301 内存区填充、0401 运行、0402 停止、0501 CPU 状态读、0601 时钟读；给出最小请求数据长度
 *   与是否为写类命令（需权限）。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W227 第 5 章命令一览
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 未收录命令按 iClass=0 返回，bWrite=FALSE，长度 0；不做猜测
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byMain           : BYTE                       ｜ 主命令码
// [IN  ] bySub            : BYTE                       ｜ 子命令码
// [OUT ] iClass           : INT                        ｜ 0 未知 1 读 2 写 3 控制 4 状态
// [OUT ] iMinData         : INT                        ｜ 最小请求数据长度（字节）
// [OUT ] bWrite           : BOOL                       ｜ 是否写类
// [OUT ] bKnown           : BOOL                       ｜ 是否已收录
// 计算口径 / formula: cmd=(main<<8)|sub，按表分派
// 调用示例 / usage:
//   (* 0101 -> 内存区读，最小数据 6 字节，非写命令 *)
//   FC_DL_FinsCommandFrameClassify(16#01, 16#01, iClass, iMinData, bWrite, bKnown);
// 扫描周期 / scan:  每帧解析一次；只做分派不缓存
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FinsCommandFrameClassify : BOOL
VAR_INPUT
    byMain           : BYTE                      ;  // 主命令码 / main code
    bySub            : BYTE                      ;  // 子命令码 / sub code
END_VAR
VAR_OUTPUT
    iClass           : INT                       ;  // 0 未知 1 读 2 写 3 控制 4 状态 / class
    iMinData         : INT                       ;  // 最小请求数据长度（字节） / min data
    bWrite           : BOOL                      ;  // 是否写类 / write class
    bKnown           : BOOL                      ;  // 是否已收录 / known
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

iClass := 0;
iMinData := 0;
bWrite := FALSE;
bKnown := FALSE;
IF (byMain = 16#01) AND (bySub = 16#01) THEN
    iClass := 1; iMinData := 6; bKnown := TRUE;
ELSIF (byMain = 16#01) AND (bySub = 16#02) THEN
    iClass := 1; iMinData := 4; bKnown := TRUE;
ELSIF (byMain = 16#02) AND (bySub = 16#01) THEN
    iClass := 2; iMinData := 6; bWrite := TRUE; bKnown := TRUE;
ELSIF (byMain = 16#02) AND (bySub = 16#02) THEN
    iClass := 2; iMinData := 4; bWrite := TRUE; bKnown := TRUE;
ELSIF (byMain = 16#03) AND (bySub = 16#01) THEN
    iClass := 2; iMinData := 6; bWrite := TRUE; bKnown := TRUE;
ELSIF (byMain = 16#04) AND ((bySub = 16#01) OR (bySub = 16#02)) THEN
    iClass := 3; iMinData := 0; bWrite := TRUE; bKnown := TRUE;
ELSIF (byMain = 16#05) AND (bySub = 16#01) THEN
    iClass := 4; iMinData := 0; bKnown := TRUE;
ELSIF (byMain = 16#06) AND (bySub = 16#01) THEN
    iClass := 4; iMinData := 0; bKnown := TRUE;
END_IF;

END_FUNCTION
