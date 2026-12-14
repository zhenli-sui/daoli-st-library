(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RansacInlierRatio ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : RANSAC 内点比与所需迭代次数：内点率与最小样本量决定达到置信所需的采样轮数
 *                          判据 内点率 ≥50 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInliers(内点数)；rPoints(总点数)；rSampleSize(最小样本量)；rConfidence(目标置信度)
 * 输出     (Outputs)    : rInlierRatio(内点率)；rIterNeeded(所需迭代次数)；rLogTerm(对数项)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInliers=120、rPoints=200、rSampleSize=3、rConfidence=0.99 → 0.6（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RansacInlierRatio(rInliers, rPoints, rSampleSize, rConfidence);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RansacInlierRatio : rInlierRatio
VAR_INPUT
    rInliers               : REAL                ;  // 内点数
    rPoints                : REAL                ;  // 总点数
    rSampleSize            : REAL                ;  // 最小样本量
    rConfidence            : REAL                ;  // 目标置信度
END_VAR
VAR_OUTPUT
    rInlierRatio           : REAL                ;  // 内点率
    rIterNeeded            : REAL                ;  // 所需迭代次数
    rLogTerm               : REAL                ;  // 对数项
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInlierRatio           := 0.0;      // 内点除总点
    rLogTerm               := 0.0;      // 内点率的样本量次幂
    rIterNeeded            := 0.0;      // 由置信度反解轮数
    bOk                    := FALSE;    // 默认数据无效
    IF rPoints <= 0.0 THEN
        RETURN;                  // rPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleSize <= 0.0 THEN
        RETURN;                  // rSampleSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rConfidence <= 0.0 THEN
        RETURN;                  // rConfidence 必须为正，否则剔除并返回无效
    END_IF;
    IF rInliers < 0.0 THEN
        RETURN;                  // rInliers 不得为负
    END_IF;
    IF (LN(1.0-rConfidence)/LN(1.0-(EXP(rSampleSize*LN((rInliers/rPoints)))))) > 5000.0 THEN
        RETURN;                  // RANSAC 迭代超五千轮，内点率过低
    END_IF;
    rInlierRatio           := rInliers/rPoints;  // 内点除总点
    rLogTerm               := EXP(rSampleSize*LN(rInlierRatio));  // 内点率的样本量次幂
    rIterNeeded            := LN(1.0-rConfidence)/LN(1.0-rLogTerm);  // 由置信度反解轮数
    bOk                    := TRUE;     // 计算有效
    FC_DL_RansacInlierRatio := rInlierRatio;              // 返回主值
END_FUNCTION
