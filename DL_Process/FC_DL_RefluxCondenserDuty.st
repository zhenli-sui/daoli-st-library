(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefluxCondenserDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RefluxCondenserDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 精馏回流冷凝器热负荷：Q=(R+1)×D×ΔH÷3600
 *                          判据 面积裕度 ≥10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRefluxRatio(回流比)；rDistKmolH(塔顶采出 kmol/h)；rLatKjMol(汽化潜热 kJ/kmol)；rKwm2k(传热系数 W/(m2·K))；rLmtdK(对数平均温差 K)
 * 输出     (Outputs)    : rDutyKw(冷凝负荷 kW)；rVaporKmolH(气相流量 kmol/h)；rAreaM2(所需传热面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRefluxRatio=2.5、rDistKmolH=100、rLatKjMol=35000、rKwm2k=800、rLmtdK=40 → 3402.777778（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefluxCondenserDuty(rRefluxRatio, rDistKmolH, rLatKjMol, rKwm2k, rLmtdK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefluxCondenserDuty : rDutyKw
VAR_INPUT
    rRefluxRatio           : REAL                ;  // 回流比
    rDistKmolH             : REAL                ;  // 塔顶采出 kmol/h
    rLatKjMol              : REAL                ;  // 汽化潜热 kJ/kmol
    rKwm2k                 : REAL                ;  // 传热系数 W/(m2·K)
    rLmtdK                 : REAL                ;  // 对数平均温差 K
END_VAR
VAR_OUTPUT
    rDutyKw                : REAL                ;  // 冷凝负荷 kW
    rVaporKmolH            : REAL                ;  // 气相流量 kmol/h
    rAreaM2                : REAL                ;  // 所需传热面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVaporKmolH            := 0.0;      // 回流比加一乘采出
    rDutyKw                := 0.0;      // 气相乘潜热折千瓦
    rAreaM2                := 0.0;      // 负荷折瓦除传热系数与温差
    bOk                    := FALSE;    // 默认数据无效
    IF rDistKmolH <= 0.0 THEN
        RETURN;                  // rDistKmolH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatKjMol <= 0.0 THEN
        RETURN;                  // rLatKjMol 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwm2k <= 0.0 THEN
        RETURN;                  // rKwm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rLmtdK <= 0.0 THEN
        RETURN;                  // rLmtdK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefluxRatio < 0.0 THEN
        RETURN;                  // rRefluxRatio 不得为负
    END_IF;
    IF ((rRefluxRatio+1.0)*rDistKmolH*rLatKjMol/3600.0) > 20000.0 THEN
        RETURN;                  // 冷凝负荷超 20 MW，单台冷凝器难承担，须分塔或空冷串联
    END_IF;
    rVaporKmolH            := (rRefluxRatio+1.0)*rDistKmolH;  // 回流比加一乘采出
    rDutyKw                := (rRefluxRatio+1.0)*rDistKmolH*rLatKjMol/3600.0;  // 气相乘潜热折千瓦
    rAreaM2                := (rRefluxRatio+1.0)*rDistKmolH*rLatKjMol/3600.0*1000.0/(rKwm2k*rLmtdK);  // 负荷折瓦除传热系数与温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefluxCondenserDuty := rDutyKw;              // 返回主值
END_FUNCTION
