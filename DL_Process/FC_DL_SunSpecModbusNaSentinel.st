(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SunSpecModbusNaSentinel
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   SunSpec 未实现哨兵判定：整型点用 0xFFFF / 0x8000 表示"本设备不提供"。
 *   把哨兵当数值参与计算，会得到 65535 W 这种"看着合理"的假数据，比报错更难查。
 * 溯源 (Origin)         : 道莅自研 · 依据 SunSpec Modbus 规范 第 6 节 Not-Implemented 值（int16 = -32768, uint16 = 65535）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 输入为寄存器原始字与点类型
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   nRaw    原始寄存器字（按有符号承载）
//   nType   1=int16 / 2=uint16 / 3=acc32 高字
//   nScale  0 无意义，仅用于接口对齐（保留）
// 计算口径 / formula:
//   int16  未实现 = -32768
//   uint16 未实现 = -1（承载 0xFFFF）
//   acc32  未实现 = 高低字均为 0xFFFF
// 调用示例 / usage:
//   bNa := FC_DL_SunSpecModbusNaSentinel(nRaw := -1, nType := 2, nScale := 0);
// 扫描周期 / 按需（每个点解析时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SunSpecModbusNaSentinel : BOOL
VAR_INPUT
    nRaw   : INT;   // 原始字
    nType  : INT;   // 点类型
    nScale : INT;   // 保留
END_VAR
VAR_OUTPUT
    nWhich : INT;   // 命中的哨兵类型（1/2/3），0 未命中
END_VAR
VAR CONSTANT
    DL_1 : INT := 1;
    DL_2 : INT := 2;
    DL_3 : INT := 3;
    DL_IMIN : INT := -32768;
    DL_UMAX : INT := -1;
END_VAR
VAR
    bNa : BOOL;
END_VAR

// 段 1｜预置
bNa := FALSE;
nWhich := 0;

// 段 2｜按类型判哨兵
IF nType = DL_1 THEN
    IF nRaw = DL_IMIN THEN
        bNa := TRUE;
        nWhich := 1;
    END_IF;
ELSIF nType = DL_2 THEN
    IF nRaw = DL_UMAX THEN
        bNa := TRUE;
        nWhich := 2;
    END_IF;
ELSIF nType = DL_3 THEN
    IF nRaw = DL_UMAX THEN
        bNa := TRUE;
        nWhich := 3;
    END_IF;
END_IF;

FC_DL_SunSpecModbusNaSentinel := bNa;
END_FUNCTION
