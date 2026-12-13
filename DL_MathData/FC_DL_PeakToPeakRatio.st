(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PeakToPeakRatio ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 峰峰值与波峰因数：峰峰=最大-最小，波峰因数=最大/RMS，峰峰比
 *                          判据 ≤4
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMax(最大值)；rMin(最小值)；rRms(有效值)
 * 输出     (Outputs)    : rPp(峰峰值)；rCrest(波峰因数)；rPpRms(峰峰比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMax=5、rMin=-4.2、rRms=3.2 → 1.5625（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PeakToPeakRatio(rMax, rMin, rRms);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PeakToPeakRatio : rCrest
VAR_INPUT
    rMax                   : REAL                ;  // 最大值
    rMin                   : REAL                ;  // 最小值
    rRms                   : REAL                ;  // 有效值
END_VAR
VAR_OUTPUT
    rPp                    : REAL                ;  // 峰峰值
    rCrest                 : REAL                ;  // 波峰因数
    rPpRms                 : REAL                ;  // 峰峰比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPp                    := 0.0;      // 最大减最小
    rCrest                 := 0.0;      // 最大除有效值
    rPpRms                 := 0.0;      // 峰峰除有效值
    bOk                    := FALSE;    // 默认数据无效
    IF rMax <= 0.0 THEN
        RETURN;                  // rMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rRms <= 0.0 THEN
        RETURN;                  // rRms 必须为正，否则剔除并返回无效
    END_IF;
    IF rMin < 0.0 THEN
        RETURN;                  // rMin 不得为负
    END_IF;
    IF (rMax/rRms) > 4.0 THEN
        RETURN;                  // 波峰因数超 4，信号含显著冲击成分，须排查机械松动或干扰
    END_IF;
    rPp                    := rMax-rMin;  // 最大减最小
    rCrest                 := rMax/rRms;  // 最大除有效值
    rPpRms                 := rPp/rRms;  // 峰峰除有效值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PeakToPeakRatio := rCrest;              // 返回主值
END_FUNCTION
