(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cia402StatusWordFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CiA 402 伺服驱动状态字（0x6041）解码为状态机当前态。
 *   按 DS402 状态机定义：Not ready / Switch on disabled / Ready to switch on /
 *   Switched on / Operation enabled / Quick stop active / Fault reaction / Fault。
 *   判定顺序严格按掩码优先：故障态优先级最高，其次快停，再按低 7 位组合。
 *   状态编号 1..8 与 CiA 402 状态机图示顺序一致，便于 HMI 直接映射图标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 402-2 状态字位定义（bit0 Ready、bit1 Switched on、bit2 Op enabled、bit3 Fault、bit5 Quick stop、bit6 Switch on disabled、bit7 Warning）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 状态字 16 位任意；输出状态编号 1..8 与四个关键位
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] wStatusWord      : WORD   ｜ 驱动状态字 0x6041
// [OUT ] nState           : INT    ｜ 1 NotReady/2 SwDisabled/3 Ready/4 SwOn/5 OpEnabled/6 QuickStop/7 FaultReaction/8 Fault
// [OUT ] bReady           : BOOL   ｜ bit0
// [OUT ] bSwitchedOn      : BOOL   ｜ bit1
// [OUT ] bOpEnabled       : BOOL   ｜ bit2
// [OUT ] bFault           : BOOL   ｜ bit3
// [OUT ] bWarning         : BOOL   ｜ bit7
// [OUT ] bOk              : BOOL   ｜ 解码完成
// 计算口径 / formula: fault first, then quick stop, then low-7-bit pattern per DS402 state machine
// 调用示例 / usage:
//   bOk := FC_DL_Cia402StatusWordFrameDecode(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cia402StatusWordFrameDecode : BOOL
VAR_INPUT
    wStatusWord    : WORD   ;  // 驱动状态字 0x6041

END_VAR
VAR_OUTPUT
    nState         : INT    ;  // 1 NotReady/2 SwDisabled/3 Ready/4 SwOn/5 OpEnabled/6 QuickStop/7 FaultReaction/8 Fault
    bReady         : BOOL   ;  // bit0
    bSwitchedOn    : BOOL   ;  // bit1
    bOpEnabled     : BOOL   ;  // bit2
    bFault         : BOOL   ;  // bit3
    bWarning       : BOOL   ;  // bit7
    bOk            : BOOL   ;  // 解码完成

END_VAR
VAR
    wMasked        : WORD   ;  // 掩码后低 7 位
END_VAR
VAR CONSTANT
    DL_402_MSK_READY : WORD   := 16#0001      ;  // Ready to switch on
    DL_402_MSK_SWON : WORD   := 16#0002      ;  // Switched on
    DL_402_MSK_OPEN : WORD   := 16#0004      ;  // Operation enabled
    DL_402_MSK_FAULT : WORD   := 16#0008      ;  // Fault
    DL_402_MSK_QSTOP : WORD   := 16#0020      ;  // Quick stop
    DL_402_MSK_SWDIS : WORD   := 16#0040      ;  // Switch on disabled
    DL_402_MSK_WARN : WORD   := 16#0080      ;  // Warning

END_VAR
    bOk := FALSE;
    nState := 1;

    // 关键位先落到输出，供上层做联锁判断
    bReady := (wStatusWord AND DL_402_MSK_READY) <> 16#0000;
    bSwitchedOn := (wStatusWord AND DL_402_MSK_SWON) <> 16#0000;
    bOpEnabled := (wStatusWord AND DL_402_MSK_OPEN) <> 16#0000;
    bFault := (wStatusWord AND DL_402_MSK_FAULT) <> 16#0000;
    bWarning := (wStatusWord AND DL_402_MSK_WARN) <> 16#0000;

    // 故障位最高优先：只要置位，状态机停在 Fault（8）
    IF bFault THEN
        nState := 8;
        bOk := TRUE;
        FC_DL_Cia402StatusWordFrameDecode := bOk;
        RETURN;
    END_IF;

    // 低 7 位组合判态；Quick stop active 由 bit5=1 且 bit2=0 识别
    wMasked := wStatusWord AND 16#004F;

    IF wMasked = 16#0040 THEN
        nState := 2;   // Switch on disabled：bit6=1，其余清
    ELSIF wMasked = 16#0021 THEN
        nState := 3;   // Ready to switch on：bit0+bit5
    ELSIF wMasked = 16#0023 THEN
        nState := 4;   // Switched on：bit0+bit1+bit5
    ELSIF wMasked = 16#0027 THEN
        nState := 5;   // Operation enabled：bit0..2+bit5
    ELSIF ((wStatusWord AND DL_402_MSK_QSTOP) <> 16#0000) AND (NOT bOpEnabled) THEN
        nState := 6;   // Quick stop active
    ELSIF wMasked = 16#0000 THEN
        nState := 1;   // Not ready to switch on
    ELSE
        nState := 7;   // 其余组合落在 Fault reaction active
    END_IF;

    bOk := TRUE;
    FC_DL_Cia402StatusWordFrameDecode := bOk;
END_FUNCTION
