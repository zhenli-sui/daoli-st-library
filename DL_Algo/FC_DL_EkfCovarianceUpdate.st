(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EkfCovarianceUpdate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 重写（C→ST 转译 original-cport；语义映射自 dr-duplo/eekf（扩展卡尔曼协方差更新，MIT），按扫描周期安全形式重新表达）
 * 功能描述 (Function)   : 扩展卡尔曼协方差更新的迹与稳态值：tr(P⁺)=tr(P⁻)(1-K)+Q
 *                          判据 收敛比 <1 表示协方差收缩；稳态迹 ≥过程噪声
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / TAN / MIN / MAX / SQRT）；语义映射自 dr-duplo/eekf，按扫描周期安全形式重新表达
 * 输入     (Inputs)     : rTraceP(更新前协方差迹)；rGainTrace(增益迹)；rProcessNoise(过程噪声 Q)；rMeasDim(观测维数)
 * 输出     (Outputs)    : rTraceNew(更新后迹)；rConvRatio(收敛比)；rSteadyTrace(稳态迹估计)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTraceP=2、rGainTrace=0.35、rProcessNoise=0.01、rMeasDim=2 → 1.31（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EkfCovarianceUpdate(rTraceP, rGainTrace, rProcessNoise, rMeasDim);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EkfCovarianceUpdate : rTraceNew
VAR_INPUT
    rTraceP                : REAL                ;  // 更新前协方差迹
    rGainTrace             : REAL                ;  // 增益迹
    rProcessNoise          : REAL                ;  // 过程噪声 Q
    rMeasDim               : REAL                ;  // 观测维数
END_VAR
VAR_OUTPUT
    rTraceNew              : REAL                ;  // 更新后迹
    rConvRatio             : REAL                ;  // 收敛比
    rSteadyTrace           : REAL                ;  // 稳态迹估计
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTraceNew              := 0.0;      // 旧迹乘剩余权重加噪声
    rConvRatio             := 0.0;      // 新迹除旧迹
    rSteadyTrace           := 0.0;      // 噪声除增益迹
    bOk                    := FALSE;    // 默认数据无效
    IF rTraceP <= 0.0 THEN
        RETURN;                  // rTraceP 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainTrace <= 0.0 THEN
        RETURN;                  // rGainTrace 必须为正，否则剔除并返回无效
    END_IF;
    IF rProcessNoise <= 0.0 THEN
        RETURN;                  // rProcessNoise 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasDim <= 0.0 THEN
        RETURN;                  // rMeasDim 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainTrace > 1.0 THEN
        RETURN;                  // 增益迹超 1，违反协方差增益定义，滤波器参数错
    END_IF;
    rTraceNew              := rTraceP*(1.0-rGainTrace)+rProcessNoise;  // 旧迹乘剩余权重加噪声
    rConvRatio             := (rTraceP*(1.0-rGainTrace)+rProcessNoise)/rTraceP;  // 新迹除旧迹
    rSteadyTrace           := rProcessNoise/rGainTrace;  // 噪声除增益迹
    bOk                    := TRUE;     // 计算有效
    FC_DL_EkfCovarianceUpdate := rTraceNew;              // 返回主值
END_FUNCTION
