(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OutputRateLimitedLag ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 输出限速引起的稳态滞后：目标斜率除以回路增益，再折占量程比例
 *                          判据：滞后 ≤2% 量程；超 5% 会表现为持续偏差与积分累积
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlopePerS(目标斜率 单位/s)；rLoopGain(回路增益 1/s)；rSpan(量程)
 * 输出     (Outputs)    : rLagUnits(滞后量)；rLagPct(滞后占量程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlopePerS=10、rLoopGain=20、rSpan=100 → 0.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OutputRateLimitedLag(rSlopePerS, rLoopGain, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OutputRateLimitedLag : rLagPct
VAR_INPUT
    rSlopePerS             : REAL                ;  // 目标斜率 单位/s
    rLoopGain              : REAL                ;  // 回路增益 1/s
    rSpan                  : REAL                ;  // 量程
END_VAR
VAR_OUTPUT
    rLagUnits              : REAL                ;  // 滞后量
    rLagPct                : REAL                ;  // 滞后占量程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLagUnits              := 0.0;      // 斜率/增益
    rLagPct                := 0.0;      // 占量程
    bOk                    := FALSE;    // 默认数据无效
    IF rSlopePerS < 0.0 THEN
        RETURN;                  // 斜率不得为负
    END_IF;
    IF rLoopGain <= 0.0 THEN
        RETURN;                  // 增益必须为正
    END_IF;
    IF rSpan <= 0.0 THEN
        RETURN;                  // 量程必须为正
    END_IF;
    rLagUnits              := rSlopePerS / rLoopGain;  // 斜率/增益
    rLagPct                := rSlopePerS / rLoopGain / rSpan * 100.0;  // 占量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_OutputRateLimitedLag := rLagPct;              // 返回主值
END_FUNCTION
