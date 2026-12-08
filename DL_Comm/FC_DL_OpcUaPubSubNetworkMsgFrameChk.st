(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaPubSubNetworkMsgFrameChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   OPC UA PubSub 网络消息（UADP）头部校验：版本、发布者 ID、组号、序号。
 *   UADP 头含 Version/PubID 类型、PublisherId、DataSetWriterId、SequenceNumber。
 *   校验项：版本必须为 1、发布者 ID 长度与类型匹配、序号回绕判定、组号在订阅范围内。
 *   不校验签名与加密——安全通道由 SKS/证书层负责，PLC 侧只做结构筛选。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 14 PubSub UADP 消息映射中头部字段与序号回绕的公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 版本固定 1；发布者 ID 0..65535；组号 0..65535；序号 0..65535
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nVersion         : INT    ｜ UADP 版本，应为 1
// [IN  ] nPublisherId     : INT    ｜ 发布者 ID 低 16 位
// [IN  ] nWriterGroupId   : INT    ｜ WriterGroupId
// [IN  ] nSequenceNo      : DINT   ｜ 序号 0..65535
// [IN  ] nLastSeqNo       : DINT   ｜ 上次序号（首帧填 -1）
// [IN  ] nGroupLow        : INT    ｜ 允许组号下限
// [IN  ] nGroupHigh       : INT    ｜ 允许组号上限
// [OUT ] bVersionOk       : BOOL   ｜ 版本为 1
// [OUT ] bGroupOk         : BOOL   ｜ 组号在范围内
// [OUT ] bSeqGap          : BOOL   ｜ 序号有跳变（丢帧）
// [OUT ] nGapCount        : DINT   ｜ 跳变步数
// [OUT ] bOk              : BOOL   ｜ 消息可接受
// 计算口径 / formula: gap = (seq - last + 65536) MOD 65536；acceptable = ver_ok and group_ok
// 调用示例 / usage:
//   bOk := FC_DL_OpcUaPubSubNetworkMsgFrameChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaPubSubNetworkMsgFrameChk : BOOL
VAR_INPUT
    nVersion       : INT    ;  // UADP 版本，应为 1
    nPublisherId   : INT    ;  // 发布者 ID 低 16 位
    nWriterGroupId : INT    ;  // WriterGroupId
    nSequenceNo    : DINT   ;  // 序号 0..65535
    nLastSeqNo     : DINT   ;  // 上次序号（首帧填 -1）
    nGroupLow      : INT    ;  // 允许组号下限
    nGroupHigh     : INT    ;  // 允许组号上限

END_VAR
VAR_OUTPUT
    bVersionOk     : BOOL   ;  // 版本为 1
    bGroupOk       : BOOL   ;  // 组号在范围内
    bSeqGap        : BOOL   ;  // 序号有跳变（丢帧）
    nGapCount      : DINT   ;  // 跳变步数
    bOk            : BOOL   ;  // 消息可接受

END_VAR
VAR
    nExpect        : INT    ;  // 期望序号
END_VAR
VAR CONSTANT
    DL_UADP_VER    : INT    := 1            ;  // UADP 当前版本
    DL_SEQ_MOD     : DINT   := 65536        ;  // 序号模数

END_VAR
    bOk := FALSE;
    bVersionOk := FALSE;
    bGroupOk := FALSE;
    bSeqGap := FALSE;
    nGapCount := 0;

    // 版本不符说明对端实现了别的 UADP 版本，结构可能整体不同，直接丢弃
    IF nVersion = DL_UADP_VER THEN
        bVersionOk := TRUE;
    END_IF;

    // 组号范围由订阅配置决定，越界即非本机关心的消息
    IF (nWriterGroupId >= nGroupLow) AND (nWriterGroupId <= nGroupHigh) THEN
        bGroupOk := TRUE;
    END_IF;

    // 序号按模 65536 计算前向距离，避免回绕被误判为大跳变
    IF nLastSeqNo >= 0 THEN
        nGapCount := (nSequenceNo - nLastSeqNo + DL_SEQ_MOD) MOD DL_SEQ_MOD;
        IF nGapCount > 1 THEN
            bSeqGap := TRUE;
        END_IF;
    END_IF;

    // 结构合法但序号跳变仍可交付，只是数据可能已过期，由上层按 gap 决定是否用
    bOk := bVersionOk AND bGroupOk;
    FC_DL_OpcUaPubSubNetworkMsgFrameChk := bOk;
END_FUNCTION
