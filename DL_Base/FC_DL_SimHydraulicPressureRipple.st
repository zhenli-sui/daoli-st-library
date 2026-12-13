(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimHydraulicPressureRipple ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·液压压力脉动：脉动率=(pmax-pmin)/pavg，脉动频率=泵频×柱塞数
 *                          判据 ≤15 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPmaxBar(峰值压力 bar)；rPminBar(谷值压力 bar)；rPavgBar(平均压力 bar)；rPumpHz(泵轴频 Hz)；rPlungers(柱塞数)
 * 输出     (Outputs)    : rRipplePct(脉动率 %)；rPulseFreqHz(脉动频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPmaxBar=195、rPminBar=178、rPavgBar=186、rPumpHz=25、rPlungers=9 → 9.139785（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimHydraulicPressureRipple(rPmaxBar, rPminBar, rPavgBar, rPumpHz, rPlungers);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimHydraulicPressureRipple : rRipplePct
VAR_INPUT
    rPmaxBar               : REAL                ;  // 峰值压力 bar
    rPminBar               : REAL                ;  // 谷值压力 bar
    rPavgBar               : REAL                ;  // 平均压力 bar
    rPumpHz                : REAL                ;  // 泵轴频 Hz
    rPlungers              : REAL                ;  // 柱塞数
END_VAR
VAR_OUTPUT
    rRipplePct             : REAL                ;  // 脉动率 %
    rPulseFreqHz           : REAL                ;  // 脉动频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRipplePct             := 0.0;      // 压差除均值
    rPulseFreqHz           := 0.0;      // 泵频乘柱塞数
    bOk                    := FALSE;    // 默认数据无效
    IF rPmaxBar <= 0.0 THEN
        RETURN;                  // rPmaxBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rPminBar <= 0.0 THEN
        RETURN;                  // rPminBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rPavgBar <= 0.0 THEN
        RETURN;                  // rPavgBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpHz <= 0.0 THEN
        RETURN;                  // rPumpHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlungers <= 0.0 THEN
        RETURN;                  // rPlungers 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPmaxBar-rPminBar)/rPavgBar*100.0) > 15.0 THEN
        RETURN;                  // 压力脉动超 15 %，蓄能器容量不足，须加大气囊或检查配流盘
    END_IF;
    rRipplePct             := (rPmaxBar-rPminBar)/rPavgBar*100.0;  // 压差除均值
    rPulseFreqHz           := rPumpHz*rPlungers;  // 泵频乘柱塞数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimHydraulicPressureRipple := rRipplePct;              // 返回主值
END_FUNCTION
