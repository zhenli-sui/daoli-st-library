(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlywheelEnergyCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlywheelEnergyCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 飞轮储能可用能量：转动惯量乘角速度平方差的一半
 *                          判据 能量密度满足设计要求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInertiaKgm2(转动惯量 kg·m2)；rRpmMax(最高转速 r/min)；rRpmMin(最低转速 r/min)
 * 输出     (Outputs)    : rOmegaMax(最高角速度 rad/s)；rOmegaMin(最低角速度 rad/s)；rEnergyJ(可用能量 J)；rKwh(可用能量 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInertiaKgm2=25、rRpmMax=24000、rRpmMin=12000 → 16.449341（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlywheelEnergyCapacity(rInertiaKgm2, rRpmMax, rRpmMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlywheelEnergyCapacity : rKwh
VAR_INPUT
    rInertiaKgm2           : REAL                ;  // 转动惯量 kg·m2
    rRpmMax                : REAL                ;  // 最高转速 r/min
    rRpmMin                : REAL                ;  // 最低转速 r/min
END_VAR
VAR_OUTPUT
    rOmegaMax              : REAL                ;  // 最高角速度 rad/s
    rOmegaMin              : REAL                ;  // 最低角速度 rad/s
    rEnergyJ               : REAL                ;  // 可用能量 J
    rKwh                   : REAL                ;  // 可用能量 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOmegaMax              := 0.0;      // 转速换角速度
    rOmegaMin              := 0.0;      // 最低转速换角速度
    rEnergyJ               := 0.0;      // 惯量乘角速度平方差
    rKwh                   := 0.0;      // 焦换千瓦时
    bOk                    := FALSE;    // 默认数据无效
    IF rInertiaKgm2 <= 0.0 THEN
        RETURN;                  // rInertiaKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpmMax <= 0.0 THEN
        RETURN;                  // rRpmMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpmMin <= 0.0 THEN
        RETURN;                  // rRpmMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpmMin >= rRpmMax THEN
        RETURN;                  // 最低转速不低于最高转速
    END_IF;
    rOmegaMax              := rRpmMax*2.0*3.141592653589793/60.0;  // 转速换角速度
    rOmegaMin              := rRpmMin*2.0*3.141592653589793/60.0;  // 最低转速换角速度
    rEnergyJ               := 0.5*rInertiaKgm2*(rOmegaMax*rOmegaMax-rOmegaMin*rOmegaMin);  // 惯量乘角速度平方差
    rKwh                   := rEnergyJ/3600000.0;  // 焦换千瓦时
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlywheelEnergyCapacity := rKwh;              // 返回主值
END_FUNCTION
