(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cia402ControlWordFrameBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CiA 402 控制字（0x6040）按目标命令装配，含使能/快停/故障复位的命令码。
 *   命令码沿用 DS402 定义：Shutdown=0x0006、Switch on=0x0007、Enable op=0x000F、
 *   Disable voltage=0x0000、Quick stop=0x0002、Fault reset=0x0080。
 *   本件只做命令字装配，不判断当前状态是否允许该命令——允许性由调用方按状态机查表。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 402-2 控制字命令编码表（bit0 Switch on、bit1 Enable voltage、bit2 Quick stop、bit3 Enable operation、bit7 Fault reset）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 命令编号 1..6；输出控制字与命令名序号；非法命令返回 bOk=FALSE
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCmd             : INT    ｜ 1 Shutdown/2 SwitchOn/3 EnableOp/4 DisableV/5 QuickStop/6 FaultReset
// [IN  ] bHalt            : BOOL   ｜ 置 bit8 Halt（暂停，不脱离 Operation enabled）
// [OUT ] wControlWord     : WORD   ｜ 控制字 0x6040
// [OUT ] bValid           : BOOL   ｜ 命令编号合法
// [OUT ] bOk              : BOOL   ｜ 装配完成
// 计算口径 / formula: select by cmd id；halt -> OR 16#0100
// 调用示例 / usage:
//   bOk := FC_DL_Cia402ControlWordFrameBuild(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cia402ControlWordFrameBuild : BOOL
VAR_INPUT
    nCmd           : INT    ;  // 1 Shutdown/2 SwitchOn/3 EnableOp/4 DisableV/5 QuickStop/6 FaultReset
    bHalt          : BOOL   ;  // 置 bit8 Halt（暂停，不脱离 Operation enabled）

END_VAR
VAR_OUTPUT
    wControlWord   : WORD   ;  // 控制字 0x6040
    bValid         : BOOL   ;  // 命令编号合法
    bOk            : BOOL   ;  // 装配完成

END_VAR
VAR CONSTANT
    DL_402_CW_SHUTDOWN : WORD   := 16#0006      ;  // Shutdown
    DL_402_CW_SWITCHON : WORD   := 16#0007      ;  // Switch on
    DL_402_CW_ENABLEOP : WORD   := 16#000F      ;  // Enable operation
    DL_402_CW_DISABLEV : WORD   := 16#0000      ;  // Disable voltage
    DL_402_CW_QUICKSTOP : WORD   := 16#0002      ;  // Quick stop
    DL_402_CW_FAULTRST : WORD   := 16#0080      ;  // Fault reset
    DL_402_CW_HALT : WORD   := 16#0100      ;  // Halt 位

END_VAR
    bOk := FALSE;
    bValid := FALSE;
    wControlWord := DL_402_CW_DISABLEV;

    // 命令编号查表，未知编号一律拒绝（不猜默认值）
    CASE nCmd OF
        1: wControlWord := DL_402_CW_SHUTDOWN;
        2: wControlWord := DL_402_CW_SWITCHON;
        3: wControlWord := DL_402_CW_ENABLEOP;
        4: wControlWord := DL_402_CW_DISABLEV;
        5: wControlWord := DL_402_CW_QUICKSTOP;
        6: wControlWord := DL_402_CW_FAULTRST;
    ELSE
        bValid := FALSE;
        FC_DL_Cia402ControlWordFrameBuild := bOk;
        RETURN;
    END_CASE;

    bValid := TRUE;

    // Halt 只对运行类命令有意义；故障复位期间置 Halt 无副作用，保持透明
    IF bHalt AND (nCmd = 2 OR nCmd = 3) THEN
        wControlWord := wControlWord OR DL_402_CW_HALT;
    END_IF;

    bOk := TRUE;
    FC_DL_Cia402ControlWordFrameBuild := bOk;
END_FUNCTION
