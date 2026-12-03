(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttClientIdCheck
 * 类型 (Type)           : FC（MQTT ClientId 合法性校验）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 校验客户端标识：3.1.1 要求客户端只能使用 1~23 个 UTF-8 字符
 *                         且仅限 0-9a-zA-Z（服务端可放宽，但必须由配置显式允许）；
 *                         零长度 ClientId 仅在 CleanSession=1 时允许。同时给出首个
 *                         非法字符位置与非法字符个数，便于配置界面直接指出错在哪。
 *                         现场价值：产线多台同型号网关默认出厂 ID 相同，上线后互相
 *                         顶掉对方连接（后连者踢前者），排查时表现为「随机掉线」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §3.1.3.1（ClientId 字符集与长度、零长度与 CleanSession 关系、
 *                         同 ID 后连顶替前者）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；按字节判定。
 * 接口约定 (Contract)   : bAllowLong=TRUE 表示本端允许超过 23 字符（须与 broker 配置一致，
 *                         否则会被拒连并返回 0x02 标识无效）。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aId           : ARRAY[0..63] OF BYTE ｜ ClientId 字节
// [IN   ] nLen          : INT ｜ 字节数（0 表示零长度 ID）
// [IN   ] bCleanSession : BOOL ｜ 本次连接是否 CleanSession=1
// [IN   ] bAllowLong    : BOOL ｜ 是否允许超过 23 个字符（服务端放宽）
// [OUT  ] bOk        : BOOL ｜ 合法
// [OUT  ] nReason    : INT ｜ 0 合法 / 1 零长度且非 CleanSession / 2 超长 / 3 含非法字符
// [OUT  ] nBadChar   : INT ｜ 非法字符个数
// [OUT  ] nFirstBad  : INT ｜ 首个非法字符下标；无则 -1
// [OUT  ] nEffLen    : INT ｜ 有效字符数（等于 nLen，供上层显示）
// 计算口径 / formula: 合法字符集 = [0-9] ∪ [A-Z] ∪ [a-z]
// 调用示例 / usage: FC_DL_MqttClientIdCheck(aId := aCid, nLen := nCidLen,
//   bCleanSession := TRUE, bAllowLong := FALSE, bOk => bOk, nReason => nR,
//   nBadChar => nBC, nFirstBad => nFB, nEffLen => nEL);
//   IF NOT bOk THEN 拒绝上线并在 HMI 提示「第 nFB 位非法字符」 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；连接建立前调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttClientIdCheck : INT
VAR_INPUT
    aId           : ARRAY[0..63] OF BYTE;
    nLen          : INT;
    bCleanSession : BOOL;
    bAllowLong    : BOOL;
END_VAR
VAR_OUTPUT
    bOk       : BOOL;
    nReason   : INT;
    nBadChar  : INT;
    nFirstBad : INT;
    nEffLen   : INT;
END_VAR
VAR
    i   : INT;
    nCh : INT;
    bChOk : BOOL;
END_VAR

FC_DL_MqttClientIdCheck := 0;
bOk := FALSE;
nReason := 0;
nBadChar := 0;
nFirstBad := -1;
nEffLen := 0;

IF (nLen < 0) OR (nLen > 64) THEN
    nReason := 2;
    FC_DL_MqttClientIdCheck := -1;
    RETURN;
END_IF;

nEffLen := nLen;

IF nLen = 0 THEN
    IF bCleanSession THEN
        bOk := TRUE;                           (* 零长度 + CleanSession=1 合法（服务端分配） *)
        FC_DL_MqttClientIdCheck := 1;
    ELSE
        nReason := 1;
    END_IF;
    RETURN;
END_IF;

IF (nLen > 23) AND (NOT bAllowLong) THEN
    nReason := 2;
    RETURN;
END_IF;

i := 0;
WHILE i < nLen DO
    nCh := BYTE_TO_INT(aId[i]);
    bChOk := FALSE;
    IF (nCh >= 48) AND (nCh <= 57) THEN        (* 0-9 *)
        bChOk := TRUE;
    ELSIF (nCh >= 65) AND (nCh <= 90) THEN     (* A-Z *)
        bChOk := TRUE;
    ELSIF (nCh >= 97) AND (nCh <= 122) THEN    (* a-z *)
        bChOk := TRUE;
    END_IF;
    IF NOT bChOk THEN
        nBadChar := nBadChar + 1;
        IF nFirstBad < 0 THEN
            nFirstBad := i;
        END_IF;
    END_IF;
    i := i + 1;
END_WHILE;

IF nBadChar > 0 THEN
    nReason := 3;
    RETURN;
END_IF;

bOk := TRUE;
FC_DL_MqttClientIdCheck := 1;
END_FUNCTION
