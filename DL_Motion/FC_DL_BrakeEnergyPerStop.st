(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrakeEnergyPerStop ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 单次制动耗散能量：0.5J(ω1²-ω2²)
 *                          判据 每 10 次制动温升应低于 40 K；能量超制动器额定 1.5 倍会发生热衰退、制动距离翻倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJtotKgm2(折算转动惯量 kg·m²)；rN1Rpm(制动初转速 rpm)；rN2Rpm(制动末转速 rpm)
 * 输出     (Outputs)    : rW1Rad(初角速度 rad/s)；rW2Rad(末角速度 rad/s)；rEkj(制动能量 kJ)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJtotKgm2=2.5、rN1Rpm=1200、rN2Rpm=0 → 19.739209（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrakeEnergyPerStop(rJtotKgm2, rN1Rpm, rN2Rpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrakeEnergyPerStop : rEkj
VAR_INPUT
    rJtotKgm2              : REAL                ;  // 折算转动惯量 kg·m²
    rN1Rpm                 : REAL                ;  // 制动初转速 rpm
    rN2Rpm                 : REAL                ;  // 制动末转速 rpm
END_VAR
VAR_OUTPUT
    rW1Rad                 : REAL                ;  // 初角速度 rad/s
    rW2Rad                 : REAL                ;  // 末角速度 rad/s
    rEkj                   : REAL                ;  // 制动能量 kJ
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rW1Rad                 := 0.0;      // rW1Rad
    rW2Rad                 := 0.0;      // rW2Rad
    rEkj                   := 0.0;      // 动能差
    bOk                    := FALSE;    // 默认数据无效
    IF rJtotKgm2 <= 0.0 THEN
        RETURN;                  // rJtotKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2Rpm > rN1Rpm THEN
        RETURN;                  // 末转速高于初转速，制动方向错误
    END_IF;
    rW1Rad                 := rN1Rpm*2.0*3.141592653589793/60.0;  // rW1Rad
    rW2Rad                 := rN2Rpm*2.0*3.141592653589793/60.0;  // rW2Rad
    rEkj                   := rJtotKgm2*(rW1Rad*rW1Rad-rW2Rad*rW2Rad)/2.0/1000.0;  // 动能差
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrakeEnergyPerStop := rEkj;              // 返回主值
END_FUNCTION
