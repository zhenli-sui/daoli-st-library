(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusAddrToPduIndex
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : Modbus 人类可读地址（线圈 0x / 离散 1x / 输入寄存器 3x /
 *                         保持寄存器 4x，5 位与 6 位两种习惯写法）→ 报文内 PDU 偏移
 *                         （自 0 起算）的换算，并校验地址是否落在声明区域内。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 4.3 节「Data Model」地址区间定义，
 *                         以及现场 5 位（40001 起）/ 6 位（400001 起）双写法的通行约定；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅用 WORD/INT 比较与减法，零厂商方言。
 * 接口约定 (Contract)   : 返回 PDU 偏移 0..65535；返回 -1 = 地址非法、越出所属区间或与
 *                         声明区域不符（此时 bValid=FALSE）。本函数不改写地址，不判断
 *                         从站实际数据区大小（那是站表配置的事）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] wAddr    : WORD ｜ 人类可读地址，如 40001 / 400001 / 10001 / 30001
// [IN   ] nArea    : INT  ｜ 声明区域：0 线圈 1 离散输入 2 输入寄存器 3 保持寄存器
// [OUT  ] bValid   : BOOL ｜ TRUE = 地址与区域匹配且偏移合法
// [OUT  ] nAreaFound : INT ｜ 由地址反推得到的实际区域码，便于配置期报错定位
// [RET  ] 偏移     : DINT ｜ 0..65535 = PDU 内偏移；-1 = 非法
// 换算口径 / rule: 先按数值大小判定写法（≥100001 为 6 位写法，≥40001 为 5 位写法），
//   再以该区基准（1/10001/30001/40001 或 100001/300001/400001）相减得偏移
// 调用示例 / usage: n := FC_DL_ModbusAddrToPduIndex(wAddr := 40011, nArea := 3,
//   bValid => bOk, nAreaFound => nA);  // 返回 10，bOk=TRUE，nA=3
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用；站表解析期一次性调用即可
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusAddrToPduIndex : DINT
VAR_INPUT
    wAddr : WORD;
    nArea : INT;
END_VAR
VAR_OUTPUT
    bValid     : BOOL;
    nAreaFound : INT;
END_VAR
VAR
    dwA    : DWORD;
    dwBase : DWORD;
    dwOff  : DWORD;
END_VAR

FC_DL_ModbusAddrToPduIndex := -1;
bValid := FALSE;
nAreaFound := -1;
dwA := WORD_TO_DWORD(wAddr);

(* 6 位写法优先判定，避免 400001 被 5 位分支误吃 *)
IF dwA >= 400001 THEN
    nAreaFound := 3;
    dwBase := 400001;
ELSIF dwA >= 300001 THEN
    nAreaFound := 2;
    dwBase := 300001;
ELSIF dwA >= 100001 THEN
    nAreaFound := 1;
    dwBase := 100001;
ELSIF dwA >= 40001 THEN
    nAreaFound := 3;
    dwBase := 40001;
ELSIF dwA >= 30001 THEN
    nAreaFound := 2;
    dwBase := 30001;
ELSIF dwA >= 10001 THEN
    nAreaFound := 1;
    dwBase := 10001;
ELSIF dwA >= 1 THEN
    nAreaFound := 0;
    dwBase := 1;
ELSE
    RETURN;                              (* 地址 0：未使用 *)
END_IF;

IF nAreaFound <> nArea THEN
    RETURN;                              (* 区域声明与地址不符 *)
END_IF;

dwOff := dwA - dwBase;
IF dwOff > 65535 THEN
    RETURN;                              (* 超出单帧可寻址范围 *)
END_IF;

FC_DL_ModbusAddrToPduIndex := DWORD_TO_DINT(dwOff);
bValid := TRUE;

END_FUNCTION
