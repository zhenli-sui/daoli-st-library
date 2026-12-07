(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessRoundTripLossSplit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能·效率分解
 * 功能 (Function)       :
 *   往返效率（RTE）实测值与辅助功耗占比分解。
 *     RTE = Eout / Ein × 100
 *     RTE_ex = (Eout / (Ein − Eaux)) × 100，Eaux = Paux × h
 *     aux% = Eaux / Ein × 100
 *   为什么要拆出辅助功耗：集装箱空调、BMS 供电、消防与加热常年耗电，在低利用率站点
 *   可占输入电量 5%~15%，把它算进“电池效率”会让电芯供应商与集成商互相扯皮；
 *   拆出来之后才能分清是电芯衰减（RTE 本体下降）还是热管理策略不当（aux 上升）。
 *   Eaux ≥ Ein 时物理上不成立，判数据异常而不是返回负效率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只做效率核算，不做补电决策；能量输入非正时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fEinKwh       : REAL                     ｜ 统计期交流侧充电电量 kWh（>0）
// [IN  ] fEoutKwh      : REAL                     ｜ 同期交流侧放电电量 kWh（≥0）
// [IN  ] fAuxKw        : REAL                     ｜ 辅助设备平均功率 kW（0..50）
// [IN  ] fHours        : REAL                     ｜ 统计期小时数 h（>0）
// [OUT ] fRtePct       : REAL                     ｜ 含辅助的往返效率 %
// [OUT ] fRteExAuxPct  : REAL                     ｜ 扣除辅助后的往返效率 %
// [OUT ] fAuxSharePct  : REAL                     ｜ 辅助电耗占输入 %
// [OUT ] bOk           : BOOL                     ｜ 数据自洽
// 计算口径 / formula: RTE = Eout/Ein；RTEex = Eout/(Ein−Paux·h)；aux% = Paux·h/Ein
// 调用示例 / usage:
//   bOk := FC_DL_BessRoundTripLossSplit(fEinKwh := 1200.0, fEoutKwh := 1032.0,
//            fAuxKw := 3.0, fHours := 24.0, fRtePct => fR, fRteExAuxPct => fRx,
//            fAuxSharePct => fA, bOk => bV);
//   // RTE = 86.0 %；Eaux=72 kWh → aux 6.0 %；RTEex = 1032/1128 = 91.5 %
// 扫描周期 / scan:  按一次完整充放循环或多日累计核算；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessRoundTripLossSplit : BOOL
VAR_INPUT
    fEinKwh        : REAL;
    fEoutKwh       : REAL;
    fAuxKw         : REAL;
    fHours         : REAL;
END_VAR
VAR_OUTPUT
    fRtePct        : REAL;
    fRteExAuxPct   : REAL;
    fAuxSharePct   : REAL;
    bOk            : BOOL;
END_VAR
VAR
    fEaux          : REAL;
    fDen           : REAL;
END_VAR
bOk := FALSE; fRtePct := 0.0; fRteExAuxPct := 0.0; fAuxSharePct := 0.0;
IF (fEinKwh <= 0.0) OR (fEoutKwh < 0.0) OR (fHours <= 0.0) OR (fAuxKw < 0.0) THEN
    FC_DL_BessRoundTripLossSplit := FALSE;
    RETURN;
END_IF;

// 段 1｜含辅助的往返效率
fRtePct := fEoutKwh / fEinKwh * 100.0;

// 段 2｜辅助电耗占比
fEaux := fAuxKw * fHours;
fAuxSharePct := fEaux / fEinKwh * 100.0;

// 段 3｜扣辅助后的本体效率：分母不得 ≤0（辅助电耗已吃掉全部输入即数据错）
fDen := fEinKwh - fEaux;
IF fDen <= 0.001 THEN
    FC_DL_BessRoundTripLossSplit := FALSE;
    RETURN;
END_IF;
fRteExAuxPct := fEoutKwh / fDen * 100.0;

bOk := TRUE;
FC_DL_BessRoundTripLossSplit := bOk;
END_FUNCTION
