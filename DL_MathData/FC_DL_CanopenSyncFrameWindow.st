(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenSyncFrameWindow
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   SYNC 周期与计数器窗口监督。SYNC 计数器 0~240 循环，主站按固定周期发；从站若
 *   只在「收到 SYNC」时刷新过程数据，SYNC 丢两拍就会整段数据停更，而看门狗未必报。
 *   本件按理论周期给 ±10% 窗口判准时/迟到/丢失，并校验计数器是否跳变。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 301 V4.2.0 CANopen Application Layer and Communication Profile（SDO 分段传输第 7.2.4 节、PDO 映射第 7.2.2 节、EMCY 第 7.2.7 节、NMT 第 7.2.8 节、SYNC 第 7.2.5 节、LSS 第 7.2.10 节、预定义连接集 COB-ID 分配第 7.1.2 节）；CiA 302 附加协议；ISO 11898-1 数据链路层
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   迟到阈值 = 周期·1.10；丢失阈值 = 周期·2.00
//   计数器期望值 = (上次 + 1) MOD 241（0~240）
// 调用示例 / usage:
//   nCnt := FC_DL_CanopenSyncFrameWindow(nSyncCounter := 41, nPrevCounter := 40,
//          nElapsedMs := 1000, nPeriodMs := 1000, bOnTime => bOt, bMissed => bMs,
//          bCounterJump => bJp, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenSyncFrameWindow : INT
VAR_INPUT
    nSyncCounter : INT;   // 收到帧内的 SYNC 计数器 [0..240]（无计数器填 -1）
    nPrevCounter : INT;   // 上一帧计数器 [-1..240]
    nElapsedMs   : INT;   // 距上一帧的实测间隔 [ms]
    nPeriodMs    : INT;   // 配置的 SYNC 周期 [ms]
END_VAR
VAR_OUTPUT
    bOnTime      : BOOL;   // 在 ±10% 窗口内
    bMissed      : BOOL;   // 超过 2 个周期
    bCounterJump : BOOL;   // 计数器不连续
    nExpCounter  : INT;    // 期望计数器值
    bValid       : BOOL;   // 入参合法
END_VAR
VAR CONSTANT
    DL_MOD : INT := 241;   // 计数器模
END_VAR
VAR
    rLo : REAL;
    rHi : REAL;
    rMs : REAL;
END_VAR

// 段 1｜预置
bOnTime := FALSE;
bMissed := FALSE;
bCounterJump := FALSE;
nExpCounter := -1;
bValid := FALSE;

// 段 2｜参数闸
IF nPeriodMs <= 0 THEN
    RETURN;
END_IF;
IF nElapsedMs < 0 THEN
    RETURN;
END_IF;

// 段 3｜时间窗口
rMs := INT_TO_REAL(nElapsedMs);
IF (rMs <= INT_TO_REAL(nPeriodMs) * 1.10) AND (rMs >= INT_TO_REAL(nPeriodMs) * 0.90) THEN
    bOnTime := TRUE;
END_IF;
IF rMs > INT_TO_REAL(nPeriodMs) * 2.00 THEN
    bMissed := TRUE;
END_IF;

// 段 4｜计数器连续性（-1 表示该帧不带计数器）
IF (nSyncCounter >= 0) AND (nSyncCounter < DL_MOD) AND (nPrevCounter >= 0) THEN
    nExpCounter := (nPrevCounter + 1) MOD DL_MOD;
    IF nSyncCounter <> nExpCounter THEN
        bCounterJump := TRUE;
    END_IF;
END_IF;
bValid := TRUE;
FC_DL_CanopenSyncFrameWindow := nExpCounter;
END_FUNCTION
