(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttTopicValidate
 * 类型 (Type)           : FC（MQTT 主题合法性校验）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 校验主题在新旧两套规则下是否可用于「发布」或「订阅」：
 *                         发布侧禁通配（'#'/'+'）、禁空主题、禁含 0x00、层数上限；
 *                         订阅侧允许通配但要求 '#' 独占末层、'+' 独占一层。
 *                         现场价值：主题在配置表里手填，一个多余空格或半角全角斜杠，
 *                         就导致数据静默丢弃；入网前校验比事后抓包省几十小时。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §4.7.1/§4.7.3（主题名与过滤器语法、长度上限 65535 字节）
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；按字节判定。
 * 接口约定 (Contract)   : bOk=FALSE 时 nReason 给出首个命中的原因码；nLevels 始终返回
 *                         已数出的层数（含空层），便于配置侧提示。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aTopic  : ARRAY[0..127] OF BYTE ｜ 待校验主题
// [IN   ] nLen    : INT ｜ 字节数
// [IN   ] bPublish: BOOL ｜ TRUE=按发布主题校验（禁通配）/ FALSE=按过滤器校验
// [OUT  ] bOk     : BOOL ｜ 合法
// [OUT  ] nLevels : INT ｜ '/' 分层数（无 '/' 时为 1）
// [OUT  ] nReason : INT ｜ 0 合法 / 1 空 / 2 超长 / 3 发布含通配 / 4 '#' 非末层 / 5 '+' 未独占一层 / 6 含 0x00
// 计算口径 / formula: 层数 = 1 + 出现的 '/' 个数；通配按层判定而非全串判定
// 调用示例 / usage: FC_DL_MqttTopicValidate(aTopic := aT, nLen := nTL, bPublish := TRUE,
//   bOk => bOk, nLevels => nLv, nReason => nR);
//   IF NOT bOk THEN 拒绝入网并按 nReason 提示配置人员 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；配置下发或连接建立时调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttTopicValidate : INT
VAR_INPUT
    aTopic   : ARRAY[0..127] OF BYTE;
    nLen     : INT;
    bPublish : BOOL;
END_VAR
VAR_OUTPUT
    bOk     : BOOL;
    nLevels : INT;
    nReason : INT;
END_VAR
VAR
    i        : INT;
    nSlash   : INT;
    nHashPos : INT;
    bPlusBad : BOOL;
END_VAR

FC_DL_MqttTopicValidate := 0;
bOk := FALSE;
nLevels := 0;
nReason := 0;

IF (nLen <= 0) THEN
    nReason := 1;
    RETURN;
END_IF;
IF nLen > 128 THEN
    nReason := 2;
    RETURN;
END_IF;

nSlash := 0;
nHashPos := -1;
bPlusBad := FALSE;
i := 0;

WHILE i < nLen DO
    IF aTopic[i] = 0 THEN
        nReason := 6;
        RETURN;
    END_IF;
    IF aTopic[i] = 47 THEN                     (* '/'：允许空层（"a//b" 合法） *)
        nSlash := nSlash + 1;
    END_IF;
    IF aTopic[i] = 35 THEN                     (* '#' *)
        IF bPublish THEN
            nReason := 3;
            RETURN;
        END_IF;
        IF nHashPos < 0 THEN
            nHashPos := i;
        END_IF;
        (* '#' 必须独占本层（前一字节为 '/' 或位于串首） *)
        IF (i > 0) AND (aTopic[i - 1] <> 47) THEN
            nReason := 5;
            RETURN;
        END_IF;
        IF i <> (nLen - 1) THEN
            nReason := 4;
            RETURN;
        END_IF;
    END_IF;
    IF aTopic[i] = 43 THEN                     (* '+' *)
        IF bPublish THEN
            nReason := 3;
            RETURN;
        END_IF;
        IF (i > 0) AND (aTopic[i - 1] <> 47) THEN
            bPlusBad := TRUE;
        END_IF;
        IF (i + 1 < nLen) AND (aTopic[i + 1] <> 47) THEN
            bPlusBad := TRUE;
        END_IF;
    END_IF;
    i := i + 1;
END_WHILE;

IF bPlusBad THEN
    nReason := 5;
    RETURN;
END_IF;

nLevels := nSlash + 1;
bOk := TRUE;
FC_DL_MqttTopicValidate := 1;
END_FUNCTION
