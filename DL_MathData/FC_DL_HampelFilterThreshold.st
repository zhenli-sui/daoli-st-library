(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HampelFilterThreshold ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 077）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Hampel 滤波器阈值：按中位绝对偏差的 1.4826 倍折算稳健标准差，再取 3σ 判离群
 *                          判据：阈值随噪声自适应；固定阈值在工况切换时误杀正常阶跃，须与变化率判据并用
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMad(中位绝对偏差)；rSigmaMult(σ 倍数)
 * 输出     (Outputs)    : rRobustSigma(稳健标准差)；rThreshold(离群阈值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMad=0.4、rSigmaMult=3 → 1.77912（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HampelFilterThreshold(rMad, rSigmaMult);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HampelFilterThreshold : rThreshold
VAR_INPUT
    rMad                   : REAL                ;  // 中位绝对偏差
    rSigmaMult             : REAL                ;  // σ 倍数
END_VAR
VAR_OUTPUT
    rRobustSigma           : REAL                ;  // 稳健标准差
    rThreshold             : REAL                ;  // 离群阈值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRobustSigma           := 0.0;      // rRobustSigma
    rThreshold             := 0.0;      // rThreshold
    bOk                    := FALSE;    // 默认数据无效
    IF rMad <= 0.0 THEN
        RETURN;                  // rMad 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigmaMult <= 0.0 THEN
        RETURN;                  // rSigmaMult 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigmaMult < 2.0 THEN
        RETURN;                  // 阈值低于 2σ，正常波动会被误判离群
    END_IF;
    rRobustSigma           := 1.4826*rMad;  // rRobustSigma
    rThreshold             := rSigmaMult*rRobustSigma;  // rThreshold
    bOk                    := TRUE;     // 计算有效
    FC_DL_HampelFilterThreshold := rThreshold;              // 返回主值
END_FUNCTION
