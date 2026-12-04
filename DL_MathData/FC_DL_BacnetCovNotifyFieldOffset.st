(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetCovNotifyFieldOffset
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet COV 通知
 * 功能 (Function)       :
 *   给出 COV 通知报文各字段的 1 基字节位置并校验最小长度。COV 的字段是
 *   "定长头 + 变长属性列表"，长度不足时解析器若不做前置检查，会读到下一帧
 *   的内存残值，表现为"属性值随机跳变"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 13.1 节
 *                         （UnconfirmedCOVNotification 字段顺序与长度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 位置为 1 基；列表项数与内容由上层按 APDU 标签解析
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nApduLen : 整个 APDU 字节数（含 0x02 0x02 与 invoke ID）
// 计算口径 / formula（1 基位置）:
//   1-2 APDU 类型与服务选择 ；3 invoke ID ；4-7 订阅者进程标识 ；
//   8-11 发起设备对象标识 ；12-15 被监视对象标识 ；16-18 剩余时间(3 字节) ；
//   19 起 属性值列表
// 调用示例 / usage:
//   bOk := FC_DL_BacnetCovNotifyFieldOffset(nApduLen := 24,
//           nObjIdPos => nObjPos, nListPos => nListPos, bValid => bOk);
// 扫描周期 / 每收到一个 COV 通知调用一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BacnetCovNotifyFieldOffset : BOOL
VAR_INPUT
    nApduLen : INT;   // [1..1500]
END_VAR
VAR_OUTPUT
    bValid     : BOOL;   // 长度足够容纳定长头
    nSubsPidPos: INT;    // 订阅者进程标识起始
    nDevIdPos  : INT;    // 发起设备标识起始
    nObjIdPos  : INT;    // 被监视对象标识起始
    nTimePos   : INT;    // 剩余时间起始（3 字节）
    nListPos   : INT;    // 属性值列表起始
    nHeadLen   : INT;    // 定长头总长
END_VAR

// 段 1｜预置（不满足长度时全部置 0，禁止输出半截位置）
bValid := FALSE;
nSubsPidPos := 0;
nDevIdPos := 0;
nObjIdPos := 0;
nTimePos := 0;
nListPos := 0;
nHeadLen := 0;

// 段 2｜守卫
IF (nApduLen < 1) OR (nApduLen > 1500) THEN
    FC_DL_BacnetCovNotifyFieldOffset := FALSE;
    RETURN;
END_IF;

// 段 3｜长度门槛：定长头 18 字节 + 至少 1 项列表标签
IF nApduLen < 19 THEN
    FC_DL_BacnetCovNotifyFieldOffset := FALSE;
    RETURN;
END_IF;

// 段 4｜定位
nSubsPidPos := 4;
nDevIdPos := 8;
nObjIdPos := 12;
nTimePos := 16;
nHeadLen := 18;
nListPos := 19;
bValid := TRUE;
FC_DL_BacnetCovNotifyFieldOffset := TRUE;
END_FUNCTION
