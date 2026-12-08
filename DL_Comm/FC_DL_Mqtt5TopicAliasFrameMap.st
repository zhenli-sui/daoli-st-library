(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Mqtt5TopicAliasFrameMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   MQTT 5.0 主题别名（Topic Alias）双向映射与合法性检查。
 *   别名把长主题压成 2 字节整数，但别名只在单条连接内有效，且两个方向各自独立。
 *   规则：别名 1..65535，0 非法；发送方向别名不得超对端 Maximum Topic Alias；
 *   同一别名换绑不同主题必须显式覆盖并置位，否则订阅端会串主题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 MQTT 5.0 规范第 3.3.2.3.4 节主题别名与 Maximum Topic Alias 协商的公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 别名 1..65535；主题长度 1..65535；上限 0..65535（0 表示对端不支持别名）
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nAlias           : INT    ｜ 主题别名
// [IN  ] nAliasMax        : DINT   ｜ 对端 Maximum Topic Alias
// [IN  ] nTopicLen        : INT    ｜ 主题字节长度
// [IN  ] bAliasInUse      : BOOL   ｜ 该别名已绑定过
// [IN  ] bSameTopic       : BOOL   ｜ 与已绑定主题相同
// [OUT ] bUsable          : BOOL   ｜ 该别名可用于本主题
// [OUT ] bRebind          : BOOL   ｜ 换绑（同别名不同主题）
// [OUT ] bNeedFullTopic   : BOOL   ｜ 必须携带完整主题名
// [OUT ] bOk              : BOOL   ｜ 检查完成
// 计算口径 / formula: usable = alias in [1,alias_max] and topic_len>0；rebind = in_use and not same_topic；need_full = not in_use or rebind
// 调用示例 / usage:
//   bOk := FC_DL_Mqtt5TopicAliasFrameMap(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Mqtt5TopicAliasFrameMap : BOOL
VAR_INPUT
    nAlias         : INT    ;  // 主题别名
    nAliasMax      : DINT   ;  // 对端 Maximum Topic Alias
    nTopicLen      : INT    ;  // 主题字节长度
    bAliasInUse    : BOOL   ;  // 该别名已绑定过
    bSameTopic     : BOOL   ;  // 与已绑定主题相同

END_VAR
VAR_OUTPUT
    bUsable        : BOOL   ;  // 该别名可用于本主题
    bRebind        : BOOL   ;  // 换绑（同别名不同主题）
    bNeedFullTopic : BOOL   ;  // 必须携带完整主题名
    bOk            : BOOL   ;  // 检查完成

END_VAR
VAR CONSTANT
    DL_MQTT5_ALIAS_MIN : INT    := 1            ;  // 别名下限
    DL_MQTT5_ALIAS_MAXV : DINT   := 65535        ;  // 别名上限

END_VAR
    bOk := FALSE;
    bUsable := FALSE;
    bRebind := FALSE;
    bNeedFullTopic := TRUE;

    // 别名 0 是"不使用别名"的保留值，不能当映射键
    IF (nAlias < DL_MQTT5_ALIAS_MIN) OR (nAlias > DL_MQTT5_ALIAS_MAXV) THEN
        RETURN;
    END_IF;

    // 对端上限为 0 表示不支持别名，此时任何别名都不可用
    IF nAliasMax <= 0 THEN
        bNeedFullTopic := TRUE;
        bOk := TRUE;
        FC_DL_Mqtt5TopicAliasFrameMap := bOk;
        RETURN;
    END_IF;

    // 别名不得超对端协商上限，超了会被对端按协议错误断开
    IF nAlias > nAliasMax THEN
        bNeedFullTopic := TRUE;
        bOk := TRUE;
        FC_DL_Mqtt5TopicAliasFrameMap := bOk;
        RETURN;
    END_IF;

    // 主题长度必须为正，空主题无法建立映射
    IF nTopicLen < 1 THEN
        RETURN;
    END_IF;

    bUsable := TRUE;

    // 首次绑定必须带完整主题名；之后才允许只发别名
    IF bAliasInUse THEN
        IF bSameTopic THEN
            bNeedFullTopic := FALSE;
        ELSE
            bRebind := TRUE;
            bNeedFullTopic := TRUE;   // 换绑必须重发完整主题，否则订阅端串主题
        END_IF;
    ELSE
        bNeedFullTopic := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_Mqtt5TopicAliasFrameMap := bOk;
END_FUNCTION
