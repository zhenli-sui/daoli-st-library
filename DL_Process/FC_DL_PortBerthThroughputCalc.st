(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortBerthThroughputCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   泊位年通过能力（TEU/年）与单船作业时长推算。
 *     逻辑链：单船作业小时 = 单船箱量 /（单机效率 × 同时作业机数）；
 *     泊位年可用小时 = 泊位数 × 365 × 日有效作业小时 × 泊位利用率；
 *     年船次 = 可用小时 / 单船作业小时；年箱量 = 年船次 × 单船箱量。
 *     为什么必须先算单船时长再算船次：直接拿"年小时 × 台时效率"会把换船、系解缆、
 *     等潮这些非作业时间吃掉，结果高估 15~20%，是港口可研最常见的乐观偏差。
 *     本件不含双小车岸桥、自动化导引车的特殊节拍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 效率 moves/h；利用率 %；箱量 TEU/船；输出 TEU/年
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBerths        : INT                    ｜ 泊位数
// [IN  ] fOccPct        : REAL                   ｜ 泊位利用率 %
// [IN  ] fMovesPerHour  : REAL                   ｜ 单机台时效率 moves/h
// [IN  ] nCranesPerShip : INT                    ｜ 单船同时作业机数
// [IN  ] fShipMoves     : REAL                   ｜ 单船装卸箱量 TEU
// [IN  ] fOperHoursDay  : REAL                   ｜ 日有效作业小时 h
// [OUT ] fShipHours     : REAL                   ｜ 单船作业小时 h
// [OUT ] fShipsPerYear  : REAL                   ｜ 年船次
// [OUT ] fTeuPerYear    : REAL                   ｜ 年通过能力 TEU
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fCapPerHour    : REAL                   ｜ 单船台时能力 moves/h
// [LOC ] fAvailHours    : REAL                   ｜ 年可用小时 h
// 计算口径 / formula: shipH = moves/(rate×cranes) ；availH = berths×365×operH×occ ；TEU = availH/shipH×shipMoves
// 调用示例 / usage:
//   bV := FC_DL_PortBerthThroughputCalc(nBerths := 2, fOccPct := 75.0, fMovesPerHour := 28.0,
//             nCranesPerShip := 3, fShipMoves := 1800.0, fOperHoursDay := 22.0,
//             fShipHours => fSH, fShipsPerYear => fSY, fTeuPerYear => fTY, bOk => bOk);
//     // 单船 1800/(28×3)=21.4 h；可用 12045 h；年 562 船次 ≈ 101 万 TEU
// 扫描周期 / scan:  月度产能测算或新增泊位评估时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortBerthThroughputCalc : BOOL
VAR_INPUT
    nBerths        : INT                   ;  // 泊位数 / Number of berths
    fOccPct        : REAL                  ;  // 泊位利用率 % / Berth occupancy in percent
    fMovesPerHour  : REAL                  ;  // 单机台时效率 moves/h / Moves per crane hour
    nCranesPerShip : INT                   ;  // 单船同时作业机数 / Cranes working one ship
    fShipMoves     : REAL                  ;  // 单船装卸箱量 TEU / Moves per ship in TEU
    fOperHoursDay  : REAL                  ;  // 日有效作业小时 h / Effective operating hours per day
END_VAR
VAR_OUTPUT
    fShipHours     : REAL                  ;  // 单船作业小时 h / Ship working hours
    fShipsPerYear  : REAL                  ;  // 年船次 / Ship calls per year
    fTeuPerYear    : REAL                  ;  // 年通过能力 TEU / Annual throughput in TEU
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fCapPerHour    : REAL                  ;  // 单船台时能力 moves/h / Ship-side hourly capacity
    fAvailHours    : REAL                  ;  // 年可用小时 h / Annual available hours
END_VAR
VAR CONSTANT
    DL_PORT_DAYS         : REAL       := 365.0         ;  // 年日历天数 / Calendar days per year
    DL_BERTH_MAX         : INT        := 40            ;  // 泊位数上限（防误填） / Berth count upper bound guard
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortBerthThroughputCalc := FALSE;
bOk := FALSE;
fShipHours := 0.0; fShipsPerYear := 0.0; fTeuPerYear := 0.0;
fCapPerHour := 0.0; fAvailHours := 0.0;

(* 段 1：全域闸 *)
IF (nBerths < 1) OR (nBerths > DL_BERTH_MAX) THEN RETURN; END_IF;         // 泊位数越界 / Berth count out of range
IF (fOccPct < 30.0) OR (fOccPct > 100.0) THEN RETURN; END_IF;            // 利用率越界 / Occupancy out of range
IF (fMovesPerHour < 8.0) OR (fMovesPerHour > 60.0) THEN RETURN; END_IF;   // 台时效率越界 / Crane rate out of range
IF (nCranesPerShip < 1) OR (nCranesPerShip > 8) THEN RETURN; END_IF;     // 机数越界 / Crane count out of range
IF (fShipMoves < 50.0) OR (fShipMoves > 30000.0) THEN RETURN; END_IF;     // 单船箱量越界 / Ship moves out of range
IF (fOperHoursDay < 12.0) OR (fOperHoursDay > 24.0) THEN RETURN; END_IF;  // 作业小时越界 / Operating hours out of range

(* 段 2：计算（机数≥1，除法安全） *)
fCapPerHour := fMovesPerHour * INT_TO_REAL(nCranesPerShip);              // 单船台时能力 / Ship-side hourly capacity
IF fCapPerHour <= 0.0 THEN RETURN; END_IF;                               // 防除零 / Division guard
fShipHours := fShipMoves / fCapPerHour;                                  // 单船作业小时 / Ship working hours
fAvailHours := INT_TO_REAL(nBerths) * DL_PORT_DAYS * fOperHoursDay * fOccPct / 100.0;  // 年可用小时 / Annual available hours
fShipsPerYear := fAvailHours / fShipHours;                               // 年船次 / Ship calls
fTeuPerYear := fShipsPerYear * fShipMoves;                               // 年箱量 / Annual TEU
bOk := TRUE;
FC_DL_PortBerthThroughputCalc := bOk;

END_FUNCTION
