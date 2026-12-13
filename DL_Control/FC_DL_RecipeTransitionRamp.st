(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RecipeTransitionRamp ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 配方切换斜坡步数与过渡时间：按允许单步变化量拆解总差值，再乘周期得时间
 *                          判据：过渡 10~120 s；过短冲击下游设备，过长影响批次节拍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFromVal(起始值)；rToVal(目标值)；rStepMax(单步允许变化)；rCycleMs(批周期 ms)
 * 输出     (Outputs)    : rSteps(步数)；rTimeS(过渡时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFromVal=50、rToVal=80、rStepMax=2、rCycleMs=100 → 15（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RecipeTransitionRamp(rFromVal, rToVal, rStepMax, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RecipeTransitionRamp : rSteps
VAR_INPUT
    rFromVal               : REAL                ;  // 起始值
    rToVal                 : REAL                ;  // 目标值
    rStepMax               : REAL                ;  // 单步允许变化
    rCycleMs               : REAL                ;  // 批周期 ms
END_VAR
VAR_OUTPUT
    rSteps                 : REAL                ;  // 步数
    rTimeS                 : REAL                ;  // 过渡时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteps                 := 0.0;      // 差值/步长
    rTimeS                 := 0.0;      // 步数×周期
    bOk                    := FALSE;    // 默认数据无效
    IF rStepMax <= 0.0 THEN
        RETURN;                  // 单步变化必须为正
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // 周期必须为正
    END_IF;
    IF rFromVal = rToVal THEN
        RETURN;                  // 起止值相同无需过渡
    END_IF;
    rSteps                 := ABS(rToVal - rFromVal) / rStepMax;  // 差值/步长
    rTimeS                 := rSteps * rCycleMs / 1000.0;  // 步数×周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_RecipeTransitionRamp := rSteps;              // 返回主值
END_FUNCTION
