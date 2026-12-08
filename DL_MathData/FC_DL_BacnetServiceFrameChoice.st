(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetServiceFrameChoice
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（BACnet（APDU 服务））
 * 功能 (Function)       :
 *   BACnet 服务选择码分类：确认服务与非确认服务是两套互相独立的编号，
 *   同一个数值在两边含义完全不同（0 在确认服务里是确认报警，在非确认服务
 *   里是 I-Am）。把两套编号混用，会把 I-Am 当报警应答处理。

 * 溯源 (Origin)         : 道莅自研 · 依据 ASHRAE 135 BACnet 协议 确认服务（ConfirmedServiceChoice）与非确认服务（UnconfirmedServiceChoice）编号
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 服务选择码 + 确认标志；输出归属集合与是否已知
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byChoice   : BYTE                   ｜ 服务选择码
// [IN  ] bConfirmed : BOOL                  ｜ TRUE = 确认服务
// [OUT ] nServiceId : INT                   ｜ 规范内编号
// [OUT ] nClass     : INT                   ｜ 1 确认服务 2 非确认服务 0 越界
// [OUT ] bKnown     : BOOL                  ｜ TRUE = 落在规范已定义范围
// [OUT ] bAlarmLike  : BOOL                  ｜ TRUE = 属报警/事件类服务
// 计算口径 / formula:
//   确认服务：0~6 报警与事件类（确认报警/事件/COV 等）、7~30 文件与对象访问
//   非确认服务：0 I-Am、1 I-Have、2 COV 通知、3 事件通知、4 私有传输、
//               5 文本消息、6 时间同步、7 Who-Has、8 Who-Is、9 UTC 时间同步
//   已知范围：确认 0..30 ；非确认 0..9
// 调用示例 / usage:
//   nC := FC_DL_BacnetServiceFrameChoice(byChoice := 8, bConfirmed := FALSE,
//           nServiceId => nId, nClass => nC, bKnown => bK, bAlarmLike => bA);
//     // 非确认服务 8 = Who-Is，非报警类
// 扫描周期 / scan: 每收到 APDU 头时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BacnetServiceFrameChoice : INT
VAR_INPUT
    byChoice  : BYTE;  // 服务选择码
    bConfirmed: BOOL;  // 确认服务
END_VAR
VAR_OUTPUT
    nServiceId: INT;   // 规范编号
    nClass    : INT;   // 归属集合
    bKnown    : BOOL;  // 已定义
    bAlarmLike: BOOL;  // 报警/事件类
END_VAR
VAR CONSTANT
    DL_C_MAX : INT := 30;
    DL_U_MAX : INT := 9;
    DL_EVENT : INT := 6;
END_VAR

nServiceId := BYTE_TO_INT(byChoice);
nClass := 0;
bKnown := FALSE;
bAlarmLike := FALSE;

// 段 1｜归属集合与范围
IF bConfirmed THEN
    nClass := 1;
    IF nServiceId <= DL_C_MAX THEN
        bKnown := TRUE;
    END_IF;
ELSE
    nClass := 2;
    IF nServiceId <= DL_U_MAX THEN
        bKnown := TRUE;
    END_IF;
END_IF;

// 段 2｜报警/事件类（两套编号里 0..6 段均属报警与事件通知族）
IF bKnown AND nServiceId <= DL_EVENT THEN
    bAlarmLike := TRUE;
END_IF;
FC_DL_BacnetServiceFrameChoice := nServiceId;

END_FUNCTION
