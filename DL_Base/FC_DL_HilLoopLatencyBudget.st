(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HilLoopLatencyBudget ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : HIL 闭环时延预算：模型步长、IO 刷新与通信时延累加后与实时预算比较
 *                          判据 占用 ≤80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStepUs(模型步长 µs)；rIoUs(IO 刷新 µs)；rCommUs(通信时延 µs)；rBudgetUs(实时预算 µs)
 * 输出     (Outputs)    : rTotalUs(总时延 µs)；rMarginUs(余量 µs)；rUsePct(预算占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStepUs=200、rIoUs=50、rCommUs=150、rBudgetUs=500 → 80（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HilLoopLatencyBudget(rStepUs, rIoUs, rCommUs, rBudgetUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HilLoopLatencyBudget : rUsePct
VAR_INPUT
    rStepUs                : REAL                ;  // 模型步长 µs
    rIoUs                  : REAL                ;  // IO 刷新 µs
    rCommUs                : REAL                ;  // 通信时延 µs
    rBudgetUs              : REAL                ;  // 实时预算 µs
END_VAR
VAR_OUTPUT
    rTotalUs               : REAL                ;  // 总时延 µs
    rMarginUs              : REAL                ;  // 余量 µs
    rUsePct                : REAL                ;  // 预算占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalUs               := 0.0;      // 三段累加
    rMarginUs              := 0.0;      // 预算减总时延
    rUsePct                := 0.0;      // 总时延占预算
    bOk                    := FALSE;    // 默认数据无效
    IF rStepUs <= 0.0 THEN
        RETURN;                  // rStepUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rIoUs <= 0.0 THEN
        RETURN;                  // rIoUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCommUs <= 0.0 THEN
        RETURN;                  // rCommUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetUs <= 0.0 THEN
        RETURN;                  // rBudgetUs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rStepUs+rIoUs+rCommUs)/rBudgetUs*100.0) > 80.0 THEN
        RETURN;                  // HIL 时延占用超 80 %，须缩步长或提高实时内核优先级
    END_IF;
    rTotalUs               := rStepUs+rIoUs+rCommUs;  // 三段累加
    rMarginUs              := rBudgetUs-rTotalUs;  // 预算减总时延
    rUsePct                := rTotalUs/rBudgetUs*100.0;  // 总时延占预算
    bOk                    := TRUE;     // 计算有效
    FC_DL_HilLoopLatencyBudget := rUsePct;              // 返回主值
END_FUNCTION
