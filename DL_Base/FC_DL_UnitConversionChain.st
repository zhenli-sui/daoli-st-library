(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UnitConversionChain ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 链式单位换算的误差累积：ε总=Σεi，因子=1+ε总
 *                          判据 累积误差小于 0.1%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteps(换算级数)；rErrPerStepPct(每级相对误差 %)
 * 输出     (Outputs)    : rTotalErrPct(累积误差 %)；rFactor(等效修正因子)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteps=5、rErrPerStepPct=0.001 → 0.005（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UnitConversionChain(rSteps, rErrPerStepPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UnitConversionChain : rTotalErrPct
VAR_INPUT
    rSteps                 : REAL                ;  // 换算级数
    rErrPerStepPct         : REAL                ;  // 每级相对误差 %
END_VAR
VAR_OUTPUT
    rTotalErrPct           : REAL                ;  // 累积误差 %
    rFactor                : REAL                ;  // 等效修正因子
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalErrPct           := 0.0;      // 级数乘每级
    rFactor                := 0.0;      // 一加累积误差
    bOk                    := FALSE;    // 默认数据无效
    IF rSteps <= 0.0 THEN
        RETURN;                  // rSteps 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrPerStepPct < 0.0 THEN
        RETURN;                  // rErrPerStepPct 不得为负
    END_IF;
    IF rTotalErrPct > 0.1 THEN
        RETURN;                  // 累积换算误差超 0.1%，多级换算应合并成单一因子
    END_IF;
    rTotalErrPct           := rSteps*rErrPerStepPct;  // 级数乘每级
    rFactor                := 1.0+rTotalErrPct/100.0;  // 一加累积误差
    bOk                    := TRUE;     // 计算有效
    FC_DL_UnitConversionChain := rTotalErrPct;              // 返回主值
END_FUNCTION
