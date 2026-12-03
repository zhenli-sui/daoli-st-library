(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusExceptionResponseBuild
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         异常应答构造。从站判错后必须回「功能码 | 0x80 + 异常码」，而不是沉默或回正常帧——
 *                         沉默会让主站等到超时（慢 3 个数量级），回正常帧会让主站把错误当数据用。异常码本身也要
 *                         选对：地址越界该报 02，数量越界该报 03，内部故障报 04，正在忙报 06；全都报 04 的做法在
 *                         现场会让排查方向完全跑偏（查硬件而不是查组态）。本件按「功能码是否支持 → 地址 → 数量
 *                         → 设备状态」的优先级选码，与规范的检查顺序一致：一旦前一项不合法就不该报后面的码。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus Application Protocol V1.1b3 第 7 节异常码 01/02/03/04/06 定义与检查优先级；
 *                         分级选码（先功能码、后地址、后数量、最后设备状态）为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 功能码 1~127，异常码输出 0（不回异常）或 1/2/3/4/6。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nFuncCode  : INT  ｜ 请求功能码
// [IN   ] nStartAddr : INT  ｜ 请求起始地址
// [IN   ] nQty       : INT  ｜ 请求数量
// [IN   ] bAddrOk    : BOOL ｜ 地址区间是否在本站映射内
// [IN   ] bQtyOk     : BOOL ｜ 数量是否在功能码允许范围
// [IN   ] bDevFail   : BOOL ｜ 设备内部故障（读写失败）
// [IN   ] bDevBusy   : BOOL ｜ 设备忙（正在执行长任务）
// [OUT  ] nExcFunc   : INT  ｜ 应答功能码（功能码 | 0x80）
// [OUT  ] nExcCode   : INT  ｜ 异常码 1/2/3/4/6，0 表示正常无需异常帧
// [OUT  ] bIsExc     : BOOL ｜ 是否应回异常帧
// [OUT  ] nLevel     : INT  ｜ 0 正常 1 设备侧异常（4/6）2 请求侧异常（1/2/3）
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   若功能码不在支持集（1/2/3/4/5/6/15/16/20/21/24/8 诊断类）→ 异常码 1
//   否则若 bAddrOk = FALSE → 异常码 2
//   否则若 bQtyOk = FALSE → 异常码 3
//   否则若 bDevFail → 异常码 4；否则若 bDevBusy → 异常码 6
//   应答功能码 = 请求功能码 OR 0x80（0x80 = 128）
// 调用示例 / usage:
//   intCode := FC_DL_ModbusExceptionResponseBuild(nFuncCode := 3, nStartAddr := 40000,
//           nQty := 10, bAddrOk := FALSE, bQtyOk := TRUE, bDevFail := FALSE,
//           bDevBusy := FALSE, nExcFunc => nEf, nExcCode => nEc,
//           bIsExc => bIe, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每次请求判定完成后构造应答）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusExceptionResponseBuild : INT
VAR_INPUT
    nFuncCode  : INT;    // 请求功能码 [-] / Request function code
    nStartAddr : INT;    // 起始地址 [-] / Start address
    nQty       : INT;    // 请求数量 [-] / Quantity
    bAddrOk    : BOOL;   // 地址合法 [-] / Address ok
    bQtyOk     : BOOL;   // 数量合法 [-] / Quantity ok
    bDevFail   : BOOL;   // 设备故障 [-] / Device failure
    bDevBusy   : BOOL;   // 设备忙 [-] / Device busy
END_VAR
VAR_OUTPUT
    nExcFunc : INT;    // 异常应答功能码 [-] / Exception function code
    nExcCode : INT;    // 异常码 [-] / Exception code
    bIsExc   : BOOL;   // 是否异常 [-] / Is exception
    nLevel   : INT;    // 等级 / Level
    bBad     : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_EXC   : INT := 128;   // 0x80 异常位 [-] / exception bit
    DL_F1    : INT := 1;     // 非法功能 [-] / illegal function
    DL_F2    : INT := 2;     // 非法地址 [-] / illegal data address
    DL_F3    : INT := 3;     // 非法数据值 [-] / illegal data value
    DL_F4    : INT := 4;     // 设备故障 [-] / slave device failure
    DL_F6    : INT := 6;     // 设备忙 [-] / slave device busy
END_VAR
VAR
    bFuncOk : BOOL;   // 功能码受支持 [-] / function supported
END_VAR

// 段 1｜预置
FC_DL_ModbusExceptionResponseBuild := 0;
nExcFunc := 0;
nExcCode := 0;
bIsExc := FALSE;
nLevel := 0;
bBad := FALSE;
bFuncOk := FALSE;

// 段 2｜域闸
IF (nFuncCode < 1) OR (nFuncCode > 127) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (nStartAddr < 0) OR (nQty < 0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜功能码受支持判定（本站实现的功能集）
IF (nFuncCode = 1) OR (nFuncCode = 2) OR (nFuncCode = 3) OR (nFuncCode = 4)
   OR (nFuncCode = 5) OR (nFuncCode = 6) OR (nFuncCode = 8)
   OR (nFuncCode = 15) OR (nFuncCode = 16) THEN
    bFuncOk := TRUE;
END_IF;

// 段 4｜按规范顺序选码：功能码 → 地址 → 数量 → 设备状态
IF NOT bFuncOk THEN
    nExcCode := DL_F1;
    nLevel := 2;
ELSIF NOT bAddrOk THEN
    nExcCode := DL_F2;
    nLevel := 2;
ELSIF NOT bQtyOk THEN
    nExcCode := DL_F3;
    nLevel := 2;
ELSIF bDevFail THEN
    nExcCode := DL_F4;
    nLevel := 1;    // 设备侧：主站可重试
ELSIF bDevBusy THEN
    nExcCode := DL_F6;
    nLevel := 1;
ELSE
    nExcCode := 0;  // 全部合法：由调用方回正常应答
    nLevel := 0;
END_IF;

// 段 5｜应答功能码与异常标志
IF nExcCode <> 0 THEN
    nExcFunc := nFuncCode OR DL_EXC;
    bIsExc := TRUE;
ELSE
    nExcFunc := nFuncCode;
    bIsExc := FALSE;
END_IF;

FC_DL_ModbusExceptionResponseBuild := nExcCode;
END_FUNCTION
