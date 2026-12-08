(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cia402ErrorCodeFrameMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CiA 402 错误码（0x603F）到类别与可恢复性的映射。
 *   按 CiA 301 紧急对象错误码高位分组：0x23xx 电流、0x32xx 电压、0x42xx 温度、
 *   0x54xx 硬件、0x55xx 器件、0x60xx 软件、0x75xx 通信、0x86xx 监控。
 *   可恢复性判据：过流/欠压/过温属可复位，硬件与器件类需检修，通信类需查线。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 301 紧急错误码分组与 CiA 402 驱动保护项公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 错误码 16 位任意；输出类别 0..8、可复位位、建议动作编号
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] wErrorCode       : WORD   ｜ 驱动错误码 0x603F
// [OUT ] nClass           : INT    ｜ 0 无/1 电流/2 电压/3 温度/4 硬件/5 器件/6 软件/7 通信/8 监控
// [OUT ] bResettable      : BOOL   ｜ 允许故障复位
// [OUT ] nAction          : INT    ｜ 1 直接复位/2 复位并降载/3 停机检修/4 查线
// [OUT ] bOk              : BOOL   ｜ 映射完成
// 计算口径 / formula: hi = code / 256；按 hi 落在 0x23/0x32/0x42/0x54/0x55/0x60/0x75/0x86 分组
// 调用示例 / usage:
//   bOk := FC_DL_Cia402ErrorCodeFrameMap(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cia402ErrorCodeFrameMap : BOOL
VAR_INPUT
    wErrorCode     : WORD   ;  // 驱动错误码 0x603F

END_VAR
VAR_OUTPUT
    nClass         : INT    ;  // 0 无/1 电流/2 电压/3 温度/4 硬件/5 器件/6 软件/7 通信/8 监控
    bResettable    : BOOL   ;  // 允许故障复位
    nAction        : INT    ;  // 1 直接复位/2 复位并降载/3 停机检修/4 查线
    bOk            : BOOL   ;  // 映射完成

END_VAR
VAR
    nHi            : INT    ;  // 错误码高字节
END_VAR
VAR CONSTANT
    DL_ERR_NONE    : WORD   := 16#0000      ;  // 无错误

END_VAR
    bOk := FALSE;
    nClass := 0;
    bResettable := FALSE;
    nAction := 1;

    // 错误码为 0 表示无故障，直接返回，避免落入"监控"分组
    IF wErrorCode = DL_ERR_NONE THEN
        bOk := TRUE;
        FC_DL_Cia402ErrorCodeFrameMap := bOk;
        RETURN;
    END_IF;

    // 用整除取高字节，比移位跨平台更稳（DINT 移位在部分编译器报位宽错）
    nHi := WORD_TO_INT(wErrorCode) / 256;

    CASE nHi OF
        16#23: nClass := 1; bResettable := TRUE;  nAction := 2;   // 电流类：复位并降载
        16#32: nClass := 2; bResettable := TRUE;  nAction := 1;   // 电压类：复位
        16#42: nClass := 3; bResettable := TRUE;  nAction := 2;   // 温度类：复位并降载
        16#54: nClass := 4; bResettable := FALSE; nAction := 3;   // 硬件类：检修
        16#55: nClass := 5; bResettable := FALSE; nAction := 3;   // 器件类：检修
        16#60: nClass := 6; bResettable := TRUE;  nAction := 1;   // 软件类：复位
        16#75: nClass := 7; bResettable := TRUE;  nAction := 4;   // 通信类：查线
        16#86: nClass := 8; bResettable := FALSE; nAction := 3;   // 监控类：查配置
    ELSE
        nClass := 8;
        bResettable := FALSE;
        nAction := 3;
    END_CASE;

    // 硬件/器件/监控类不允许热复位，防止掩盖真实失效
    IF nClass >= 4 AND nClass <> 7 THEN
        bResettable := FALSE;
    END_IF;

    bOk := TRUE;
    FC_DL_Cia402ErrorCodeFrameMap := bOk;
END_FUNCTION
