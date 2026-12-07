(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OcppJsonMeterWhToKwh
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   OCPP MeterValues 电能量换算：报文里是"值 × 单位倍率 × 小数位"，Wh 与 kWh 混用极常见。
 *   把 Wh 直接当 kWh 记，账单会多 1000 倍；本件把三项合成统一 kWh 口径。
 * 溯源 (Origin)         : 道莅自研 · 依据 OCPP 1.6J 第 5.10 节 MeterValue（unit / multiplier / decimals）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 输入原始整数值与报文三家字段
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   nRawVal  报文 value 字段（整数）
//   nUnit    0=Wh 1=kWh 2=varh 3=kvarh 4=A 5=V 6=W ...（本件只处理 0/1）
//   nMultiplier 倍率（常为 1）
//   nDecimals   小数位（value 需 /10^decimals 才是真实值）
//   bReactive   非 0 表示无功，本件按无功效能记并置标志
// 计算口径 / formula:
//   real = raw × multiplier / 10^decimals
//   kWh  = (unit=0) ? real/1000 : real
//   无功量不得计入有功电费基数，单独置位返回
// 调用示例 / usage:
//   rKwh := FC_DL_OcppJsonMeterWhToKwh(nRawVal := 1250000, nUnit := 0, nMultiplier := 1,
//           nDecimals := 0, bReactive := FALSE, bBadUnit => bBad);
// 扫描周期 / 每条 MeterValues 一次
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OcppJsonMeterWhToKwh : REAL
VAR_INPUT
    nRawVal     : DINT;  // 原始值
    nUnit       : INT;   // 单位码
    nMultiplier : INT;   // 倍率
    nDecimals   : INT;   // 小数位
    bReactive   : BOOL;  // 无功标志
END_VAR
VAR_OUTPUT
    bBadUnit    : BOOL;  // TRUE = 单位码不在 0/1（未换算，需人工介入）
    bIsReactive : BOOL;  // TRUE = 无功电量
END_VAR
VAR CONSTANT
    DL_1000 : REAL := 1000.0;
    DL_0    : INT := 0;
    DL_1    : INT := 1;
    DL_10   : REAL := 10.0;
    DL_DEC  : INT := 6;
END_VAR
VAR
    rReal : REAL;
    rDiv  : REAL;
END_VAR

// 段 1｜预置
bBadUnit := FALSE;
bIsReactive := bReactive;
rReal := 0.0;

// 段 2｜小数位夹紧（>6 位无实际意义，防溢出）
IF nDecimals < 0 THEN
    nDecimals := 0;
ELSIF nDecimals > DL_DEC THEN
    nDecimals := DL_DEC;
END_IF;
rDiv := EXPT(DL_10, DINT_TO_REAL(nDecimals));

// 段 3｜还原真实值并换算 kWh
rReal := DINT_TO_REAL(nRawVal) * DINT_TO_REAL(nMultiplier) / rDiv;
IF nUnit = DL_0 THEN
    rReal := rReal / DL_1000;
ELSIF nUnit = DL_1 THEN
    ;  // 已是 kWh
ELSE
    bBadUnit := TRUE;
    IF (nUnit = 2) OR (nUnit = 3) THEN
        bIsReactive := TRUE;
    END_IF;
END_IF;

FC_DL_OcppJsonMeterWhToKwh := rReal;
END_FUNCTION
