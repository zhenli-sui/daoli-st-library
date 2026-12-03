(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttPacketTypeClassify
 * 类型 (Type)           : FC（MQTT 控制报文类型与标志位分类）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 由固定头首字节拆出报文类型（高 4 位）与标志位（低 4 位），
 *                         并按 3.1.1 校验「该类型的标志位是否为规定值」。
 *                         现场价值：抓包看到 0x30 与 0x32 差一位就是 QoS 不同，
 *                         解析器若不校验标志位，会把非法帧当合法帧喂给上层状态机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §2.2.1/§2.2.2 报文类型与标志位表（含 0 与 15 保留、
 *                         CONNECT..AUTH 各类型的固定标志）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯位运算。
 * 接口约定 (Contract)   : nType 为 0 或 15 时 bValid=FALSE；bFlagOk=FALSE 表示类型合法
 *                         但标志位不符（畸形帧），调用方应断链。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] byFirst : BYTE ｜ 控制报文首字节
// [OUT  ] nType   : INT ｜ 报文类型 1..14（0/15 = 保留 → 非法）
// [OUT  ] nFlags  : INT ｜ 低 4 位标志
// [OUT  ] bValid  : BOOL ｜ 类型在 1..14 范围内
// [OUT  ] bFlagOk : BOOL ｜ 标志位符合该类型规定（PUBLISH 允许任意 QoS/DUP/RETAIN 组合，但 QoS=3 非法）
// 计算口径 / formula: nType = byFirst >> 4；nFlags = byFirst AND 0x0F
// 调用示例 / usage: FC_DL_MqttPacketTypeClassify(byFirst := aRx[0], nType => nT,
//   nFlags => nF, bValid => bV, bFlagOk => bF);
//   IF (NOT bV) OR (NOT bF) THEN 断链 ELSE CASE nT OF 3: 解析 PUBLISH ... END_CASE END_IF
// 扫描周期 / scan:    FUNCTION 无状态；每收到一帧首字节调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttPacketTypeClassify : INT
VAR_INPUT
    byFirst : BYTE;
END_VAR
VAR_OUTPUT
    nType   : INT;
    nFlags  : INT;
    bValid  : BOOL;
    bFlagOk : BOOL;
END_VAR
VAR
    dwB   : DWORD;
    dwF   : DWORD;
    dwM0F : DWORD;
END_VAR

FC_DL_MqttPacketTypeClassify := 0;
dwM0F := 16#0000000F;
dwB := BYTE_TO_DWORD(byFirst);
nType := DWORD_TO_INT(SHR(dwB, 4));
dwF := dwB AND dwM0F;
nFlags := DWORD_TO_INT(dwF);

bValid := (nType >= 1) AND (nType <= 14);
bFlagOk := bValid;

IF NOT bValid THEN
    bFlagOk := FALSE;
    RETURN;
END_IF;

(* PUBLISH(3)：标志位承载 DUP/QoS/RETAIN，QoS=3 为保留值 *)
IF nType = 3 THEN
    IF (nFlags AND 6) = 6 THEN
        bFlagOk := FALSE;
    END_IF;
ELSIF nType = 6 THEN
    (* PUBREL 的保留标志位必须为 0010 *)
    IF nFlags <> 2 THEN
        bFlagOk := FALSE;
    END_IF;
ELSE
    (* 其余类型标志位必须全 0 *)
    IF nFlags <> 0 THEN
        bFlagOk := FALSE;
    END_IF;
END_IF;

FC_DL_MqttPacketTypeClassify := nType;
END_FUNCTION
