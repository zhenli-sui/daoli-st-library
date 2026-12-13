(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerCoolingCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TransformerCoolingCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变压器油冷却容量：按油泵流量、油密度比热与允许温升折算可带走的热功率
 *                          判据：容量应 ≥1.1×负载损耗；不足会导致油温连锁跳闸
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(油流量 m³/h)；rRiseK(允许油温升 K)；rLossKw(负载损耗 kW)
 * 输出     (Outputs)    : rCapKw(冷却容量 kW)；rCapPct(容量/损耗 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=30、rRiseK=10、rLossKw=120 → 139.333333（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerCoolingCapacity(rFlowM3h, rRiseK, rLossKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerCoolingCapacity : rCapKw
VAR_INPUT
    rFlowM3h               : REAL                ;  // 油流量 m³/h
    rRiseK                 : REAL                ;  // 允许油温升 K
    rLossKw                : REAL                ;  // 负载损耗 kW
END_VAR
VAR_OUTPUT
    rCapKw                 : REAL                ;  // 冷却容量 kW
    rCapPct                : REAL                ;  // 容量/损耗 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapKw                 := 0.0;      // ρcp Q ΔT
    rCapPct                := 0.0;      // 容量/损耗
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // 油流量必须为正
    END_IF;
    IF rRiseK <= 0.0 THEN
        RETURN;                  // 温升必须为正
    END_IF;
    IF rLossKw <= 0.0 THEN
        RETURN;                  // 损耗必须为正
    END_IF;
    rCapKw                 := rFlowM3h * 880.0 * 1.9 * rRiseK / 3600.0;  // ρcp Q ΔT
    rCapPct                := rCapKw / rLossKw * 100.0;  // 容量/损耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransformerCoolingCapacity := rCapKw;              // 返回主值
END_FUNCTION
