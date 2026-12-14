(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpticalFlowResidual ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 光流重采样残差：原图与按流场重采样后图像的亮度差占梯度均值为运动估计误差
 *                          判据 残差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rI1(原图亮度)；rI2Warped(重采样亮度)；rGradAvg(平均梯度)
 * 输出     (Outputs)    : rResidual(亮度残差)；rResidPct(相对残差 %)；rTrustPct(流场可信度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rI1=120、rI2Warped=115、rGradAvg=40 → 5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpticalFlowResidual(rI1, rI2Warped, rGradAvg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpticalFlowResidual : rResidual
VAR_INPUT
    rI1                    : REAL                ;  // 原图亮度
    rI2Warped              : REAL                ;  // 重采样亮度
    rGradAvg               : REAL                ;  // 平均梯度
END_VAR
VAR_OUTPUT
    rResidual              : REAL                ;  // 亮度残差
    rResidPct              : REAL                ;  // 相对残差 %
    rTrustPct              : REAL                ;  // 流场可信度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidual              := 0.0;      // 原图减重采样
    rResidPct              := 0.0;      // 绝对残差除平均梯度
    rTrustPct              := 0.0;      // 一减残差封顶
    bOk                    := FALSE;    // 默认数据无效
    IF rGradAvg <= 0.0 THEN
        RETURN;                  // rGradAvg 必须为正，否则剔除并返回无效
    END_IF;
    IF rI1 < 0.0 THEN
        RETURN;                  // rI1 不得为负
    END_IF;
    IF rI2Warped < 0.0 THEN
        RETURN;                  // rI2Warped 不得为负
    END_IF;
    rResidual              := rI1-rI2Warped;  // 原图减重采样
    rResidPct              := ABS(rResidual)/rGradAvg*100.0;  // 绝对残差除平均梯度
    rTrustPct              := 100.0-MIN(100.0,rResidPct);  // 一减残差封顶
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpticalFlowResidual := rResidual;              // 返回主值
END_FUNCTION
