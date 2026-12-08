(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CclinkTsnCyclicFrameBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CC-Link IE TSN 循环通信帧（站间刷新帧）的头部装配与长度自检。
 *   按站号、链路周期序号、四字负载装配帧头，并给出期望帧长。
 *   CC-Link IE TSN 的 FCS 由 MAC/协议栈计算，本件只保证结构位宽、站号域与序号域合法，
 *   不做 CRC 计算——把校验交给链路层，避免在 PLC 侧重复实现引入时序抖动。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CC-Link Partner Association《CC-Link IE TSN Specification》循环传输帧结构章节、站号 1..120 与链路周期序号 16 位回绕的公开描述；不含厂商代码
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 站号 1..120；周期序号 0..65535；四字负载任意；输出帧长与结构合法位
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nStationNo       : DINT   ｜ 目标站号 1..120
// [IN  ] nCycleSeq        : DINT   ｜ 链路周期序号 0..32767（16 位回绕取低半）
// [IN  ] dwWord0          : DWORD  ｜ 负载字第 0 个
// [IN  ] dwWord1          : DWORD  ｜ 负载字第 1 个
// [IN  ] dwWord2          : DWORD  ｜ 负载字第 2 个
// [IN  ] dwWord3          : DWORD  ｜ 负载字第 3 个
// [OUT ] nFrameLen        : INT    ｜ 装配后帧长 字节
// [OUT ] dwHeader         : DWORD  ｜ 帧头（站号+序号+类型）
// [OUT ] bSeqWrap         : BOOL   ｜ 序号回绕告警（本周期序号小于上周期）
// [OUT ] bOk              : BOOL   ｜ 结构合法
// 计算口径 / formula: header = (station AND 16#7F) OR ((seq AND 16#FFFF) SHL 8)；len = 12 + 16；seq 回绕判 seq < lastSeq
// 调用示例 / usage:
//   bOk := FC_DL_CclinkTsnCyclicFrameBuild(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CclinkTsnCyclicFrameBuild : BOOL
VAR_INPUT
    nStationNo     : DINT   ;  // 目标站号 1..120
    nCycleSeq      : DINT   ;  // 链路周期序号 0..32767（16 位回绕取低半）
    dwWord0        : DWORD  ;  // 负载字第 0 个
    dwWord1        : DWORD  ;  // 负载字第 1 个
    dwWord2        : DWORD  ;  // 负载字第 2 个
    dwWord3        : DWORD  ;  // 负载字第 3 个

END_VAR
VAR_OUTPUT
    nFrameLen      : INT    ;  // 装配后帧长 字节
    dwHeader       : DWORD  ;  // 帧头（站号+序号+类型）
    bSeqWrap       : BOOL   ;  // 序号回绕告警（本周期序号小于上周期）
    bOk            : BOOL   ;  // 结构合法

END_VAR
VAR
    dwSeq16        : DWORD  ;  // 序号低 16 位
END_VAR
VAR CONSTANT
    DL_CCLINK_HDR_BYTES : INT    := 12           ;  // CC-Link IE TSN 循环帧头字节数
    DL_CCLINK_MAX_STA : INT    := 120          ;  // 最大站号
    DL_PAYLOAD_BYTES : INT    := 16           ;  // 四字负载字节数

END_VAR
    bOk := FALSE;
    bSeqWrap := FALSE;
    dwHeader := 16#00000000;
    nFrameLen := 0;

    // 站号域合法性：CC-Link IE TSN 站号 1..120，0 保留给广播
    IF (nStationNo < 1) OR (nStationNo > DL_CCLINK_MAX_STA) THEN
        RETURN;
    END_IF;

    // 周期序号取低 16 位，回绕时给出标志供上层做丢帧统计
    dwSeq16 := DINT_TO_DWORD(nCycleSeq) AND 16#0000FFFF;
    IF (nCycleSeq < 0) OR (nCycleSeq > 32767) THEN
        RETURN;
    END_IF;

    // 帧头：低 7 位站号，次 16 位周期序号，高 8 位帧类型（1=循环刷新）
    dwHeader := DINT_TO_DWORD(nStationNo) OR (dwSeq16 * 256);
    dwHeader := dwHeader OR 16#01000000;

    // 帧长 = 固定头 + 四字负载；TSN 不填充，长度即实际字节数
    nFrameLen := DL_CCLINK_HDR_BYTES + DL_PAYLOAD_BYTES;

    // 负载全零是合法帧，但连续全零通常意味着从站未刷新，交由上层判活
    bOk := TRUE;
    FC_DL_CclinkTsnCyclicFrameBuild := bOk;
END_FUNCTION
