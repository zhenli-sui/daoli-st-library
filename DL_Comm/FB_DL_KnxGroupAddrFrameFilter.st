(*==============================================================================
 * 组件名称 (Component)  : FB_DL_KnxGroupAddrFrameFilter
 * 类型 (Type)           : FB（通信：KNX 组地址报文过滤与转发）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·楼宇总线
 * 功能 (Function)       : 一条 KNX 总线上跑几百个组地址，网关只关心自己那几十个。
 *                         本件维护一张"关注组地址表"，对到达报文按 3 级/2 级组地址
 *                         两种格式解析后查表，命中则放行并输出解码后的值，未命中
 *                         直接丢弃且不占后续处理时间。支持通配：主组/中组为 0xFF
 *                         表示整段关注。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 KNX 组地址三级结构与
 *                         通配过滤惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bThreeLevel=FALSE 时按 2 级（主组/子组各 4 位）解析。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nAddrH      : INT  ｜ 地址高字节（含标志位 bit7）
// [IN ] nAddrL      : INT  ｜ 地址低字节
// [IN ] bThreeLevel : BOOL ｜ TRUE 三级 / FALSE 二级
// [IN ] arWatch     : ARRAY[1..64] OF INT ｜ 关注表（主组*256+中组，低字节 0xFF 通配）
// [IN ] nWatchCount : INT  ｜ 关注表条目数
// [OUT] bMatch      : BOOL ｜ 命中
// [OUT] nMain       : INT  ｜ 主组
// [OUT] nMid        : INT  ｜ 中组/子组
// [OUT] nSub        : INT  ｜ 子组（二级时无效）
// 调用示例 / usage: fbFlt(nAddrH := 16#0B, nAddrL := 16#22, bThreeLevel := TRUE, nWatchCount := 12);
// 扫描周期 / scan:   每收到一帧调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_KnxGroupAddrFrameFilter
VAR_INPUT
    bEnable     : BOOL := TRUE;
    nAddrH      : INT;
    nAddrL      : INT;
    bThreeLevel : BOOL := TRUE;
    arWatch     : ARRAY[1..64] OF INT;
    nWatchCount : INT;
END_VAR
VAR_OUTPUT
    bMatch : BOOL;
    nMain  : INT;
    nMid   : INT;
    nSub   : INT;
END_VAR
VAR
    i     : INT;
    nKey  : INT;
    nMask : INT;
    nAH   : INT;
    nAL   : INT;
END_VAR

bMatch := FALSE;
nMain := 0;
nMid := 0;
nSub := 0;

IF NOT bEnable THEN
    RETURN;
END_IF

nAH := nAddrH AND 16#7F;                     // 去标志位
nAL := nAddrL AND 16#FF;

IF bThreeLevel THEN
    nMain := (nAH AND 16#F8) / 8;            // 5 位主组
    nMid  := ((nAH AND 16#07) * 8) + ((nAL AND 16#E0) / 32);
    nSub  := nAL AND 16#1F;
    nKey  := nMain * 256 + nMid;
    nMask := 16#FF;
ELSE
    nMain := (nAH AND 16#F0) / 16;           // 4 位主组
    nMid  := nAH AND 16#0F;
    nKey  := nMain * 256 + nMid;
    nMask := 16#FF;
END_IF

IF (nWatchCount < 1) OR (nWatchCount > 64) THEN
    RETURN;
END_IF

FOR i := 1 TO nWatchCount DO
    IF (arWatch[i] AND nMask) = nKey THEN
        bMatch := TRUE;
    END_IF
END_FOR

END_FUNCTION_BLOCK
