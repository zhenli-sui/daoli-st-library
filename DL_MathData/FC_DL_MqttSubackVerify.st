(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttSubackVerify
 * 类型 (Type)           : FC（MQTT SUBACK 返回码解析与请求一致性校验）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 解析 SUBACK 载荷的返回码序列，与本次 SUBSCRIBE 请求的
 *                         QoS 序列逐项对账：授予码只能是 0x00/0x01/0x02/0x80，
 *                         且不得高于请求值（高于即为 broker 越权提级，必须报错）；
 *                         同时统计失败项数、最高授予 QoS、是否全失败、码数是否
 *                         与请求数一致。
 *                         现场价值：整批订阅里只要有一条 0x80 被忽略，那路数据就
 *                         永远不来，而上层以为订阅成功——这类「静默缺数」最难定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §3.9.3（SUBACK 返回码表与逐项对应关系）、§3.8.4
 *                         （授予 QoS 不得高于请求值）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯整数运算。
 * 接口约定 (Contract)   : 请求与返回码数量不一致时 bCountMismatch=TRUE，此时仅比对
 *                         两者较短的前 n 项，其余项不计入统计。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] anReqQos  : ARRAY[0..7] OF INT ｜ 本次请求的各级 QoS（0~2）
// [IN   ] nReqCount : INT ｜ 请求项数
// [IN   ] aCodes    : ARRAY[0..7] OF BYTE ｜ SUBACK 载荷返回码
// [IN   ] nCodeCount: INT ｜ 返回码个数
// [OUT  ] nChecked     : INT ｜ 实际比对的项数
// [OUT  ] nGrantedMax  : INT ｜ 最高授予 QoS；无成功项时为 -1
// [OUT  ] nFailCount   : INT ｜ 返回 0x80 的项数
// [OUT  ] bAllFail     : BOOL ｜ 全部失败（且至少一项）
// [OUT  ] bBadCode     : BOOL ｜ 出现非法返回码（非 0/1/2/0x80）
// [OUT  ] bOverGrant   : BOOL ｜ 授予 QoS 高于请求值
// [OUT  ] bCountMismatch: BOOL ｜ 码数与请求数不一致
// 计算口径 / formula: 授予 QoS = 返回码（0/1/2）；0x80 = 失败；其余 = 非法
// 调用示例 / usage: FC_DL_MqttSubackVerify(anReqQos := anReq, nReqCount := nReqN,
//   aCodes := aPay, nCodeCount := nCodeN, nChecked => nChk, nGrantedMax => nMaxQ,
//   nFailCount => nFail, bAllFail => bAll, bBadCode => bBad, bOverGrant => bOver,
//   bCountMismatch => bMis);
//   IF bBad OR bOver OR bCountMismatch THEN 断链重连 ELSE 按 nFail 告警 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；每次收到 SUBACK 调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttSubackVerify : INT
VAR_INPUT
    anReqQos   : ARRAY[0..7] OF INT;
    nReqCount  : INT;
    aCodes     : ARRAY[0..7] OF BYTE;
    nCodeCount : INT;
END_VAR
VAR_OUTPUT
    nChecked      : INT;
    nGrantedMax   : INT;
    nFailCount    : INT;
    bAllFail      : BOOL;
    bBadCode      : BOOL;
    bOverGrant    : BOOL;
    bCountMismatch: BOOL;
END_VAR
VAR
    i     : INT;
    nCode : INT;
    nCmp  : INT;
END_VAR

FC_DL_MqttSubackVerify := 0;
nChecked := 0;
nGrantedMax := -1;
nFailCount := 0;
bAllFail := FALSE;
bBadCode := FALSE;
bOverGrant := FALSE;
bCountMismatch := FALSE;

IF (nReqCount < 0) OR (nReqCount > 8) OR (nCodeCount < 0) OR (nCodeCount > 8) THEN
    bBadCode := TRUE;
    FC_DL_MqttSubackVerify := -1;
    RETURN;
END_IF;

IF nReqCount <> nCodeCount THEN
    bCountMismatch := TRUE;
END_IF;

nCmp := nReqCount;
IF nCodeCount < nCmp THEN
    nCmp := nCodeCount;
END_IF;

i := 0;
WHILE i < nCmp DO
    nCode := BYTE_TO_INT(aCodes[i]);
    nChecked := nChecked + 1;
    IF nCode = 128 THEN                        (* 0x80 失败 *)
        nFailCount := nFailCount + 1;
    ELSIF (nCode = 0) OR (nCode = 1) OR (nCode = 2) THEN
        IF nCode > anReqQos[i] THEN
            bOverGrant := TRUE;
        END_IF;
        IF nCode > nGrantedMax THEN
            nGrantedMax := nCode;
        END_IF;
    ELSE
        bBadCode := TRUE;
    END_IF;
    i := i + 1;
END_WHILE;

IF (nChecked > 0) AND (nFailCount = nChecked) THEN
    bAllFail := TRUE;
END_IF;

FC_DL_MqttSubackVerify := nChecked;
END_FUNCTION
