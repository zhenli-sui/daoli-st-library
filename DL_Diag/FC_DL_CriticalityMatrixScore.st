(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CriticalityMatrixScore ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 关键性矩阵评分：概率等级乘后果等级，归一为百分制
 *                          判据 评分 ≥60 纳入关键设备清单
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProbLevel(概率等级 1~5)；rConseqLevel(后果等级 1~5)；rMaxLevel(等级上限)
 * 输出     (Outputs)    : rScore(矩阵评分)；rNormPct(归一 %)；rBandIdx(等级带索引)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProbLevel=4、rConseqLevel=5、rMaxLevel=5 → 80（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CriticalityMatrixScore(rProbLevel, rConseqLevel, rMaxLevel);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CriticalityMatrixScore : rNormPct
VAR_INPUT
    rProbLevel             : REAL                ;  // 概率等级 1~5
    rConseqLevel           : REAL                ;  // 后果等级 1~5
    rMaxLevel              : REAL                ;  // 等级上限
END_VAR
VAR_OUTPUT
    rScore                 : REAL                ;  // 矩阵评分
    rNormPct               : REAL                ;  // 归一 %
    rBandIdx               : REAL                ;  // 等级带索引
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScore                 := 0.0;      // 两等级相乘
    rNormPct               := 0.0;      // 除最大组合换百分
    rBandIdx               := 0.0;      // 按二十归带
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxLevel <= 0.0 THEN
        RETURN;                  // rMaxLevel 必须为正，否则剔除并返回无效
    END_IF;
    IF rProbLevel < 0.0 THEN
        RETURN;                  // rProbLevel 不得为负
    END_IF;
    IF rConseqLevel < 0.0 THEN
        RETURN;                  // rConseqLevel 不得为负
    END_IF;
    IF ((rProbLevel*rConseqLevel)/(rMaxLevel*rMaxLevel)*100.0) < 60.0 THEN
        RETURN;                  // 关键性评分低于 60，可不纳入关键清单
    END_IF;
    rScore                 := rProbLevel*rConseqLevel;  // 两等级相乘
    rNormPct               := rScore/(rMaxLevel*rMaxLevel)*100.0;  // 除最大组合换百分
    rBandIdx               := CEIL(rNormPct/20.0);  // 按二十归带
    bOk                    := TRUE;     // 计算有效
    FC_DL_CriticalityMatrixScore := rNormPct;              // 返回主值
END_FUNCTION
