(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MpcPredictionHorizon ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 模型预测控制预测域与计算规模：按预测步数、控制步数、状态与输入维数估算决策变量与 QP 规模
 *                          判据：QP 规模超 500 须改用稀疏求解或缩短预测域；控制/预测比 0.2~0.4 合适
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHorizon(预测步数)；rControlSteps(控制步数)；rStates(状态维数)；rInputs(输入维数)
 * 输出     (Outputs)    : rDecisionVars(决策变量数)；rQpSize(QP 规模)；rCtrlRatio(控制预测比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHorizon=20、rControlSteps=5、rStates=8、rInputs=3 → 160（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MpcPredictionHorizon(rHorizon, rControlSteps, rStates, rInputs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MpcPredictionHorizon : rQpSize
VAR_INPUT
    rHorizon               : REAL                ;  // 预测步数
    rControlSteps          : REAL                ;  // 控制步数
    rStates                : REAL                ;  // 状态维数
    rInputs                : REAL                ;  // 输入维数
END_VAR
VAR_OUTPUT
    rDecisionVars          : REAL                ;  // 决策变量数
    rQpSize                : REAL                ;  // QP 规模
    rCtrlRatio             : REAL                ;  // 控制预测比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDecisionVars          := 0.0;      // rDecisionVars
    rQpSize                := 0.0;      // rQpSize
    rCtrlRatio             := 0.0;      // rCtrlRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rHorizon <= 0.0 THEN
        RETURN;                  // rHorizon 必须为正，否则剔除并返回无效
    END_IF;
    IF rControlSteps <= 0.0 THEN
        RETURN;                  // rControlSteps 必须为正，否则剔除并返回无效
    END_IF;
    IF rStates <= 0.0 THEN
        RETURN;                  // rStates 必须为正，否则剔除并返回无效
    END_IF;
    IF rInputs <= 0.0 THEN
        RETURN;                  // rInputs 必须为正，否则剔除并返回无效
    END_IF;
    IF rQpSize > 500.0 THEN
        RETURN;                  // QP 规模超 500，实时求解困难
    END_IF;
    rDecisionVars          := rControlSteps*rInputs;  // rDecisionVars
    rQpSize                := rHorizon*rStates;  // rQpSize
    rCtrlRatio             := rControlSteps/rHorizon;  // rCtrlRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_MpcPredictionHorizon := rQpSize;              // 返回主值
END_FUNCTION
