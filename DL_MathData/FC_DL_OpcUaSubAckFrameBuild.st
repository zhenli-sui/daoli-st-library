(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaSubAckFrameBuild
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（订阅确认帧）
 * 功能 (Function)       : 订阅确认（SubscriptionAcknowledgement）8 字节组帧。确认是把
 *                         "我已正确处理到第 N 号通知"告诉服务端，服务端才释放重传队列。
 *                         两个必错点：① 确认的是**通知序号**而不是请求号——混用会让
 *                         服务端把确认当无效丢弃，重传队列永远不清，表现为内存持续
 *                         增长直至服务端断链；② 两字段均 UInt32 小端、紧邻无填充，
 *                         按 8 字节对齐或加大端转换都会整帧错位。
 *                         订阅号为 0 在 UA 中保留为无效订阅，本件判坏拒绝组帧。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 4 第 5.13.5 节
 *                         SubscriptionAcknowledgement 与 Part 6 第 5.2.2.6 节基本类型编码；
 *                         序号语义校验与小端组帧为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；DWORD 字节截取。
 * 接口约定 (Contract)   : 两字段均 UInt32；输出 8 字节小端。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwSubId : DWORD ｜ 订阅号（非 0）
// [IN   ] dwSeqNo : DWORD ｜ 已处理的通知序号（非 0）
// [OUT  ] arrHdr  : ARRAY[0..7] OF BYTE ｜ 8 字节确认体
// [OUT  ] bBad    : BOOL ｜ 入参非法
// [RET  ] 组帧成功: BOOL
// 计算口径 / formula: b0..b3=订阅号小端；b4..b7=通知序号小端
// 调用示例 / usage:
//   bOk := FC_DL_OpcUaSubAckFrameBuild(dwSubId := 33, dwSeqNo := 5124,
//           arrHdr => arrA, bBad => bB);   // 21 00 00 00 04 14 00 00
// 扫描周期 / 事件触发（每次组 PublishRequest 前，对已处理通知逐条确认）
// 运行环境 / env:   IEC 61131-3 标准 ST；不负责请求头与数组长度前缀
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaSubAckFrameBuild : BOOL
VAR_INPUT
    dwSubId : DWORD;   // 订阅号 [-] / Subscription id
    dwSeqNo : DWORD;   // 通知序号 [-] / Notification sequence
END_VAR
VAR_OUTPUT
    arrHdr : ARRAY[0..7] OF BYTE;   // 确认体 / Acknowledgement body
    bBad   : BOOL;                  // 入参非法 / Bad input
END_VAR
VAR
    i : INT;   // 循环变量 / Loop index
END_VAR

// 段 1｜预置
FC_DL_OpcUaSubAckFrameBuild := FALSE;
bBad := FALSE;
FOR i := 0 TO 7 BY 1 DO
    arrHdr[i] := BYTE#0;
END_FOR;

// 段 2｜域闸：订阅号 0 为无效订阅；序号 0 表示尚未收到任何通知，确认无意义
IF (dwSubId = 0) OR (dwSeqNo = 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜小端组帧（无填充，8 字节紧排）
arrHdr[0] := DWORD_TO_BYTE(dwSubId);
arrHdr[1] := DWORD_TO_BYTE(SHR(dwSubId, 8));
arrHdr[2] := DWORD_TO_BYTE(SHR(dwSubId, 16));
arrHdr[3] := DWORD_TO_BYTE(SHR(dwSubId, 24));
arrHdr[4] := DWORD_TO_BYTE(dwSeqNo);
arrHdr[5] := DWORD_TO_BYTE(SHR(dwSeqNo, 8));
arrHdr[6] := DWORD_TO_BYTE(SHR(dwSeqNo, 16));
arrHdr[7] := DWORD_TO_BYTE(SHR(dwSeqNo, 24));

FC_DL_OpcUaSubAckFrameBuild := TRUE;
END_FUNCTION
