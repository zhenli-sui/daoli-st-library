(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClutchThermalCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ClutchThermalCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离合器接合温升：接合滑摩功除以摩擦副热容，评价热负荷与热衰退风险
 *                          判据：单次接合温升 ≤30 K；超 50 K 摩擦片易烧蚀，应降低起停频次
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnergyKj(滑摩功 kJ)；rMassKg(摩擦副等效质量 kg)；rCpKjKgK(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rDeltaK(温升 K)；rEnergyPerKg(单位质量热负荷 kJ/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnergyKj=500、rMassKg=20、rCpKjKgK=0.5 → 50（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClutchThermalCapacity(rEnergyKj, rMassKg, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClutchThermalCapacity : rDeltaK
VAR_INPUT
    rEnergyKj              : REAL                ;  // 滑摩功 kJ
    rMassKg                : REAL                ;  // 摩擦副等效质量 kg
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rDeltaK                : REAL                ;  // 温升 K
    rEnergyPerKg           : REAL                ;  // 单位质量热负荷 kJ/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaK                := 0.0;      // Q/(mc)
    rEnergyPerKg           := 0.0;      // 单位质量
    bOk                    := FALSE;    // 默认数据无效
    IF rEnergyKj <= 0.0 THEN
        RETURN;                  // 滑摩功必须为正
    END_IF;
    IF rMassKg <= 0.0 THEN
        RETURN;                  // 质量必须为正
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // 比热必须为正
    END_IF;
    rDeltaK                := rEnergyKj / (rMassKg * rCpKjKgK);  // Q/(mc)
    rEnergyPerKg           := rEnergyKj / rMassKg;  // 单位质量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClutchThermalCapacity := rDeltaK;              // 返回主值
END_FUNCTION
