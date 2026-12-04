(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipUnconnectedSendWrap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   组装 CIP 服务 0x52（Unconnected_Send）的封装体，用于把一条普通 CIP 报文
 *   经 UCMM（未连接报文管理器）投递到目标设备（含跨网段路由）。
 *   结构：[0x52][优先级/时间滴答 1B][连接超时滴答 1B][内嵌报文长 2B][内嵌报文]
 *         [补位至偶][路由路径字数 1B][路由路径][补位至偶]
 *   ① **内嵌报文长是"未补位的原始长"**，补位字节不计入长度——把补位算进长度，
 *      对端会多读 1 字节并把路由路径首字节当成内嵌报文的尾巴，报 0x13 数据不足；
 *   ② 路由路径的字数 = 字节数 / 2，且必须为偶数：奇数路由路径是拼装错误，
 *      不能"向上取整"混过去，否则对端按字数×2 读越界；
 *   ③ 优先级只占高 4 位、时间滴答占低 4 位，同字节不同位域，别写成两个字节。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 2-3.5 节
 *                         （UCMM 报文封装）、第 3-5.5.5 节（Unconnected_Send）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT
 * 接口约定 (Contract)   : abyBuf 容量 ≥128；内嵌报文 ≤96 字节，路由路径 ≤8 字节且偶数长
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nPriority   : INT  ｜ 优先级 0..3（0 最高，3 最低）
// [IN ] nTickTime   : INT ｜ 时间滴答编码 0..15（0=1s，1=2s，2=4s … 每级翻倍）
// [IN ] nTimeoutTick: INT ｜ 连接超时滴答 0..255
// [IN ] abyEmbed    : ARRAY[0..95] OF BYTE ｜ 内嵌 CIP 报文（服务码起）
// [IN ] nEmbedLen   : INT  ｜ 内嵌报文原始长度（不含补位）
// [IN ] abyRoute    : ARRAY[0..7] OF BYTE ｜ 路由路径（端口段+链路地址段，须偶数长）
// [IN ] nRouteLen   : INT  ｜ 路由路径字节数（0 表示直连、不路由）
// [IN_OUT] abyBuf   : ARRAY[0..127] OF BYTE ｜ 输出封装报文
// [OUT] nLen        : INT  ｜ 封装报文总字节数（偶数）
// [OUT] bBad        : BOOL ｜ 入参越界 / 路由路径奇数长
// [RET] 成功        : BOOL
// 计算口径 / formula: 1+2+2+embed+pad(embed)+1+route+pad(route)
// 调用示例 / usage:
//   // 内嵌 6 字节 Get_Attribute_Single、无路由（直连）
//   bOk := FC_DL_EnipUnconnectedSendWrap(nPriority := 0, nTickTime := 0, nTimeoutTick := 10,
//            abyEmbed := aMsg, nEmbedLen := 6, abyRoute := aEmpty, nRouteLen := 0,
//            abyBuf := aOut, nLen => nL, bBad => bB);
//   // → 52 00 0A 06 00 [6B 内嵌] 00 00  （内嵌 6 已偶，无需补；路由 0 → 字数字节 0）
// 扫描周期 / scan:  每发一条未连接请求调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipUnconnectedSendWrap : BOOL
VAR_INPUT
    nPriority    : INT;                       // 优先级 0..3 / priority
    nTickTime    : INT;                       // 滴答编码 0..15 / tick encoding
    nTimeoutTick : INT;                       // 超时滴答 / timeout ticks
    abyEmbed     : ARRAY[0..95] OF BYTE;      // 内嵌报文 / embedded message
    nEmbedLen    : INT;                       // 内嵌长度 / embedded length
    abyRoute     : ARRAY[0..7] OF BYTE;       // 路由路径 / route path
    nRouteLen    : INT;                       // 路由长度 / route length in bytes
END_VAR
VAR_IN_OUT
    abyBuf       : ARRAY[0..127] OF BYTE;     // 输出封装 / out frame
END_VAR
VAR_OUTPUT
    nLen         : INT;                       // 总长度 / total length
    nRouteWords  : INT;                       // 路由字数 / route path size in words
    bBad         : BOOL;                      // 入参非法 / bad input
END_VAR
VAR
    nPos         : INT;
    i            : INT;
    byCtrl       : BYTE;
END_VAR
VAR CONSTANT
    DL_SVC_UNCONN_SEND : BYTE := 16#52;
    DL_EMBED_MAX       : INT := 96;
    DL_ROUTE_MAX       : INT := 8;
    DL_PRIO_MAX        : INT := 3;
    DL_TICK_MAX        : INT := 15;
END_VAR

FC_DL_EnipUnconnectedSendWrap := FALSE;
nLen := 0; nRouteWords := 0; bBad := FALSE;
FOR i := 0 TO 127 DO
    abyBuf[i] := 0;
END_FOR;

// 段 1｜入参校验（路由长度必须偶数：奇数无法折成字数）
IF (nPriority < 0) OR (nPriority > DL_PRIO_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nTickTime < 0) OR (nTickTime > DL_TICK_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nTimeoutTick < 0) OR (nTimeoutTick > 255) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nEmbedLen < 1) OR (nEmbedLen > DL_EMBED_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nRouteLen < 0) OR (nRouteLen > DL_ROUTE_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nRouteLen MOD 2) <> 0 THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜服务码 + 优先级/滴答字节（高 4 位优先级、低 4 位滴答）
byCtrl := DWORD_TO_BYTE(DINT_TO_DWORD(nPriority * 16 + nTickTime));
abyBuf[0] := DL_SVC_UNCONN_SEND;
abyBuf[1] := byCtrl;
abyBuf[2] := DWORD_TO_BYTE(DINT_TO_DWORD(nTimeoutTick));
nPos := 3;

// 段 3｜内嵌报文长（2 字节小端，原始长不带补位）
abyBuf[nPos] := DWORD_TO_BYTE(DINT_TO_DWORD(nEmbedLen));
abyBuf[nPos + 1] := DWORD_TO_BYTE(SHR(DINT_TO_DWORD(nEmbedLen), 8));
nPos := nPos + 2;

// 段 4｜内嵌报文
FOR i := 0 TO nEmbedLen - 1 DO
    abyBuf[nPos] := abyEmbed[i];
    nPos := nPos + 1;
END_FOR;

// 段 5｜内嵌报文后补位至偶（补位不属于内嵌报文，故不回头改长度字段）
IF (nEmbedLen MOD 2) <> 0 THEN
    abyBuf[nPos] := 0;
    nPos := nPos + 1;
END_IF;

// 段 6｜路由路径字数（0 表示直连）
nRouteWords := nRouteLen / 2;
abyBuf[nPos] := DWORD_TO_BYTE(DINT_TO_DWORD(nRouteWords));
nPos := nPos + 1;

// 段 7｜路由路径
IF nRouteLen > 0 THEN
    FOR i := 0 TO nRouteLen - 1 DO
        abyBuf[nPos] := abyRoute[i];
        nPos := nPos + 1;
    END_FOR;
    IF (nRouteLen MOD 2) <> 0 THEN
        abyBuf[nPos] := 0;
        nPos := nPos + 1;                       // 防御：偶数校验已挡住，保留结构完整
    END_IF;
END_IF;

nLen := nPos;
FC_DL_EnipUnconnectedSendWrap := TRUE;
END_FUNCTION
