(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttTopicMatchFilter
 * 类型 (Type)           : FC（MQTT 订阅过滤器与主题匹配）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 判定一条主题是否被某个订阅过滤器命中，支持 MQTT 的两种
 *                         通配：'+' 匹配恰好一层、'#' 匹配其余所有层（且 '#' 必须是
 *                         最后一层，'sport/#' 同时匹配 'sport' 本身）。
 *                         另实现 '$SYS' 规则：以 '$' 开头的主题不被首层通配匹配。
 *                         现场价值：边缘网关本地也要做订阅过滤，规则写错就是
 *                         「该报的没报、不该报的刷屏」，且上位机侧完全看不出来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §4.7 Topic Names and Topic Filters（含 +/# 语义与 $ 保留）
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         按字节比较，UTF-8 多字节字符按字节等值比较同样成立。
 * 接口约定 (Contract)   : 主题与过滤器均以字节数组 + 长度传入（不依赖 STRING 语义）；
 *                         bBadFilter=TRUE 表示过滤器本身非法（'+' 未独占一层、
 *                         '#' 不在末层），此时 bMatch 不可信。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aTopic    : ARRAY[0..127] OF BYTE ｜ 主题字节（不含结尾 0）
// [IN   ] nTopicLen : INT ｜ 主题字节数（0~128）
// [IN   ] aFilter   : ARRAY[0..127] OF BYTE ｜ 过滤器字节
// [IN   ] nFilterLen: INT ｜ 过滤器字节数（0~128）
// [OUT  ] bMatch      : BOOL ｜ 命中
// [OUT  ] bBadFilter  : BOOL ｜ 过滤器非法
// [OUT  ] nReason     : INT ｜ 0 正常 / 1 '+' 未独占一层 / 2 '#' 不在末层 / 3 长度越界
// 计算口径 / formula: 逐层比较；'+' 层跳过；'#' 层直接命中剩余全部层
// 调用示例 / usage: FC_DL_MqttTopicMatchFilter(aTopic := aT, nTopicLen := nTL,
//   aFilter := aF, nFilterLen := nFL, bMatch => bM, bBadFilter => bBF, nReason => nR);
//   IF bBF THEN 配置错误告警 ELSIF bM THEN 投递该订阅 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；每条入站主题对每条订阅调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttTopicMatchFilter : INT
VAR_INPUT
    aTopic     : ARRAY[0..127] OF BYTE;
    nTopicLen  : INT;
    aFilter    : ARRAY[0..127] OF BYTE;
    nFilterLen : INT;
END_VAR
VAR_OUTPUT
    bMatch     : BOOL;
    bBadFilter : BOOL;
    nReason    : INT;
END_VAR
VAR
    i         : INT;
    j         : INT;
    iEnd      : INT;
    jEnd      : INT;
    n         : INT;
    bLevelWild: BOOL;
    bHashInLevel: BOOL;
    bSame     : BOOL;
    bDone     : BOOL;
    bTopicEnd : BOOL;
    bFiltEnd  : BOOL;
    nGuard    : INT;
END_VAR

FC_DL_MqttTopicMatchFilter := 0;
bMatch := FALSE;
bBadFilter := FALSE;
nReason := 0;

IF (nTopicLen < 0) OR (nTopicLen > 128) OR (nFilterLen < 0) OR (nFilterLen > 128) THEN
    bBadFilter := TRUE;
    nReason := 3;
    RETURN;
END_IF;

IF nFilterLen = 0 THEN
    RETURN;                                    (* 空过滤器不匹配任何主题 *)
END_IF;

(* $ 保留主题不被首层通配命中（§4.7.2） *)
IF (nTopicLen > 0) AND (aTopic[0] = 36) THEN      (* '$' *)
    IF aFilter[0] = 35 THEN                        (* '#' *)
        RETURN;
    END_IF;
    IF aFilter[0] = 43 THEN                        (* '+' *)
        RETURN;
    END_IF;
END_IF;

i := 0;
j := 0;
bDone := FALSE;
nGuard := 0;

WHILE NOT bDone AND (nGuard < 256) DO
    nGuard := nGuard + 1;
    bTopicEnd := (i >= nTopicLen);
    bFiltEnd := (j >= nFilterLen);

    (* 1) 当前层是 '#'：必须为过滤器最后一字节 *)
    IF (NOT bFiltEnd) AND (aFilter[j] = 35) THEN
        IF j <> (nFilterLen - 1) THEN
            bBadFilter := TRUE;
            nReason := 2;
        ELSE
            bMatch := TRUE;
        END_IF;
        bDone := TRUE;

    (* 2) 双方都到末尾 → 完全相等 *)
    ELSIF bTopicEnd AND bFiltEnd THEN
        bMatch := TRUE;
        bDone := TRUE;

    (* 3) 主题已尽、过滤器还剩 "/#" → 父层规则命中 *)
    ELSIF bTopicEnd AND (j + 2 = nFilterLen) AND (aFilter[j] = 47) AND (aFilter[j + 1] = 35) THEN
        bMatch := TRUE;
        bDone := TRUE;

    (* 4) 任一方先尽 → 不匹配 *)
    ELSIF bTopicEnd OR bFiltEnd THEN
        bDone := TRUE;

    ELSE
        (* 取本层边界：iEnd/jEnd 指向 '/' 或末尾 *)
        iEnd := i;
        WHILE (iEnd < nTopicLen) AND (aTopic[iEnd] <> 47) DO
            iEnd := iEnd + 1;
        END_WHILE;
        jEnd := j;
        bLevelWild := FALSE;
        bHashInLevel := FALSE;
        WHILE (jEnd < nFilterLen) AND (aFilter[jEnd] <> 47) DO
            IF aFilter[jEnd] = 43 THEN             (* '+' *)
                bLevelWild := TRUE;
            END_IF;
            IF aFilter[jEnd] = 35 THEN             (* '#' 夹在层内 → 非法 *)
                bHashInLevel := TRUE;
            END_IF;
            jEnd := jEnd + 1;
        END_WHILE;

        IF bHashInLevel THEN
            bBadFilter := TRUE;
            nReason := 2;
            bDone := TRUE;
        ELSIF bLevelWild THEN
            (* '+' 必须独占一层 *)
            IF (jEnd - j) <> 1 THEN
                bBadFilter := TRUE;
                nReason := 1;
                bDone := TRUE;
            END_IF;
        ELSE
            bSame := TRUE;
            IF (iEnd - i) <> (jEnd - j) THEN
                bSame := FALSE;
            ELSE
                n := 0;
                WHILE n < (iEnd - i) DO
                    IF aTopic[i + n] <> aFilter[j + n] THEN
                        bSame := FALSE;
                    END_IF;
                    n := n + 1;
                END_WHILE;
            END_IF;
            IF NOT bSame THEN
                bDone := TRUE;
            END_IF;
        END_IF;

        IF NOT bDone THEN
            (* 跳过本层与分隔符 *)
            IF (iEnd < nTopicLen) AND (aTopic[iEnd] = 47) THEN
                i := iEnd + 1;
            ELSE
                i := nTopicLen;
            END_IF;
            IF (jEnd < nFilterLen) AND (aFilter[jEnd] = 47) THEN
                j := jEnd + 1;
            ELSE
                j := nFilterLen;
            END_IF;
        END_IF;
    END_IF;
END_WHILE;

FC_DL_MqttTopicMatchFilter := 1;
IF bBadFilter THEN
    FC_DL_MqttTopicMatchFilter := -1;
    bMatch := FALSE;
END_IF;
END_FUNCTION
