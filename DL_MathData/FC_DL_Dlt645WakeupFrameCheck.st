(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645WakeupFrameCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   前导唤醒字节判定：645 表平时休眠，主站先发若干 0xFE 唤醒再发帧；不同波特率
 *   需要的前导个数不同（1200 bps 至少 4 个，2400 以上可少）。前导不足表现为
 *   「首帧总是丢」，加延时又能通——这不是线路问题，是唤醒没到位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 645-2007 多功能电能表通信协议（帧格式第 4.1 节、地址域 4.2 节、控制码 4.3 节、数据标识 4.4 节、数据域 A3 处理与小数位 4.5 节、异常应答 4.6 节、前导字节与波特率 4.7 节）；DL/T 645-1997 兼容说明；JJG 596 电子式电能表检定规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   n>=4 判唤醒有效；n>=8 判可切高波特率；中间字节必须全为 0xFE
// 调用示例 / usage:
//   bW := FC_DL_Dlt645WakeupFrameCheck(nPreambleCount := 5, nNonFeBytes := 0,
//         nBaudCode := 2400, bWakeup => bWk, bCanSwitchBaud => bSw, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645WakeupFrameCheck : BOOL
VAR_INPUT
    nPreambleCount : INT;   // 首部连续 0xFE 个数
    nNonFeBytes    : INT;   // 前导段中非 0xFE 字节数
    nBaudCode      : INT;   // 目标波特率 [bps]
END_VAR
VAR_OUTPUT
    bWakeup       : BOOL;   // 唤醒有效
    bCanSwitchBaud: BOOL;   // 可切高波特率
    nMinPreamble   : INT;   // 该波特率最少前导数
    bValid         : BOOL;   // 入参合法
END_VAR

// 段 1｜预置
bWakeup := FALSE;
bCanSwitchBaud := FALSE;
nMinPreamble := 4;
bValid := FALSE;

// 段 2｜入参闸
IF (nPreambleCount < 0) OR (nNonFeBytes < 0) OR (nBaudCode <= 0) THEN
    RETURN;
END_IF;

// 段 3｜按波特率给最少前导数（1200 需 4 个，2400 及以上 3 个足够，留 1 个余量）
IF nBaudCode <= 1200 THEN
    nMinPreamble := 4;
ELSE
    nMinPreamble := 3;
END_IF;

// 段 4｜判定
IF (nNonFeBytes = 0) AND (nPreambleCount >= nMinPreamble) THEN
    bWakeup := TRUE;
END_IF;
IF nPreambleCount >= 8 THEN
    bCanSwitchBaud := TRUE;    // 高波特率切换要求更长前导
END_IF;
bValid := TRUE;
FC_DL_Dlt645WakeupFrameCheck := bWakeup;
END_FUNCTION
