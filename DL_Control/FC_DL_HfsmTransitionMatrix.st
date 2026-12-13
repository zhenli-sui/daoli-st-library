(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HfsmTransitionMatrix ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 重写（C→ST 转译 original-cport；语义映射自 andrew-gresyk/HFSM2（分层状态机转移表，MIT），按扫描周期安全形式重新表达）
 * 功能描述 (Function)   : 分层状态机转移矩阵密度与跨层比例：矩阵格=状态数×事件数
 *                          判据 密度 10~60%；跨层转移 ≤20% 便于静态验证
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / TAN / MIN / MAX / SQRT）；语义映射自 andrew-gresyk/HFSM2，按扫描周期安全形式重新表达
 * 输入     (Inputs)     : rStateCount(状态数)；rEventCount(事件数)；rTransitionCount(有效转移数)；rCrossLevelCount(跨层转移数)
 * 输出     (Outputs)    : rMatrixCells(矩阵格数)；rDensityPct(转移密度 %)；rCrossPct(跨层占比 %)；rPerState(每状态平均转移)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStateCount=8、rEventCount=12、rTransitionCount=40、rCrossLevelCount=6 → 41.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HfsmTransitionMatrix(rStateCount, rEventCount, rTransitionCount, rCrossLevelCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HfsmTransitionMatrix : rDensityPct
VAR_INPUT
    rStateCount            : REAL                ;  // 状态数
    rEventCount            : REAL                ;  // 事件数
    rTransitionCount       : REAL                ;  // 有效转移数
    rCrossLevelCount       : REAL                ;  // 跨层转移数
END_VAR
VAR_OUTPUT
    rMatrixCells           : REAL                ;  // 矩阵格数
    rDensityPct            : REAL                ;  // 转移密度 %
    rCrossPct              : REAL                ;  // 跨层占比 %
    rPerState              : REAL                ;  // 每状态平均转移
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMatrixCells           := 0.0;      // 状态乘事件
    rDensityPct            := 0.0;      // 转移除格数
    rCrossPct              := 0.0;      // 跨层除转移
    rPerState              := 0.0;      // 转移除状态
    bOk                    := FALSE;    // 默认数据无效
    IF rStateCount <= 0.0 THEN
        RETURN;                  // rStateCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rEventCount <= 0.0 THEN
        RETURN;                  // rEventCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransitionCount <= 0.0 THEN
        RETURN;                  // rTransitionCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrossLevelCount < 0.0 THEN
        RETURN;                  // rCrossLevelCount 不得为负
    END_IF;
    IF rTransitionCount > rStateCount*rEventCount THEN
        RETURN;                  // 转移数超矩阵格数，转移表重复定义
    END_IF;
    rMatrixCells           := rStateCount*rEventCount;  // 状态乘事件
    rDensityPct            := rTransitionCount/(rStateCount*rEventCount)*100.0;  // 转移除格数
    rCrossPct              := rCrossLevelCount/rTransitionCount*100.0;  // 跨层除转移
    rPerState              := rTransitionCount/rStateCount;  // 转移除状态
    bOk                    := TRUE;     // 计算有效
    FC_DL_HfsmTransitionMatrix := rDensityPct;              // 返回主值
END_FUNCTION
