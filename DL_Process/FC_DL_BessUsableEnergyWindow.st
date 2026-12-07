(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessUsableEnergyWindow
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能·可用能量窗口
 * 功能 (Function)       :
 *   储能系统在给定 SOC 窗口与 SOH 下的可放电量、可充电余量与满功率持续时间。
 *     Eusable = Cap × (SOC − SOC_lo)/100 × SOH/100 × η_dis
 *     Eroom   = Cap × (SOC_hi − SOC)/100 × SOH/100 ÷ η_ch
 *     持续时间 t = Eusable / P
 *   为什么充放电要除/乘不同效率：放电时可用量按放电效率打折，充电时要把效率损失
 *   算进“需要从电网取多少”，两者不能共用一个系数，否则申报的削峰容量会虚高。
 *   SOC 超出 [lo, hi] 时按越界处理（输出 0 并置 bOutOfWindow），不返回负能量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算能量与时间，不下发充放电指令；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCapKwh       : REAL                     ｜ 额定容量 kWh（1..100000）
// [IN  ] fSocPct       : REAL                     ｜ 当前 SOC %（0..100）
// [IN  ] fSocLoPct     : REAL                     ｜ 放电下限 %（典型 10）
// [IN  ] fSocHiPct     : REAL                     ｜ 充电上限 %（典型 95）
// [IN  ] fSohPct       : REAL                     ｜ 健康度 %（0..100）
// [IN  ] fPcsKw        : REAL                     ｜ PCS 额定功率 kW（>0）
// [IN  ] fDisEffPct    : REAL                     ｜ 放电效率 %（典型 95）
// [IN  ] fChEffPct     : REAL                     ｜ 充电效率 %（典型 96）
// [OUT ] fUsableKwh    : REAL                     ｜ 当前可放电量 kWh
// [OUT ] fRoomKwh      : REAL                     ｜ 当前尚可充入的电量 kWh（电网侧）
// [OUT ] fDurationH    : REAL                     ｜ 满功率可放电时间 h
// [OUT ] bOutOfWindow  : BOOL                     ｜ SOC 已越出 [lo, hi]
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Edis = Cap·(SOC−lo)/100·SOH/100·ηdis；Ech = Cap·(hi−SOC)/100·SOH/100/ηch
// 调用示例 / usage:
//   bOk := FC_DL_BessUsableEnergyWindow(fCapKwh := 1000.0, fSocPct := 62.0,
//            fSocLoPct := 10.0, fSocHiPct := 95.0, fSohPct := 96.0, fPcsKw := 500.0,
//            fDisEffPct := 95.0, fChEffPct := 96.0, fUsableKwh => fU,
//            fRoomKwh => fR, fDurationH => fT, bOutOfWindow => bO, bOk => bV);
//   // Edis = 1000×0.52×0.96×0.95 = 474 kWh；t = 474/500 = 0.95 h
// 扫描周期 / scan:  每 1~10 s 或每分钟刷新；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessUsableEnergyWindow : BOOL
VAR_INPUT
    fCapKwh        : REAL;
    fSocPct        : REAL;
    fSocLoPct      : REAL;
    fSocHiPct      : REAL;
    fSohPct        : REAL;
    fPcsKw         : REAL;
    fDisEffPct     : REAL;
    fChEffPct      : REAL;
END_VAR
VAR_OUTPUT
    fUsableKwh     : REAL;
    fRoomKwh       : REAL;
    fDurationH     : REAL;
    bOutOfWindow   : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fEffD          : REAL;
    fEffC          : REAL;
END_VAR
bOk := FALSE; fUsableKwh := 0.0; fRoomKwh := 0.0; fDurationH := 0.0; bOutOfWindow := FALSE;
IF (fCapKwh <= 0.0) OR (fPcsKw <= 0.0) THEN
    FC_DL_BessUsableEnergyWindow := FALSE;
    RETURN;
END_IF;
IF (fSocPct < 0.0) OR (fSocPct > 100.0) OR (fSohPct <= 0.0) OR (fSohPct > 100.0) THEN
    FC_DL_BessUsableEnergyWindow := FALSE;
    RETURN;
END_IF;
IF (fSocLoPct < 0.0) OR (fSocHiPct > 100.0) OR (fSocLoPct >= fSocHiPct) THEN
    FC_DL_BessUsableEnergyWindow := FALSE;
    RETURN;
END_IF;
IF (fDisEffPct <= 0.0) OR (fDisEffPct > 100.0) OR (fChEffPct <= 0.0) OR (fChEffPct > 100.0) THEN
    FC_DL_BessUsableEnergyWindow := FALSE;
    RETURN;
END_IF;

fEffD := fDisEffPct / 100.0;
fEffC := fChEffPct / 100.0;
bOutOfWindow := (fSocPct < fSocLoPct) OR (fSocPct > fSocHiPct);

// 段 1｜可放电量：只用窗口内的部分，SOH 折算容量衰减，放电效率打折
IF fSocPct > fSocLoPct THEN
    fUsableKwh := fCapKwh * ((fSocPct - fSocLoPct) / 100.0) * (fSohPct / 100.0) * fEffD;
END_IF;

// 段 2｜可充入量：电网侧口径要把充电效率除进去
IF fSocPct < fSocHiPct THEN
    fRoomKwh := fCapKwh * ((fSocHiPct - fSocPct) / 100.0) * (fSohPct / 100.0) / fEffC;
END_IF;

// 段 3｜满功率持续时间
fDurationH := fUsableKwh / fPcsKw;
bOk := TRUE;
FC_DL_BessUsableEnergyWindow := bOk;
END_FUNCTION
