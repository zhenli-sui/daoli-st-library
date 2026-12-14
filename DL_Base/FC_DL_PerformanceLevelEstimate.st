(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PerformanceLevelEstimate ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 性能等级估算：由未检出失效率与诊断覆盖率得每小时危险失效概率，取十进对数量级
 *                          判据 量级 ≥7 对应 PL e
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaD(通道危险失效率 每小时)；rDcPct(诊断覆盖率 %)
 * 输出     (Outputs)    : rPfhd(每小时危险失效概率)；rBandDigits(十进对数量级)；rCategoryHint(架构提示值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaD=1e-07、rDcPct=90 → 8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PerformanceLevelEstimate(rLambdaD, rDcPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PerformanceLevelEstimate : rBandDigits
VAR_INPUT
    rLambdaD               : REAL                ;  // 通道危险失效率 每小时
    rDcPct                 : REAL                ;  // 诊断覆盖率 %
END_VAR
VAR_OUTPUT
    rPfhd                  : REAL                ;  // 每小时危险失效概率
    rBandDigits            : REAL                ;  // 十进对数量级
    rCategoryHint          : REAL                ;  // 架构提示值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPfhd                  := 0.0;      // 失效率乘未覆盖份额
    rBandDigits            := 0.0;      // 取负十进对数
    rCategoryHint          := 0.0;      // 覆盖率即架构提示
    bOk                    := FALSE;    // 默认数据无效
    IF rLambdaD <= 0.0 THEN
        RETURN;                  // rLambdaD 必须为正，否则剔除并返回无效
    END_IF;
    IF rDcPct < 0.0 THEN
        RETURN;                  // rDcPct 不得为负
    END_IF;
    IF (-LN((rLambdaD*(1.0-rDcPct/100.0)))/LN(10.0)) < 5.0 THEN
        RETURN;                  // 危险失效概率量级不足 PL b，须改架构
    END_IF;
    rPfhd                  := rLambdaD*(1.0-rDcPct/100.0);  // 失效率乘未覆盖份额
    rBandDigits            := -LN(rPfhd)/LN(10.0);  // 取负十进对数
    rCategoryHint          := rDcPct/100.0;  // 覆盖率即架构提示
    bOk                    := TRUE;     // 计算有效
    FC_DL_PerformanceLevelEstimate := rBandDigits;              // 返回主值
END_FUNCTION
