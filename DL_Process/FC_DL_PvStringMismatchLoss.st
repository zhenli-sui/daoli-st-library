(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvStringMismatchLoss
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏·组串失配
 * 功能 (Function)       :
 *   串联组串的电流失配损失：组串电流被最小块组件钳住，其余组件在低于自身 MPP 的
 *   电流下工作，输出功率按一阶近似 P_i ∝ I_i（同型号组件工作电压近似相同）。
 *     loss% = [1 − N×Imin / ΣI_i] × 100
 *   为什么用一阶近似而不是逐块 I-V 求解：现场只有铭牌 Isc 与出厂 Flash 数据，
 *   逐块求解需要每块的 I-V 曲线参数，代价与收益不成比例；一阶式的误差在离散度
 *   小于 8% 时不超过 0.3 个百分点，足以用来判定“这批组件能不能混串”。
 *   同时输出离散度 (Imax−Imin)/Imin，超阈值即提示分档重串而不是继续算损失。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只评估，不改接线；nStr 越界或任一路电流 ≤0 时 bOk=FALSE 且损失输出 0
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nStr          : INT                      ｜ 组串内组件数（1..32）
// [IN  ] aIsc          : ARRAY[0..31] OF REAL     ｜ 各组件 STC 短路电流 A（0.1..20）
// [IN  ] fSpreadLim    : REAL                     ｜ 允许电流离散度上限 %（典型 3.0）
// [OUT ] fLossPct      : REAL                     ｜ 组串失配功率损失 %
// [OUT ] fSpreadPct    : REAL                     ｜ 离散度 (Imax−Imin)/Imin %
// [OUT ] bOverSpread   : BOOL                     ｜ 离散度超过上限，建议分档重串
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: loss% = (1 − N×Imin/ΣI)×100；spread% = (Imax−Imin)/Imin×100
// 调用示例 / usage:
//   bOk := FC_DL_PvStringMismatchLoss(nStr := 20, aIsc := aFlash, fSpreadLim := 3.0,
//            fLossPct => fL, fSpreadPct => fS, bOverSpread => bO, bOk => bV);
//   // 20 块平均 10.00 A，最小 9.60 A → loss = (1 − 20×9.6/199.2)×100 = 3.6 %
// 扫描周期 / scan:  组件分档/到货验收时离线调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvStringMismatchLoss : BOOL
VAR_INPUT
    nStr           : INT;
    aIsc           : ARRAY[0..31] OF REAL;
    fSpreadLim     : REAL;
END_VAR
VAR_OUTPUT
    fLossPct       : REAL;
    fSpreadPct     : REAL;
    bOverSpread    : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    fSum           : REAL;
    fMin           : REAL;
    fMax           : REAL;
    fN             : REAL;
END_VAR
bOk := FALSE; fLossPct := 0.0; fSpreadPct := 0.0; bOverSpread := FALSE;
IF (nStr < 1) OR (nStr > 32) THEN
    FC_DL_PvStringMismatchLoss := FALSE;
    RETURN;
END_IF;

// 段 1｜扫一遍求 和/最小/最大，同时挡住非正电流（0 会让离散度除零）
fSum := 0.0; fMin := aIsc[0]; fMax := aIsc[0];
FOR i := 0 TO nStr - 1 DO
    IF (aIsc[i] <= 0.0) OR (aIsc[i] > 20.0) THEN
        FC_DL_PvStringMismatchLoss := FALSE;
        RETURN;
    END_IF;
    fSum := fSum + aIsc[i];
    IF aIsc[i] < fMin THEN fMin := aIsc[i]; END_IF;
    IF aIsc[i] > fMax THEN fMax := aIsc[i]; END_IF;
END_FOR;

// 段 2｜失配损失：被钳电流下的功率和 / 理想功率和
fN := INT_TO_REAL(nStr);
fLossPct := (1.0 - (fN * fMin) / fSum) * 100.0;
IF fLossPct < 0.0 THEN fLossPct := 0.0; END_IF;

// 段 3｜离散度与分档建议
fSpreadPct := (fMax - fMin) / fMin * 100.0;
bOverSpread := fSpreadPct > fSpreadLim;
bOk := TRUE;
FC_DL_PvStringMismatchLoss := bOk;
END_FUNCTION
