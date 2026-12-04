(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipServiceCodeClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   把 CIP 服务码（1 字节）分类为：读类 / 写类 / 连接管理类 / 厂商自定义 / 未识别，
 *   并给出"是否改变设备状态"的判定，供上位做写保护与审计。
 *   ① 分区按 ODVA 分配区间：0x00–0x3F 对象通用服务、0x40–0x7F 连接与路由类服务、
 *      0x80–0xFF 厂商自定义；这个区间是稳定的，具体码表随对象类变化，故不硬编全表；
 *   ② 明确列出已确认的常用码（0x0E/0x10/0x0A/0x52/0x54/0x4E），其余落到区间；
 *   ③ **厂商自定义区一律按"可能改变设备状态"处理**——宁可多一次写确认，
 *      也不要把一次厂商私有写服务漏过审计。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-5.5 节
 *                         （服务码分配与厂商自定义区间）及各对象类服务附录
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : nCode 取 0..255；未识别时 bKnown=FALSE，调用方须查 EDS
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nCode      : INT ｜ CIP 服务码 0x00..0xFF
// [OUT] nClass     : INT ｜ 0=未识别 1=读 2=写 3=连接管理 4=厂商自定义
// [OUT] bWriteRisk : BOOL ｜ 是否可能改变设备状态（写/厂商自定义/复位类）
// [OUT] bConnMgr   : BOOL ｜ 是否连接管理器服务（走 0x52 封装或 UCMM）
// [OUT] bKnown     : BOOL ｜ 是否为已确认的常用码
// [RET] 有效       : BOOL（nCode 在 0..255 内）
// 计算口径 / formula: 先查确认码表，再按区间 0x00–0x3F/0x40–0x7F/0x80–0xFF 落档
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipServiceCodeClassify(nCode := 16#10, nClass => nC,
//            bWriteRisk => bW, bConnMgr => bM, bKnown => bK);
//   // 0x10 Set_Attribute_Single → nClass=2、bWriteRisk=TRUE、bKnown=TRUE
// 扫描周期 / scan:  每收到/发出一个服务码调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipServiceCodeClassify : BOOL
VAR_INPUT
    nCode      : INT;
END_VAR
VAR_OUTPUT
    nClass     : INT;
    bWriteRisk : BOOL;
    bConnMgr   : BOOL;
    bKnown     : BOOL;
END_VAR

FC_DL_EnipCipServiceCodeClassify := FALSE;
nClass := 0; bWriteRisk := FALSE; bConnMgr := FALSE; bKnown := FALSE;

// 段 1｜入参校验
IF (nCode < 0) OR (nCode > 255) THEN
    RETURN;
END_IF;
FC_DL_EnipCipServiceCodeClassify := TRUE;

// 段 2｜已确认常用码（读类）
CASE nCode OF
    16#01:                                  // Get_Attributes_All
        nClass := 1; bKnown := TRUE;
    16#03:                                  // Get_Attribute_List
        nClass := 1; bKnown := TRUE;
    16#0E:                                  // Get_Attribute_Single
        nClass := 1; bKnown := TRUE;
    16#11:                                  // Find_Next_Object_Instance
        nClass := 1; bKnown := TRUE;
    16#55:                                  // Get_Connection_Data（部分栈实现）
        nClass := 1; bKnown := TRUE;
    // 写类
    16#02:                                  // Set_Attributes_All
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#04:                                  // Set_Attribute_List
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#0D:                                  // Apply_Attributes
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#10:                                  // Set_Attribute_Single
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#16:                                  // Save（掉电保存）
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#18:                                  // Get_Member
        nClass := 1; bKnown := TRUE;
    16#19:                                  // Set_Member
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    // 对象生命周期/复位类：虽不写属性，但改变设备状态，按写风险处理
    16#05:                                  // Reset
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#06:                                  // Start
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#07:                                  // Stop
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#08:                                  // Create
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    16#09:                                  // Delete
        nClass := 2; bWriteRisk := TRUE; bKnown := TRUE;
    // 连接管理类
    16#0A:                                  // Multiple_Service_Packet
        nClass := 3; bConnMgr := TRUE; bKnown := TRUE;
    16#4E:                                  // Forward_Close
        nClass := 3; bConnMgr := TRUE; bKnown := TRUE;
    16#52:                                  // Unconnected_Send
        nClass := 3; bConnMgr := TRUE; bKnown := TRUE;
    16#53:                                  // Large_Forward_Open
        nClass := 3; bConnMgr := TRUE; bKnown := TRUE;
    16#54:                                  // Forward_Open
        nClass := 3; bConnMgr := TRUE; bKnown := TRUE;
    16#5B:                                  // Large_Forward_Close
        nClass := 3; bConnMgr := TRUE; bKnown := TRUE;
ELSE
    // 段 3｜未列入：按 ODVA 分配区间落档
    IF nCode >= 16#80 THEN
        nClass := 4; bWriteRisk := TRUE;    // 厂商自定义：按有风险处理
        bKnown := FALSE;
    ELSIF nCode >= 16#40 THEN
        nClass := 3; bConnMgr := TRUE;      // 连接/路由区间
        bKnown := FALSE;
    ELSE
        nClass := 0;                        // 对象通用区间内的未识别码
        bKnown := FALSE;
    END_IF;
END_CASE;

END_FUNCTION
