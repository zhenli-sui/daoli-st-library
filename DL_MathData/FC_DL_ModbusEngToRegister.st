(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusEngToRegister
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 工程量 → 单个 16 位寄存器原始值的反向换算（写设定值/写限值
 *                         场景），含四舍五入、量程饱和与负数二补码打包。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 4.3 节寄存器数据模型与第 6.6 节
 *                         写单寄存器 PDU 定义（值域 16 位二补码语义）；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         四舍五入用「截断 + 半格补正」实现，避开各平台 REAL_TO_INT
 *                         舍入策略差异（截断 / 就近 / 银行家舍入各不相同）。
 * 接口约定 (Contract)   : nRawMax = nRawMin 时置 bErr 并返回 0（不发脏数据）；
 *                         工程量超量程时钳位到端点并置 bSaturated；负的 DINT 经
 *                         DINT_TO_WORD 取低 16 位得到二补码位型，符合 Modbus 约定。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] fEng     : LREAL ｜ 待下发的工程量（设定值、报警限、给定速度等）
// [IN   ] fEngMin  : LREAL ｜ 量程下限工程量
// [IN   ] fEngMax  : LREAL ｜ 量程上限工程量；允许小于 fEngMin（反向量程）
// [IN   ] nRawMin  : INT   ｜ 量程下限对应的原始值
// [IN   ] nRawMax  : INT   ｜ 量程上限对应的原始值
// [OUT  ] bErr     : BOOL ｜ TRUE = 量程配置非法（上下限相等），返回值不可用
// [OUT  ] bSaturated : BOOL ｜ TRUE = 工程量超量程，已钳位到端点再换算
// [RET  ] 原始值   : WORD  ｜ 可直接写入寄存器；负值以 16 位二补码位型返回
// 计算口径 / formula: t = (eng - engMin) / (engMax - engMin) 钳位 [0,1]；
//   raw = round(rawMin + t · (rawMax - rawMin))，round = 截断 + (±0.5 补正)
// 调用示例 / usage: w := FC_DL_ModbusEngToRegister(fEng := 60.0, fEngMin := 0.0,
//   fEngMax := 100.0, nRawMin := 0, nRawMax := 27648, bErr => bE, bSaturated => bS);
//   返回 16589（60% 量程），可直接写入保持寄存器
// 扫描周期 / scan:  FUNCTION 无内部状态；建议在「写请求组帧」前调用一次，避免逐周期重算
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusEngToRegister : WORD
VAR_INPUT
    fEng    : LREAL;
    fEngMin : LREAL;
    fEngMax : LREAL;
    nRawMin : INT;
    nRawMax : INT;
END_VAR
VAR_OUTPUT
    bErr       : BOOL;
    bSaturated : BOOL;
END_VAR
VAR
    fSpan : LREAL;
    fT    : LREAL;
    fRaw  : LREAL;
    diRaw : DINT;
    diLo  : DINT;
    diHi  : DINT;
END_VAR

bErr := FALSE;
bSaturated := FALSE;
FC_DL_ModbusEngToRegister := 0;

fSpan := fEngMax - fEngMin;
IF fSpan = 0.0 THEN
    bErr := TRUE;
    RETURN;
END_IF;

fT := (fEng - fEngMin) / fSpan;
IF fT < 0.0 THEN
    fT := 0.0;
    bSaturated := TRUE;
ELSIF fT > 1.0 THEN
    fT := 1.0;
    bSaturated := TRUE;
END_IF;

diLo := INT_TO_DINT(nRawMin);
diHi := INT_TO_DINT(nRawMax);
fRaw := DINT_TO_LREAL(diLo) + fT * (DINT_TO_LREAL(diHi) - DINT_TO_LREAL(diLo));

(* 截断 + 半格补正：负值同样向远离零方向取整，与现场四舍五入习惯一致 *)
IF fRaw >= 0.0 THEN
    diRaw := LREAL_TO_DINT(fRaw + 0.5);
ELSE
    diRaw := LREAL_TO_DINT(fRaw - 0.5);
END_IF;

(* 端点钳位：防止补正后越出量程一格 *)
IF diHi >= diLo THEN
    IF diRaw < diLo THEN
        diRaw := diLo;
    ELSIF diRaw > diHi THEN
        diRaw := diHi;
    END_IF;
ELSE
    IF diRaw > diLo THEN
        diRaw := diLo;
    ELSIF diRaw < diHi THEN
        diRaw := diHi;
    END_IF;
END_IF;

FC_DL_ModbusEngToRegister := DINT_TO_WORD(diRaw);

END_FUNCTION
