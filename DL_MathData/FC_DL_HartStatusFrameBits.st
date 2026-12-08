(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartStatusFrameBits
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（HART 现场仪表协议（短帧/长帧））
 * 功能 (Function)       :
 *   HART 应答状态字节（前两字节）位解析。第一字节报"测量值层面"的异常：
 *   主变量超量程、电流饱和、固定电流模式；第二字节报"通信/命令层面"的异常：
 *   通信错误、命令不支持、设备故障。现场"读数一直 4 mA"多半是第一字节
 *   的固定电流位被置了，而不是变送器坏了。

 * 溯源 (Origin)         : 道莅自研 · 依据 HART 应答状态字节定义（HCF_SPEC-13 响应码字段）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 状态字节 0/1；输出各标志位与总体可用性
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byStat0   : BYTE                   ｜ 第一状态字节
// [IN  ] byStat1   : BYTE                   ｜ 第二状态字节
// [OUT ] bPvSaturated: BOOL                 ｜ 主变量超量程（第一字节 bit7）
// [OUT ] bCurSat    : BOOL                  ｜ 电流饱和（第一字节 bit5）
// [OUT ] bFixedCur  : BOOL                  ｜ 固定电流模式（第一字节 bit4）
// [OUT ] bCommErr   : BOOL                  ｜ 通信错误（第二字节 bit7）
// [OUT ] bCmdErr    : BOOL                  ｜ 命令不支持（第二字节 bit6）
// [OUT ] bDevMal    : BOOL                  ｜ 设备故障（第二字节 bit5）
// [OUT ] bUsable    : BOOL                  ｜ TRUE = 无通信/命令/设备级错误
// 计算口径 / formula:
//   按位掩码取值：0x80/0x20/0x10 与 0x80/0x40/0x20
//   可用性只看第二字节的三位（第一字节的超量程不影响"帧是否可信"）
// 调用示例 / usage:
//   bU := FC_DL_HartStatusFrameBits(byStat0 := 16#80, byStat1 := 16#00,
//           bPvSaturated => bP, bCurSat => bC, bFixedCur => bF,
//           bCommErr => bE, bCmdErr => bM, bDevMal => bD, bUsable => bU);
//     // 主变量超量程但通信正常 → bUsable=TRUE
// 扫描周期 / scan: 每收到应答时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartStatusFrameBits : INT
VAR_INPUT
    byStat0: BYTE;     // 状态字节 0
    byStat1: BYTE;     // 状态字节 1
END_VAR
VAR_OUTPUT
    bPvSaturated : BOOL; // 超量程
    bCurSat      : BOOL; // 电流饱和
    bFixedCur    : BOOL; // 固定电流
    bCommErr     : BOOL; // 通信错误
    bCmdErr      : BOOL; // 命令错误
    bDevMal      : BOOL; // 设备故障
    bUsable      : BOOL; // 帧可用
END_VAR
VAR CONSTANT
    DL_80 : BYTE := 16#80;
    DL_20 : BYTE := 16#20;
    DL_10 : BYTE := 16#10;
    DL_40 : BYTE := 16#40;
END_VAR

bPvSaturated := FALSE;
bCurSat := FALSE;
bFixedCur := FALSE;
bCommErr := FALSE;
bCmdErr := FALSE;
bDevMal := FALSE;
bUsable := FALSE;

// 段 1｜第一字节：测量层
IF (byStat0 AND DL_80) <> 16#00 THEN
    bPvSaturated := TRUE;
END_IF;
IF (byStat0 AND DL_20) <> 16#00 THEN
    bCurSat := TRUE;
END_IF;
IF (byStat0 AND DL_10) <> 16#00 THEN
    bFixedCur := TRUE;
END_IF;

// 段 2｜第二字节：通信/命令/设备层
IF (byStat1 AND DL_80) <> 16#00 THEN
    bCommErr := TRUE;
END_IF;
IF (byStat1 AND DL_40) <> 16#00 THEN
    bCmdErr := TRUE;
END_IF;
IF (byStat1 AND DL_20) <> 16#00 THEN
    bDevMal := TRUE;
END_IF;

// 段 3｜可用性
IF NOT bCommErr AND NOT bCmdErr AND NOT bDevMal THEN
    bUsable := TRUE;
END_IF;
FC_DL_HartStatusFrameBits := BYTE_TO_INT(byStat1);

END_FUNCTION
