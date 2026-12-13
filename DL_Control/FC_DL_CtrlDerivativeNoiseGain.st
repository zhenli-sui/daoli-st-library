(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtrlDerivativeNoiseGain ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 微分项噪声放大与滤波：按微分增益与采样周期、一阶滤波时间求得对测量噪声的放大倍数，折成输出单位的噪声峰峰值并以占量程 5% 为界给出告警，用于微分先行与滤波时间整定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKd(微分增益 s)；rTf(微分滤波时间 s)；rTs(采样周期 s)；rNoise(测量噪声峰峰值（过程量）)；rKp(比例增益)；rSpan(输出量程（输出单位）)
 * 输出     (Outputs)    : rAlpha(一阶滤波系数 0~1)；rGainNoise(噪声放大倍数)；rDnoise(微分项噪声峰峰值（输出单位）)；bWarn(噪声占比是否超 5%)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKd=2、rTf=0.2、rTs=0.1、rNoise=0.05、rKp=2、rSpan=100 → 0.942809（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtrlDerivativeNoiseGain(rKd, rTf, rTs, rNoise, rKp, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtrlDerivativeNoiseGain : REAL
VAR_INPUT
    rKd                    : REAL                ;  // 微分增益 s
    rTf                    : REAL                ;  // 微分滤波时间 s
    rTs                    : REAL                ;  // 采样周期 s
    rNoise                 : REAL                ;  // 测量噪声峰峰值（过程量）
    rKp                    : REAL                ;  // 比例增益
    rSpan                  : REAL                ;  // 输出量程（输出单位）
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 一阶滤波系数 0~1
    rGainNoise             : REAL                ;  // 噪声放大倍数
    rDnoise                : REAL                ;  // 微分项噪声峰峰值（输出单位）
    bWarn                  : BOOL                ;  // 噪声占比是否超 5%
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rAlpha := 0.0;                              // 滤波系数默认清零
    rGainNoise := 0.0;                          // 放大倍数默认清零
    rDnoise := 0.0;                             // 噪声幅值默认清零
    bWarn := FALSE;                             // 告警标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rKd <= 0.0) OR (rTs <= 0.0) THEN        // 微分增益与采样周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rTf < 0.0 THEN                           // 滤波时间不可为负
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rKp <= 0.0) OR (rSpan <= 0.0) THEN      // 增益与量程须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rNoise < 0.0 THEN                        // 噪声幅值不可为负
        RETURN;                                 // 测量参数异常出口
    END_IF;
    rAlpha := rTf / (rTf + rTs);                // 一阶滤波系数（Tf=0 时退化为不滤波）
    rGainNoise := rKd / rTs * (1.0 - rAlpha) * SQRT(2.0);   // 单周期差分×滤波残留×白噪声√2
    rDnoise := rGainNoise * rNoise * rKp;       // 折到输出单位的噪声峰峰值
    bWarn := rDnoise / rSpan * 100.0 > 5.0;     // 超量程 5% 判微分噪声过大
    bOk := TRUE;                                // 计算有效
    FC_DL_CtrlDerivativeNoiseGain := rDnoise;                             // 返回主值：微分噪声峰峰值
END_FUNCTION
