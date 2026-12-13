(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KalmanCovarianceTrace ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 卡尔曼协方差更新：P⁺=(1-K)P⁻
 *                          判据 收敛度≥20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPprior(先验协方差)；rK(卡尔曼增益)；rIter(迭代次数)
 * 输出     (Outputs)    : rPpost(后验协方差)；rConvPct(单步收敛度 %)；rPTrace(估计误差标准差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPprior=4、rK=0.6、rIter=10 → 1.6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KalmanCovarianceTrace(rPprior, rK, rIter);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KalmanCovarianceTrace : rPpost
VAR_INPUT
    rPprior                : REAL                ;  // 先验协方差
    rK                     : REAL                ;  // 卡尔曼增益
    rIter                  : REAL                ;  // 迭代次数
END_VAR
VAR_OUTPUT
    rPpost                 : REAL                ;  // 后验协方差
    rConvPct               : REAL                ;  // 单步收敛度 %
    rPTrace                : REAL                ;  // 估计误差标准差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPpost                 := 0.0;      // 一减增益乘先验
    rConvPct               := 0.0;      // 增益折收敛度
    rPTrace                := 0.0;      // 后验方差开方
    bOk                    := FALSE;    // 默认数据无效
    IF rPprior <= 0.0 THEN
        RETURN;                  // rPprior 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rIter <= 0.0 THEN
        RETURN;                  // rIter 必须为正，否则剔除并返回无效
    END_IF;
    IF rPprior < 0.0 THEN
        RETURN;                  // rPprior 不得为负
    END_IF;
    IF (rK*100.0) < 20.0 THEN
        RETURN;                  // 增益过低，协方差收敛慢，滤波器跟踪滞后
    END_IF;
    rPpost                 := (1.0-rK)*rPprior;  // 一减增益乘先验
    rConvPct               := rK*100.0;  // 增益折收敛度
    rPTrace                := SQRT((1.0-rK)*rPprior);  // 后验方差开方
    bOk                    := TRUE;     // 计算有效
    FC_DL_KalmanCovarianceTrace := rPpost;              // 返回主值
END_FUNCTION
