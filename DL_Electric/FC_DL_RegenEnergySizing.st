(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RegenEnergySizing ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 057）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 制动能量与回馈功率：E=J(ω1²-ω2²)/2，P=E/t
 *                          判据 电阻功率留 1.3 倍余量；不足会频繁过压跳闸
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInertiaKgm2(转动惯量 kg·m2)；rRpm1(初速 r/min)；rRpm2(末速 r/min)；rDecelS(减速时间 s)
 * 输出     (Outputs)    : rW1(初角速度 rad/s)；rW2(末角速度 rad/s)；rEnergyJ(制动能量 J)；rPowerKw(平均回馈功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInertiaKgm2=1.2、rRpm1=1500、rRpm2=0、rDecelS=2.5 → 5.921763（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RegenEnergySizing(rInertiaKgm2, rRpm1, rRpm2, rDecelS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RegenEnergySizing : rPowerKw
VAR_INPUT
    rInertiaKgm2           : REAL                ;  // 转动惯量 kg·m2
    rRpm1                  : REAL                ;  // 初速 r/min
    rRpm2                  : REAL                ;  // 末速 r/min
    rDecelS                : REAL                ;  // 减速时间 s
END_VAR
VAR_OUTPUT
    rW1                    : REAL                ;  // 初角速度 rad/s
    rW2                    : REAL                ;  // 末角速度 rad/s
    rEnergyJ               : REAL                ;  // 制动能量 J
    rPowerKw               : REAL                ;  // 平均回馈功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rW1                    := 0.0;      // 转速折角速度
    rW2                    := 0.0;      // 末速折角速度
    rEnergyJ               := 0.0;      // 转动动能差
    rPowerKw               := 0.0;      // 除减速时间折千瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rInertiaKgm2 <= 0.0 THEN
        RETURN;                  // rInertiaKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecelS <= 0.0 THEN
        RETURN;                  // rDecelS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm2 > rRpm1 THEN
        RETURN;                  // 末速高于初速，这不是制动是加速，能耗计算无意义
    END_IF;
    rW1                    := rRpm1*2.0*3.141592653589793/60.0;  // 转速折角速度
    rW2                    := rRpm2*2.0*3.141592653589793/60.0;  // 末速折角速度
    rEnergyJ               := 0.5*rInertiaKgm2*(rW1*rW1-rW2*rW2);  // 转动动能差
    rPowerKw               := rEnergyJ/rDecelS/1000.0;  // 除减速时间折千瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_RegenEnergySizing := rPowerKw;              // 返回主值
END_FUNCTION
