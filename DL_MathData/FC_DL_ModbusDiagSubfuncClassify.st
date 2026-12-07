(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusDiagSubfuncClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 诊断功能
 * 功能 (Function)       :
 *   把「诊断」功能码 0x08 的子功能号分类，并标记它是否**改变从站状态**。
 *   这一步不能省：0x08 看起来都是"读诊断"，但其中 0x0001 重启通信、
 *   0x0004 强制只听、0x000A/0x0014 清计数器都是**写操作**——
 *   把 0x08 一律当只读功能码放进轮询队列，会在生产运行中把从站清成只听模式，
 *   表现为"所有主站请求都不再应答"，且从站不报任何错（只听模式按规范就是不回）。
 *   现场排查这类事故平均耗时以小时计，而预防只需要在组帧前查一次子功能类别。
 *   分类结果同时给出"回读类"标记，供采集器区分"该存趋势"与"该丢弃"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6.8 节（0x08 Diagnostics 子功能码表）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 只分类，不执行；bChangeState=TRUE 的子功能必须走人工确认通道
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nSub    : INT ｜ 子功能号 0..65535
// [OUT] nClass  : INT ｜ 1=回环测试 2=重启通信 3=读诊断寄存器 4=改 ASCII 分隔符
//                        5=强制只听模式 6=清计数器 7=读计数器 8=清溢出计数 0=未知
// [OUT] bChangeState : BOOL｜ 会改变从站通信状态或计数器（禁止进自动轮询）
// [OUT] bCounterRead : BOOL｜ 返回值是计数值（可存趋势）
// [OUT] bDangerous   : BOOL｜ 会造成从站"不再应答"或丢诊断证据（重启/只听/清计数）
// [OUT] bKnown  : BOOL｜ 是否规范定义
// 计算口径 / formula: 见 CASE 分支（0x0000/0x0001/0x0002/0x0003/0x0004/
//                     0x000A/0x000B..0x0012/0x0014）
// 调用示例 / usage:
//   bOk := FC_DL_ModbusDiagSubfuncClassify(nSub := 16#0004, nClass => nC,
//            bChangeState => bCs, bCounterRead => bCr, bDangerous => bDg,
//            bKnown => bKn);
//   // 0x0004 → nC=5 强制只听，bDg=TRUE → 必须拦截，不得下发
// 扫描周期 / scan:  组帧前调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusDiagSubfuncClassify : BOOL
VAR_INPUT
    nSub : INT;
END_VAR
VAR_OUTPUT
    nClass       : INT;
    bChangeState : BOOL;
    bCounterRead : BOOL;
    bDangerous   : BOOL;
    bKnown       : BOOL;
END_VAR

nClass       := 0;
bChangeState := FALSE;
bCounterRead := FALSE;
bDangerous   := FALSE;
bKnown       := FALSE;

// 段 1｜输入收敛：子功能为 16 位，负值非法
IF (nSub < 0) OR (nSub > 65535) THEN
    FC_DL_ModbusDiagSubfuncClassify := FALSE;
    RETURN;
END_IF;

// 段 2｜分类：0x000B..0x0012 是连续的一段计数器回读，合并处理
IF (nSub >= 11) AND (nSub <= 18) THEN
    nClass := 7;
    bCounterRead := TRUE;
    bChangeState := FALSE;
    bDangerous := FALSE;
    bKnown := TRUE;
ELSE
    CASE nSub OF
        0:      // Return Query Data：数据原样回送，纯回环测试
            nClass := 1; bChangeState := FALSE; bCounterRead := FALSE;
            bDangerous := FALSE; bKnown := TRUE;
        1:      // Restart Communications Option：可能复位通信链路
            nClass := 2; bChangeState := TRUE; bCounterRead := FALSE;
            bDangerous := TRUE; bKnown := TRUE;
        2:      // Return Diagnostic Register
            nClass := 3; bChangeState := FALSE; bCounterRead := FALSE;
            bDangerous := FALSE; bKnown := TRUE;
        3:      // Change ASCII Input Delimiter
            nClass := 4; bChangeState := TRUE; bCounterRead := FALSE;
            bDangerous := TRUE; bKnown := TRUE;
        4:      // Force Listen Only Mode：从站此后只收不发
            nClass := 5; bChangeState := TRUE; bCounterRead := FALSE;
            bDangerous := TRUE; bKnown := TRUE;
        10:     // Clear Counters and Diagnostic Register：抹掉故障证据
            nClass := 6; bChangeState := TRUE; bCounterRead := FALSE;
            bDangerous := TRUE; bKnown := TRUE;
        20:     // Clear Overrun Counter
            nClass := 8; bChangeState := TRUE; bCounterRead := FALSE;
            bDangerous := TRUE; bKnown := TRUE;
    ELSE
        nClass := 0; bChangeState := FALSE; bCounterRead := FALSE;
        bDangerous := FALSE; bKnown := FALSE;
    END_CASE;
END_IF;

FC_DL_ModbusDiagSubfuncClassify := bKnown;
END_FUNCTION
