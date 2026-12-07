(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSelfTestDurationCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（自检时长预算）
 * 功能 (Function)       :
 *   上电自检（POST）的时长预算核算：各项自检累加 vs 允许的启动时间，给出余量与超支项。
 *   这件事在产线调试末期才被发现，代价很高：工艺允许 8 秒内出首件，而自检项加起来 11 秒，
 *   要么砍自检（安全/诊断覆盖率下降），要么改节拍（产能下降）。
 *   提前把账算清楚，就能按「先砍哪一项」有依据地裁，而不是临时砍掉最关键的那项。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-2 表 A.1（诊断自检与
 *                         启动时的诊断要求）、ISO 13849-1 第 5 章（启动自检与停机监控）、
 *                         IEC 61131-3 任务配置（启动阶段任务周期）；预算模型自定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 各项时长单位 ms；允许启动时间 rBudgetMs 由工艺节拍给出；
 *                         输出余量 rMarginMs（负=超支）与建议裁剪量；
 *                         「可裁剪」标记由调用方按项目安全需求给定，本件不替人做安全决策
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   total = Σ duration_i                 （rCanCut=TRUE 的项也计入，先算真实值）
//   margin = budget - total
//   cutNeeded = max(0, total - budget)
//   cutAvail  = Σ duration_i（仅 rCanCut=TRUE 的项）
//   判据：margin >= 0 合格；超支但 cutAvail 足够 → 可裁剪；否则需改节拍
// 调用示例 / usage:
//   rM := FC_DL_DiagSelfTestDurationCalc(aDurationMs := aDur, aCanCut := aCut,
//           rBudgetMs := 8000.0, rTotalMs => rT, rMarginMs => rM, rCutAvailMs => rCA,
//           nVerdict => nV, bNeedTaktChange => bT);
// 扫描周期 / 按需（产线节拍与自检项变更时重算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DiagSelfTestDurationCalc : REAL
VAR_INPUT
    aDurationMs : ARRAY[0..7] OF REAL;  // 各自检项时长 [ms]
    aCanCut     : ARRAY[0..7] OF BOOL;  // 该项是否允许裁剪
    rBudgetMs   : REAL;                 // 允许启动时间 [ms]
END_VAR
VAR_OUTPUT
    rTotalMs      : REAL;  // 自检总时长 [ms]
    rMarginMs     : REAL;  // 余量 [ms]，负=超支
    rCutAvailMs   : REAL;  // 可裁剪总量 [ms]
    nVerdict      : INT;   // 0 超支不可裁 ｜ 1 需裁剪 ｜ 2 合格
    bNeedTaktChange : BOOL; // TRUE = 只能在工艺侧改节拍
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    i : INT;
END_VAR

// 段 1｜预置
rTotalMs := 0.0;
rMarginMs := 0.0;
rCutAvailMs := 0.0;
nVerdict := 2;
bNeedTaktChange := FALSE;

// 段 2｜累加（负数时长视为数据错，按 0 计）
FOR i := 0 TO 7 DO
    IF aDurationMs[i] > 0.0 THEN
        rTotalMs := rTotalMs + aDurationMs[i];
        IF aCanCut[i] THEN
            rCutAvailMs := rCutAvailMs + aDurationMs[i];
        END_IF;
    END_IF;
END_FOR;

// 段 3｜余量与结论
rMarginMs := rBudgetMs - rTotalMs;
IF rMarginMs >= 0.0 THEN
    nVerdict := 2;
ELSIF rCutAvailMs >= (-rMarginMs) THEN
    nVerdict := 1;   // 裁掉部分可裁项即可满足
ELSE
    nVerdict := 0;   // 全裁也不够，必须改节拍
    bNeedTaktChange := TRUE;
END_IF;

FC_DL_DiagSelfTestDurationCalc := rMarginMs;
END_FUNCTION
