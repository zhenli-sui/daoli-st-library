(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiWetBenchCarryover
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·湿法工艺
 * 功能 (Function)       :
 *   湿法槽的带出量与补液量：每片晶圆出槽带走一层液膜，按片数×单片带出体积累计，
 *   补液按带出量的固定倍数给（倍数 >1 是为了补上蒸发与反应消耗）。
 *   为什么按片数而不按产量面积：带出体积由片径与提拉速度决定，同批片径一致，
 *   片数就是最好的代理量；按面积算需要逐片图形占比，现场拿不到。
 *   输出槽体周转率（带出量/槽体积），超过 20 %/班 说明该槽的浓度已经不可控，
 *   不是补液能救的，要换槽液——这两件事必须分开报。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI C35（湿法化学品）、Semiconductor Manufacturing Handbook 第 11 章（清洗）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : fBathVol 为 0 返回 FALSE；补液量按带出×倍率；周转率按槽体积折算
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nWafers       : INT                      ｜ 本批出槽片数（1..200）
// [IN  ] fVolPerWaferMl : REAL                     ｜ 单片带出体积 mL（0.02..2.0）
// [IN  ] fBathVolL     : REAL                     ｜ 槽体有效体积 L（>0）
// [IN  ] fReplenFactor : REAL                     ｜ 补液倍率（1.0..2.0，典型 1.2）
// [OUT ] fCarryL       : REAL                     ｜ 本批带出量 L
// [OUT ] fReplenL      : REAL                     ｜ 建议补液量 L
// [OUT ] fTurnoverPct  : REAL                     ｜ 本批带出占槽体积 %
// [OUT ] bOverTurnover : BOOL                     ｜ 周转率超 20 %/批
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: carry_L = n×v_ml/1000；replen_L = carry_L×factor；turnover% = carry_L/bath_L×100
// 调用示例 / usage:
//   bOk := FC_DL_SemiWetBenchCarryover(nWafers := 50, fVolPerWaferMl := 0.35,
//            fBathVolL := 120.0, fReplenFactor := 1.2,
//            fCarryL => fC, fReplenL => fR, fTurnoverPct => fT, bOverTurnover => bO, bOk => bV);
//   // 50×0.35 = 17.5 mL = 0.0175 L；补 0.021 L；周转 0.015 %/批 → 正常
// 扫描周期 / scan:  每批出槽后调用一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiWetBenchCarryover : BOOL
VAR_INPUT
    nWafers        : INT;
    fVolPerWaferMl : REAL;
    fBathVolL      : REAL;
    fReplenFactor  : REAL;
END_VAR
VAR_OUTPUT
    fCarryL        : REAL;
    fReplenL       : REAL;
    fTurnoverPct   : REAL;
    bOverTurnover  : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fCarryL := 0.0; fReplenL := 0.0; fTurnoverPct := 0.0; bOverTurnover := FALSE;
IF (nWafers < 1) OR (nWafers > 200) OR (fVolPerWaferMl <= 0.0) OR (fVolPerWaferMl > 2.0) THEN
    FC_DL_SemiWetBenchCarryover := FALSE;
    RETURN;
END_IF;
IF (fBathVolL <= 0.0) OR (fReplenFactor < 1.0) OR (fReplenFactor > 2.0) THEN
    FC_DL_SemiWetBenchCarryover := FALSE;
    RETURN;
END_IF;

fCarryL := INT_TO_REAL(nWafers) * fVolPerWaferMl / 1000.0;
fReplenL := fCarryL * fReplenFactor;
fTurnoverPct := fCarryL / fBathVolL * 100.0;
bOverTurnover := (fTurnoverPct > 20.0);
bOk := TRUE;
FC_DL_SemiWetBenchCarryover := bOk;
END_FUNCTION
