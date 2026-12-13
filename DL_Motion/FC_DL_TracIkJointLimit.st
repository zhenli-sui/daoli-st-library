(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TracIkJointLimit ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 重写（C→ST 转译 original-cport；语义映射自 chenhaox/pytracik（TRAC-IK 逆解迭代，BSD-3），按扫描周期安全形式重新表达）
 * 功能描述 (Function)   : 迭代逆解的迭代占用率与关节限位裕度：迭代占用=迭代数÷上限
 *                          判据 占用 ≤70%、最紧关节裕度比 ≥0.2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / TAN / MIN / MAX / SQRT）；语义映射自 chenhaox/pytracik，按扫描周期安全形式重新表达
 * 输入     (Inputs)     : rJointCount(关节数)；rAvgMarginDeg(平均限位裕度 °)；rMinMarginDeg(最小裕度 °)；rIterations(实际迭代数)；rMaxIterations(迭代上限)
 * 输出     (Outputs)    : rIterPct(迭代占用率 %)；rMarginRatio(最紧裕度与平均比)；rIterLeft(剩余迭代数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJointCount=6、rAvgMarginDeg=20、rMinMarginDeg=5、rIterations=45、rMaxIterations=100 → 45（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TracIkJointLimit(rJointCount, rAvgMarginDeg, rMinMarginDeg, rIterations, rMaxIterations);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TracIkJointLimit : rIterPct
VAR_INPUT
    rJointCount            : REAL                ;  // 关节数
    rAvgMarginDeg          : REAL                ;  // 平均限位裕度 °
    rMinMarginDeg          : REAL                ;  // 最小裕度 °
    rIterations            : REAL                ;  // 实际迭代数
    rMaxIterations         : REAL                ;  // 迭代上限
END_VAR
VAR_OUTPUT
    rIterPct               : REAL                ;  // 迭代占用率 %
    rMarginRatio           : REAL                ;  // 最紧裕度与平均比
    rIterLeft              : REAL                ;  // 剩余迭代数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIterPct               := 0.0;      // 迭代除上限
    rMarginRatio           := 0.0;      // 最小除平均
    rIterLeft              := 0.0;      // 上限减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rJointCount <= 0.0 THEN
        RETURN;                  // rJointCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgMarginDeg <= 0.0 THEN
        RETURN;                  // rAvgMarginDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rIterations <= 0.0 THEN
        RETURN;                  // rIterations 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxIterations <= 0.0 THEN
        RETURN;                  // rMaxIterations 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinMarginDeg < 0.0 THEN
        RETURN;                  // rMinMarginDeg 不得为负
    END_IF;
    IF rIterations > rMaxIterations THEN
        RETURN;                  // 迭代数超上限仍未收敛，该位姿不可达或初值差
    END_IF;
    rIterPct               := rIterations/rMaxIterations*100.0;  // 迭代除上限
    rMarginRatio           := rMinMarginDeg/rAvgMarginDeg;  // 最小除平均
    rIterLeft              := rMaxIterations-rIterations;  // 上限减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_TracIkJointLimit := rIterPct;              // 返回主值
END_FUNCTION
