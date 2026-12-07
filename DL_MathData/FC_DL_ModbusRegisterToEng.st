(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRegisterToEng
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 单个 16 位寄存器原始值 → 工程量线性换算（量程映射 + 超量程
 *                         标志），支持反向量程（工程量随原始值递减），供仪表/变频器/
 *                         称重类从站的数据解包统一使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 4.3 节寄存器数据模型，与 ISA-5.1 /
 *                         IEC 60770 传感器量程线性化通行做法（y = y0 + (x-x0)·k）；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         全程 LREAL 中间运算，输出 REAL 精度足够仪表级需求。
 * 接口约定 (Contract)   : nRawMax = nRawMin 视为量程配置错误，返回 fEngMin 并置 bErr；
 *                         原始值超量程时钳位到端点并置 bSaturated，不返回越界外推值。
 *                         本函数不做符号位解释（有符号原始值须先由调用方转成 DINT 量程）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] wRaw     : WORD ｜ 从站返回的寄存器原始值（按无符号解释）
// [IN   ] nRawMin  : INT   ｜ 量程下限对应的原始值，如 4mA 的 0 或 5530
// [IN   ] nRawMax  : INT   ｜ 量程上限对应的原始值，如 20mA 的 27648
// [IN   ] fEngMin  : LREAL ｜ 量程下限工程量（可为负，如 -50.0 ℃）
// [IN   ] fEngMax  : LREAL ｜ 量程上限工程量；允许小于 fEngMin（反向量程）
// [OUT  ] bErr     : BOOL ｜ TRUE = 量程配置非法（上下限相等）
// [OUT  ] bSaturated : BOOL ｜ TRUE = 原始值超量程，输出已钳位到端点
// [RET  ] 工程量   : LREAL
// 计算口径 / formula: t = (raw - rawMin) / (rawMax - rawMin)，t 钳位到 [0,1]，
//   eng = engMin + t · (engMax - engMin)；反向量程自动成立，无需分支
// 调用示例 / usage: fT := FC_DL_ModbusRegisterToEng(wRaw := 13824, nRawMin := 0,
//   nRawMax := 27648, fEngMin := 0.0, fEngMax := 100.0, bErr => bE, bSaturated => bS);
//   返回约 50.0；bE/bS 由调用后读取，不作实参
// 扫描周期 / scan:  FUNCTION 无内部状态；建议在「应答解析」步一次调用，勿在高速任务里逐点重算
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusRegisterToEng : LREAL
VAR_INPUT
    wRaw   : WORD;
    nRawMin : INT;
    nRawMax : INT;
    fEngMin : LREAL;
    fEngMax : LREAL;
END_VAR
VAR_OUTPUT
    bErr       : BOOL;
    bSaturated : BOOL;
END_VAR
VAR
    diRaw  : DINT;
    diSpan : DINT;
    fT     : LREAL;
END_VAR

bErr := FALSE;
bSaturated := FALSE;

diRaw := WORD_TO_DINT(wRaw);
diSpan := INT_TO_DINT(nRawMax) - INT_TO_DINT(nRawMin);

IF diSpan = 0 THEN
    bErr := TRUE;
    FC_DL_ModbusRegisterToEng := fEngMin;
    RETURN;
END_IF;

fT := (DINT_TO_LREAL(diRaw) - DINT_TO_LREAL(nRawMin)) / DINT_TO_LREAL(diSpan);

IF fT < 0.0 THEN
    fT := 0.0;
    bSaturated := TRUE;
ELSIF fT > 1.0 THEN
    fT := 1.0;
    bSaturated := TRUE;
END_IF;

FC_DL_ModbusRegisterToEng := fEngMin + fT * (fEngMax - fEngMin);

END_FUNCTION
