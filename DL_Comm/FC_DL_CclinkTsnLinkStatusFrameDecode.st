(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CclinkTsnLinkStatusFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CC-Link IE TSN 从站链路状态字解码：环路、链路、参数、通信四类状态分离。
 *   状态字按位定义，本件把位域还原为可读布尔量并给出最严重等级。
 *   等级：0=正常，1=参数未配置，2=通信中断，3=环路断开（最严重，整段失效）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CC-Link IE TSN 状态字位定义公开描述与 CC-Link IE Field 状态字沿革；位序按低字节在前处理
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 状态字 16 位任意；输出四位布尔与等级 0..3
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] wStatus          : WORD   ｜ 从站状态字
// [IN  ] bParamDone       : BOOL   ｜ 参数下发完成信号
// [OUT ] bLoopOk          : BOOL   ｜ 环路正常
// [OUT ] bLinkOk          : BOOL   ｜ 链路建立
// [OUT ] bCommOk          : BOOL   ｜ 循环通信进行中
// [OUT ] nSeverity        : INT    ｜ 最严重等级 0..3
// [OUT ] bOk              : BOOL   ｜ 解码完成
// 计算口径 / formula: bit = (status AND mask) <> 0；severity = 3 if not loop else 2 if not link else 1 if not prm else 0
// 调用示例 / usage:
//   bOk := FC_DL_CclinkTsnLinkStatusFrameDecode(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CclinkTsnLinkStatusFrameDecode : BOOL
VAR_INPUT
    wStatus        : WORD   ;  // 从站状态字
    bParamDone     : BOOL   ;  // 参数下发完成信号

END_VAR
VAR_OUTPUT
    bLoopOk        : BOOL   ;  // 环路正常
    bLinkOk        : BOOL   ;  // 链路建立
    bCommOk        : BOOL   ;  // 循环通信进行中
    nSeverity      : INT    ;  // 最严重等级 0..3
    bOk            : BOOL   ;  // 解码完成

END_VAR
VAR
    nLoop          : INT    ;  // 环路位
    nLink          : INT    ;  // 链路位
    nComm          : INT    ;  // 通信位
END_VAR
VAR CONSTANT
    DL_CCLINK_MSK_LOOP : WORD   := 16#0001      ;  // 环路状态位
    DL_CCLINK_MSK_LINK : WORD   := 16#0002      ;  // 链路状态位
    DL_CCLINK_MSK_COMM : WORD   := 16#0004      ;  // 循环通信位
    DL_CCLINK_MSK_PRM : WORD   := 16#0008      ;  // 参数完成位

END_VAR
    bOk := FALSE;
    nSeverity := 0;

    // 逐位提取，避免用移位指令（部分平台移位只接 ANY_BIT 且位宽推断不稳）
    bLoopOk := (wStatus AND DL_CCLINK_MSK_LOOP) <> 16#0000;
    bLinkOk := (wStatus AND DL_CCLINK_MSK_LINK) <> 16#0000;
    bCommOk := (wStatus AND DL_CCLINK_MSK_COMM) <> 16#0000;

    // 等级按"越靠物理层越严重"排：环路断开整段失效，优先于通信中断
    IF NOT bLoopOk THEN
        nSeverity := 3;
    ELSIF NOT bLinkOk THEN
        nSeverity := 2;
    ELSIF (NOT bParamDone) OR ((wStatus AND DL_CCLINK_MSK_PRM) = 16#0000) THEN
        nSeverity := 1;
    ELSE
        nSeverity := 0;
    END_IF;

    // 通信位在环路/链路均正常却为 0，说明主站侧未启动刷新，仍按等级 2 上报
    IF (nSeverity = 0) AND (NOT bCommOk) THEN
        nSeverity := 2;
    END_IF;

    bOk := TRUE;
    FC_DL_CclinkTsnLinkStatusFrameDecode := bOk;
END_FUNCTION
