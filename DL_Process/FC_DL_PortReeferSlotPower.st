(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortReeferSlotPower
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（冷藏箱插座位负荷）
 * 功能 (Function)       :
 *   冷藏箱插座位负荷与配电余量：按插入数量、箱型功耗与同时率算实际需求，
 *   并给出剩余可插入数。堆场"插座位够"不等于"配电够"——同时率取错一个数，
 *   夏天一跳闸就是一排冻货。
 * 溯源 (Origin)         : 道莅自研 · 依据 <冷藏箱堆场供电设计> 第 4 节同时率 与 GB 50054 低压配电设计
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 功率 kW、个数；40 尺箱约 6~9 kW，20 尺约 3~5 kW，同时率 0.7~0.85
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   nSlot40 / nSlot20  40 尺/20 尺已插箱数
//   rKw40 / rKw20      单箱功耗 [kW]
//   rCoincidence       同时率 [0~1]
//   rTxKva             变压器容量 [kVA]
//   rPf                功率因数
//   rReservePct        预留余量 [%]
// 计算口径 / formula:
//   P = (n40×kw40 + n20×kw20) × 同时率
//   S = P / pf；余量率 = (tx_kva - S) / tx_kva × 100
//   可再插 40 尺箱数 = (tx_kva×(1-reserve) - S) / (kw40×coinc/pf)
// 调用示例 / usage:
//   rLoadKw := FC_DL_PortReeferSlotPower(nSlot40 := 120, nSlot20 := 40, rKw40 := 7.5,
//           rKw20 := 4.0, rCoincidence := 0.8, rTxKva := 1600.0, rPf := 0.9,
//           rReservePct := 15.0, rMarginPct => rMargin, nAddable => nAdd);
// 扫描周期 / 每 5 min（插拔变化时立即复算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortReeferSlotPower : REAL
VAR_INPUT
    nSlot40      : INT;   // 40 尺箱数
    nSlot20      : INT;   // 20 尺箱数
    rKw40        : REAL;  // 单箱功耗 [kW]
    rKw20        : REAL;  // 单箱功耗 [kW]
    rCoincidence : REAL;  // 同时率
    rTxKva       : REAL;  // 变压器容量 [kVA]
    rPf          : REAL;  // 功率因数
    rReservePct  : REAL;  // 预留 [%]
END_VAR
VAR_OUTPUT
    rMarginPct   : REAL;  // 容量余量 [%]
    nAddable     : INT;   // 还可插入 40 尺箱数
    bShortage    : BOOL;  // TRUE = 余量低于预留
END_VAR
VAR CONSTANT
    DL_100  : REAL := 100.0;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    rP    : REAL;
    rS    : REAL;
    rUnit : REAL;
END_VAR

// 段 1｜预置
rMarginPct := 0.0;
nAddable := 0;
bShortage := FALSE;
rP := 0.0;

// 段 2｜有功与视在
rP := (DINT_TO_REAL(nSlot40) * rKw40 + DINT_TO_REAL(nSlot20) * rKw20) * rCoincidence;
IF rPf > DL_ZERO THEN
    rS := rP / rPf;
ELSE
    rS := rP;
END_IF;

// 段 3｜余量与可插数
IF rTxKva > DL_ZERO THEN
    rMarginPct := (rTxKva - rS) / rTxKva * DL_100;
    IF rMarginPct < rReservePct THEN
        bShortage := TRUE;
    END_IF;
    rUnit := rKw40 * rCoincidence / rPf;
    IF rUnit > DL_ZERO THEN
        nAddable := REAL_TO_INT((rTxKva * (1.0 - rReservePct / DL_100) - rS) / rUnit);
        IF nAddable < 0 THEN
            nAddable := 0;
        END_IF;
    END_IF;
END_IF;

FC_DL_PortReeferSlotPower := rP;
END_FUNCTION
