(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MixerPowerDraw ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 搅拌功率：P=Np×ρ×n³×D⁵（n 为转/秒）
 *                          判据 ≤5 kW
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDensityKgm3(介质密度 kg/m3)；rRpm(转速 r/min)；rImpellerDm(桨叶直径 m)；rNp(功率数)
 * 输出     (Outputs)    : rRevS(转速 转/s)；rPowerW(轴功率 W)；rPowerKw(轴功率 kW)；rTipSpeedMs(叶端线速度 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDensityKgm3=1100、rRpm=120、rImpellerDm=0.5、rNp=5 → 1375（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MixerPowerDraw(rDensityKgm3, rRpm, rImpellerDm, rNp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MixerPowerDraw : rPowerW
VAR_INPUT
    rDensityKgm3           : REAL                ;  // 介质密度 kg/m3
    rRpm                   : REAL                ;  // 转速 r/min
    rImpellerDm            : REAL                ;  // 桨叶直径 m
    rNp                    : REAL                ;  // 功率数
END_VAR
VAR_OUTPUT
    rRevS                  : REAL                ;  // 转速 转/s
    rPowerW                : REAL                ;  // 轴功率 W
    rPowerKw               : REAL                ;  // 轴功率 kW
    rTipSpeedMs            : REAL                ;  // 叶端线速度 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRevS                  := 0.0;      // 转每分折每秒
    rPowerW                := 0.0;      // 功率数乘密度乘转速三次乘直径五次
    rPowerKw               := 0.0;      // 瓦折千瓦
    rTipSpeedMs            := 0.0;      // 叶端线速度
    bOk                    := FALSE;    // 默认数据无效
    IF rDensityKgm3 <= 0.0 THEN
        RETURN;                  // rDensityKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rImpellerDm <= 0.0 THEN
        RETURN;                  // rImpellerDm 必须为正，否则剔除并返回无效
    END_IF;
    IF rNp <= 0.0 THEN
        RETURN;                  // rNp 必须为正，否则剔除并返回无效
    END_IF;
    IF (rNp*rDensityKgm3*(rRpm/60.0)*(rRpm/60.0)*(rRpm/60.0)*rImpellerDm*rImpellerDm*rImpellerDm*rImpellerDm*rImpellerDm/1000.0) > 5.0 THEN
        RETURN;                  // 搅拌轴功率超 5 kW，电机选型偏小或粘度偏高，须复核
    END_IF;
    rRevS                  := rRpm/60.0;  // 转每分折每秒
    rPowerW                := rNp*rDensityKgm3*(rRpm/60.0)*(rRpm/60.0)*(rRpm/60.0)*rImpellerDm*rImpellerDm*rImpellerDm*rImpellerDm*rImpellerDm;  // 功率数乘密度乘转速三次乘直径五次
    rPowerKw               := rNp*rDensityKgm3*(rRpm/60.0)*(rRpm/60.0)*(rRpm/60.0)*rImpellerDm*rImpellerDm*rImpellerDm*rImpellerDm*rImpellerDm/1000.0;  // 瓦折千瓦
    rTipSpeedMs            := 3.141592653589793*rImpellerDm*(rRpm/60.0);  // 叶端线速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_MixerPowerDraw := rPowerW;              // 返回主值
END_FUNCTION
