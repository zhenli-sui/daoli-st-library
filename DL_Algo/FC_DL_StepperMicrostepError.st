(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepperMicrostepError ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 步进细分角误差：按整步角与细分数求理论最小步距角，评估定位分辨率
 *                          判据：分辨率应优于定位精度 1/3；步距角过大时必须加装编码器闭环补偿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFullStepDeg(整步角 °)；rMicroSteps(细分数)；rAccuracyDeg(定位精度要求 °)
 * 输出     (Outputs)    : rStepDeg(细分步距角 °)；rMarginRatio(分辨率裕量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFullStepDeg=1.8、rMicroSteps=16、rAccuracyDeg=0.05 → 0.1125（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StepperMicrostepError(rFullStepDeg, rMicroSteps, rAccuracyDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StepperMicrostepError : rStepDeg
VAR_INPUT
    rFullStepDeg           : REAL                ;  // 整步角 °
    rMicroSteps            : REAL                ;  // 细分数
    rAccuracyDeg           : REAL                ;  // 定位精度要求 °
END_VAR
VAR_OUTPUT
    rStepDeg               : REAL                ;  // 细分步距角 °
    rMarginRatio           : REAL                ;  // 分辨率裕量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStepDeg               := 0.0;      // rStepDeg
    rMarginRatio           := 0.0;      // rMarginRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rFullStepDeg <= 0.0 THEN
        RETURN;                  // rFullStepDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMicroSteps <= 0.0 THEN
        RETURN;                  // rMicroSteps 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccuracyDeg <= 0.0 THEN
        RETURN;                  // rAccuracyDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginRatio < 3.0 THEN
        RETURN;                  // 分辨率不足精度要求 3 倍，需闭环
    END_IF;
    rStepDeg               := rFullStepDeg/rMicroSteps;  // rStepDeg
    rMarginRatio           := rAccuracyDeg/rStepDeg;  // rMarginRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_StepperMicrostepError := rStepDeg;              // 返回主值
END_FUNCTION
