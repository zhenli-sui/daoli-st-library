(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttSnFrameMsgTypeDecode
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   MQTT-SN 报文类型与标志位解析。
 *   按报文类型码归入管理/连接/发布/订阅/心跳/QoS/错误七类，
 *   并从标志字节拆出 DUP、QoS、RETAIN 与主题标识类型。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 MQTT-SN v1.2 报文类型表与标志字节位定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 类型码 0..31；标志 0..255
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nMsgType          : INT ｜ 报文类型 0..31
// [IN] nFlags            : INT ｜ 标志字节
// [OUT] nQos              : INT ｜ QoS 0..3
// [OUT] bDup              : BOOL ｜ 重发标志
// [OUT] bRetain           : BOOL ｜ 保留标志
// [OUT] nTopicType        : INT ｜ 0 普通 1 预定义 2 短名
// 计算口径 / formula: qos=(f/2) MOD 4；dup=f MOD 2；retain=(f/16) MOD 2；topic=(f/32) MOD 4
// 调用示例 / usage:
//   nCls := FC_DL_MqttSnFrameMsgTypeDecode(12, 16#30, nQos, bDup, bRet, nTT);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttSnFrameMsgTypeDecode : INT
VAR_INPUT
        nMsgType : INT ;  // 报文类型
        nFlags   : INT ;  // 标志字节

END_VAR
VAR_OUTPUT
        nQos      : INT  ;  // QoS
        bDup      : BOOL ;  // 重发
        bRetain   : BOOL ;  // 保留
        nTopicType: INT  ;  // 主题类型

END_VAR
        nQos := 0;
        bDup := FALSE;
        bRetain := FALSE;
        nTopicType := 0;
        IF (nMsgType < 0) OR (nMsgType > 31) THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 9;
            RETURN;
        END_IF;
        IF (nFlags < 0) OR (nFlags > 255) THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 9;
            RETURN;
        END_IF;
        (* 标志位：bit0 DUP，bit1-2 QoS，bit4 RETAIN，bit5-6 主题类型 *)
        bDup := (nFlags MOD 2) = 1;
        nQos := (nFlags / 2) MOD 4;
        bRetain := ((nFlags / 16) MOD 2) = 1;
        nTopicType := (nFlags / 32) MOD 4;
        (* 类型码分段：0-4 管理 5-6 连接 12-14 发布 0x0A 订阅 *)
        IF nMsgType <= 4 THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 0;
        ELSIF (nMsgType >= 5) AND (nMsgType <= 8) THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 1;
        ELSIF (nMsgType >= 12) AND (nMsgType <= 14) THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 2;
        ELSIF (nMsgType >= 10) AND (nMsgType <= 11) THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 3;
        ELSIF (nMsgType = 22) OR (nMsgType = 23) THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 4;
        ELSIF (nMsgType >= 16) AND (nMsgType <= 18) THEN
            FC_DL_MqttSnFrameMsgTypeDecode := 5;
        ELSE
            FC_DL_MqttSnFrameMsgTypeDecode := 9;
        END_IF;
END_FUNCTION
