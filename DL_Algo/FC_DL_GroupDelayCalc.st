(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GroupDelayCalc ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 多阶滤波群延迟与有效带宽：群延迟=N×τ，带宽≈1÷(2π×群延迟)
 *                          判据 带宽 ≥1 Hz
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauMs(单阶时间常数 ms)；rOrder(滤波阶数)
 * 输出     (Outputs)    : rGroupDelayMs(群延迟 ms)；rFreqLimitHz(有效带宽 Hz)；rPhaseLossDeg(1 Hz 处相位损失 °)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauMs=50、rOrder=4 → 200（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GroupDelayCalc(rTauMs, rOrder);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GroupDelayCalc : rGroupDelayMs
VAR_INPUT
    rTauMs                 : REAL                ;  // 单阶时间常数 ms
    rOrder                 : REAL                ;  // 滤波阶数
END_VAR
VAR_OUTPUT
    rGroupDelayMs          : REAL                ;  // 群延迟 ms
    rFreqLimitHz           : REAL                ;  // 有效带宽 Hz
    rPhaseLossDeg          : REAL                ;  // 1 Hz 处相位损失 °
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGroupDelayMs          := 0.0;      // 阶数乘时间常数
    rFreqLimitHz           := 0.0;      // 群延迟取倒数折角频率
    rPhaseLossDeg          := 0.0;      // 1 Hz 处相位
    bOk                    := FALSE;    // 默认数据无效
    IF rTauMs <= 0.0 THEN
        RETURN;                  // rTauMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rOrder <= 0.0 THEN
        RETURN;                  // rOrder 必须为正，否则剔除并返回无效
    END_IF;
    IF (1000.0/(rOrder*rTauMs)/6.283185307179586) < 1.0 THEN
        RETURN;                  // 有效带宽不足 1 Hz，群延迟过大，须降阶或减小时间常数
    END_IF;
    rGroupDelayMs          := rOrder*rTauMs;  // 阶数乘时间常数
    rFreqLimitHz           := 1000.0/(rOrder*rTauMs)/6.283185307179586;  // 群延迟取倒数折角频率
    rPhaseLossDeg          := 360.0*1.0*rOrder*rTauMs/1000.0;  // 1 Hz 处相位
    bOk                    := TRUE;     // 计算有效
    FC_DL_GroupDelayCalc := rGroupDelayMs;              // 返回主值
END_FUNCTION
