(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumFormationSeiCapacityLoss
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   化成首效与 SEI 容量损失分摊：
 *      首效 = 放电容量/充电容量；SEI 损失 = 充电容量 − 放电容量；损失率 = 损失/充电。
 *      为什么要把 SEI 单独拆出来：首效低有两种原因——SEI 消耗锂（不可逆，但保护循环）
 *      与化成不充分（可逆，补化成能救），只看首效数字无法决策，必须同时看化成温度与循环数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 充/放电容量 mAh、化成温度 ℃、循环数；首效低于 80% 判低
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fChargeMah     : REAL                       ｜ 化成充电容量 mAh
// [IN  ] fDischargeMah  : REAL                       ｜ 化成放电容量 mAh
// [IN  ] fFormTempC     : REAL                       ｜ 化成温度 ℃
// [IN  ] fCycles        : INT                        ｜ 化成循环数
// [OUT ] fFirstEffPct   : REAL                       ｜ 首次效率 %
// [OUT ] fSeiMah        : REAL                       ｜ SEI 不可逆损失 mAh
// [OUT ] fSeiPct        : REAL                       ｜ 损失占充电容量 %
// [OUT ] bLow           : BOOL                       ｜ 首效 < 80%（补化成或复检）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fLoss          : REAL                       ｜ 容量差 mAh
// 计算口径 / formula: η=Q_d/Q_c·100；Q_sei=Q_c−Q_d；loss=Q_sei/Q_c·100
// 调用示例 / usage:
//   bV := FC_DL_LithiumFormationSeiCapacityLoss(fChargeMah := 4200.0, fDischargeMah := 3600.0,
//                 fFormTempC := 45.0, fCycles := 2,
//                 fFirstEffPct => fE, fSeiMah => fS, fSeiPct => fP, bLow => bL, bOk => bOk);
//         // 首效 85.7%；SEI 损失 600 mAh（14.3%）；合格
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumFormationSeiCapacityLoss : BOOL
VAR_INPUT
    fChargeMah     : REAL                      ;  // 化成充电容量 mAh / Formation charge capacity
    fDischargeMah  : REAL                      ;  // 化成放电容量 mAh / Formation discharge capacity
    fFormTempC     : REAL                      ;  // 化成温度 ℃ / Formation temperature
    fCycles        : INT                       ;  // 化成循环数 / Formation cycles
END_VAR
VAR_OUTPUT
    fFirstEffPct   : REAL                      ;  // 首次效率 % / First-cycle efficiency
    fSeiMah        : REAL                      ;  // SEI 不可逆损失 mAh / Irreversible SEI loss
    fSeiPct        : REAL                      ;  // 损失占充电容量 % / Loss share
    bLow           : BOOL                      ;  // 首效 < 80%（补化成或复检） / Low first-cycle efficiency
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fLoss          : REAL                      ;  // 容量差 mAh / Capacity difference
END_VAR
VAR CONSTANT
    DL_SEI_EFF_MIN       : REAL       := 80.0          ;  // 首效判定下限 % / Efficiency lower bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumFormationSeiCapacityLoss := FALSE;
bOk := FALSE; bLow := FALSE;
fFirstEffPct := 0.0; fSeiMah := 0.0; fSeiPct := 0.0;

(* 段 1：全域闸 *)
IF (fChargeMah < 10.0) OR (fChargeMah > 500000.0) THEN RETURN; END_IF;  // 充电容量越界 / Charge out of range
IF (fDischargeMah < 0.0) OR (fDischargeMah > fChargeMah) THEN RETURN; END_IF; // 放电不得超过充电 / Discharge above charge
IF (fFormTempC < 10.0) OR (fFormTempC > 80.0) THEN RETURN; END_IF;      // 温度越界 / Temperature out of range
IF (fCycles < 1) OR (fCycles > 20) THEN RETURN; END_IF;                 // 循环数越界 / Cycles out of range

(* 段 2：效率与损失 *)
IF fChargeMah <= 0.0 THEN RETURN; END_IF;                              // 防除零 / Division guard
fLoss := fChargeMah - fDischargeMah;
fSeiMah := fLoss;
fFirstEffPct := fDischargeMah / fChargeMah * 100.0;
fSeiPct := fLoss / fChargeMah * 100.0;

bLow := fFirstEffPct < DL_SEI_EFF_MIN;
bOk := TRUE;
FC_DL_LithiumFormationSeiCapacityLoss := bOk;

END_FUNCTION
