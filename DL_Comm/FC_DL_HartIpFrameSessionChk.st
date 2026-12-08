(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartIpFrameSessionChk
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   HART-IP 报文头与会话一致性检查。
 *   校验版本、消息类型、载荷长度与状态码，判可处理/需忽略/应报错，
 *   并识别发布模式（Publish）与请求应答模式。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 HART-IP 规范报文头（版本/消息类型/消息ID/状态/长度/会话ID）与常见实现约束
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 版本 1..2；消息类型 0..2；载荷 0..1024；状态 0 表示成功
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nVersion          : INT ｜ 协议版本
// [IN] nMsgType          : INT ｜ 0 请求 1 应答 2 发布
// [IN] nMsgId            : INT ｜ 消息标识
// [IN] nStatus           : INT ｜ 状态码
// [IN] nPayloadLen       : INT ｜ 载荷长度
// [IN] nSessionId        : INT ｜ 会话标识
// [OUT] nAction           : INT ｜ 0 忽略 1 处理 2 报错
// [OUT] bPublish          : BOOL ｜ 发布模式
// 计算口径 / formula: 版本非法/长度越界→报错；状态非 0→忽略；会话 0→忽略；余为处理
// 调用示例 / usage:
//   nAct := FC_DL_HartIpFrameSessionChk(1, 0, 1, 0, 64, 7, bPub);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartIpFrameSessionChk : INT
VAR_INPUT
        nVersion    : INT ;  // 版本
        nMsgType    : INT ;  // 消息类型
        nMsgId      : INT ;  // 消息标识
        nStatus     : INT ;  // 状态码
        nPayloadLen : INT ;  // 载荷长度
        nSessionId  : INT ;  // 会话标识

END_VAR
VAR_OUTPUT
        nAction  : INT  ;  // 处理动作
        bPublish : BOOL ;  // 发布模式

END_VAR
        nAction := 0;
        bPublish := FALSE;
        (* 版本只接受 1 与 2，其余视为不兼容对接 *)
        IF (nVersion < 1) OR (nVersion > 2) THEN
            FC_DL_HartIpFrameSessionChk := 2;
            RETURN;
        END_IF;
        IF (nPayloadLen < 0) OR (nPayloadLen > 1024) THEN
            FC_DL_HartIpFrameSessionChk := 2;
            RETURN;
        END_IF;
        IF (nMsgType < 0) OR (nMsgType > 2) THEN
            FC_DL_HartIpFrameSessionChk := 2;
            RETURN;
        END_IF;
        bPublish := nMsgType = 2;
        (* 会话号为 0 表示尚未建链，请求需先建链 *)
        IF nSessionId = 0 THEN
            FC_DL_HartIpFrameSessionChk := 0;
            RETURN;
        END_IF;
        (* 状态非零为对端报错应答，不再向应用层投递 *)
        IF nStatus <> 0 THEN
            FC_DL_HartIpFrameSessionChk := 0;
            RETURN;
        END_IF;
        nAction := 1;
        FC_DL_HartIpFrameSessionChk := nAction;
END_FUNCTION
