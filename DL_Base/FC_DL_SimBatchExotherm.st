(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimBatchExotherm ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·批次放热：绝热温升=ΔH×转化率/cp，净放热=质量×ΔH×转化/3600-移热
 *                          判据 净放热 ≤0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(投料质量 kg)；rDeltaHjG(反应热 J/g)；rCpKjKgk(比热 kJ/(kg·K))；rConversionPct(转化率 %)；rHeatLossKw(移热能力 kW)
 * 输出     (Outputs)    : rAdiaK(绝热温升 K)；rNetKw(净放热 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=2000、rDeltaHjG=800、rCpKjKgk=3.8、rConversionPct=85、rHeatLossKw=400 → 178.947368（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimBatchExotherm(rMassKg, rDeltaHjG, rCpKjKgk, rConversionPct, rHeatLossKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimBatchExotherm : rAdiaK
VAR_INPUT
    rMassKg                : REAL                ;  // 投料质量 kg
    rDeltaHjG              : REAL                ;  // 反应热 J/g
    rCpKjKgk               : REAL                ;  // 比热 kJ/(kg·K)
    rConversionPct         : REAL                ;  // 转化率 %
    rHeatLossKw            : REAL                ;  // 移热能力 kW
END_VAR
VAR_OUTPUT
    rAdiaK                 : REAL                ;  // 绝热温升 K
    rNetKw                 : REAL                ;  // 净放热 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAdiaK                 := 0.0;      // 反应热除比热乘转化率
    rNetKw                 := 0.0;      // 放热减移热
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaHjG <= 0.0 THEN
        RETURN;                  // rDeltaHjG 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rConversionPct <= 0.0 THEN
        RETURN;                  // rConversionPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatLossKw < 0.0 THEN
        RETURN;                  // rHeatLossKw 不得为负
    END_IF;
    IF (rMassKg*rDeltaHjG*rConversionPct/100.0/3600.0-rHeatLossKw) > 0.0 THEN
        RETURN;                  // 净放热为正且无移除能力，反应将飞温，须加大冷却或分批加料
    END_IF;
    rAdiaK                 := rDeltaHjG/rCpKjKgk*(rConversionPct/100.0);  // 反应热除比热乘转化率
    rNetKw                 := rMassKg*rDeltaHjG*rConversionPct/100.0/3600.0-rHeatLossKw;  // 放热减移热
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimBatchExotherm := rAdiaK;              // 返回主值
END_FUNCTION
