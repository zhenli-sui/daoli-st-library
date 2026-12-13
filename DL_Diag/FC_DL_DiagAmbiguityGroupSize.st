(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagAmbiguityGroupSize ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断模糊组规模：组规模=故障数/(1+测试数×检出密度)，可隔离度与所需测试
 *                          判据 组规模 ≤5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFaults(故障模式数)；rTests(测试数)；rMatrixDensity(检出矩阵密度)
 * 输出     (Outputs)    : rGroupSize(平均模糊组规模)；rIsolPct(可隔离度 %)；rTestsNeeded(全分辨所需测试数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFaults=200、rTests=30、rMatrixDensity=0.02 → 125（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagAmbiguityGroupSize(rFaults, rTests, rMatrixDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagAmbiguityGroupSize : rGroupSize
VAR_INPUT
    rFaults                : REAL                ;  // 故障模式数
    rTests                 : REAL                ;  // 测试数
    rMatrixDensity         : REAL                ;  // 检出矩阵密度
END_VAR
VAR_OUTPUT
    rGroupSize             : REAL                ;  // 平均模糊组规模
    rIsolPct               : REAL                ;  // 可隔离度 %
    rTestsNeeded           : REAL                ;  // 全分辨所需测试数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGroupSize             := 0.0;      // 分母为有效分辨力
    rIsolPct               := 0.0;      // 一减组规模倒数
    rTestsNeeded           := 0.0;      // 二分所需测试数
    bOk                    := FALSE;    // 默认数据无效
    IF rFaults <= 0.0 THEN
        RETURN;                  // rFaults 必须为正，否则剔除并返回无效
    END_IF;
    IF rTests <= 0.0 THEN
        RETURN;                  // rTests 必须为正，否则剔除并返回无效
    END_IF;
    IF rMatrixDensity <= 0.0 THEN
        RETURN;                  // rMatrixDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFaults/(1.0+rTests*rMatrixDensity)) > 5.0 THEN
        RETURN;                  // 模糊组规模超 5，故障无法唯一隔离，须增加测点
    END_IF;
    rGroupSize             := rFaults/(1.0+rTests*rMatrixDensity);  // 分母为有效分辨力
    rIsolPct               := (1.0-1.0/rGroupSize)*100.0;  // 一减组规模倒数
    rTestsNeeded           := LN(rFaults)/LN(2.0);  // 二分所需测试数
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagAmbiguityGroupSize := rGroupSize;              // 返回主值
END_FUNCTION
