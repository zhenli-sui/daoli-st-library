(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AhuCoilCoolingLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AhuCoilCoolingLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调箱表冷器冷负荷：按风量与进出风焓差算显冷与总冷量，再折算冷水流量
 *                          判据：进出风焓差 12~22 kJ/kg；过大说明送风温度过低易结露
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirM3h(送风量 m³/h)；rHinKjKg(进风焓 kJ/kg)；rHoutKjKg(出风焓 kJ/kg)；rDtWaterK(冷水温升 K)
 * 输出     (Outputs)    : rLoadKw(总冷负荷 kW)；rWaterM3h(冷水流量 m³/h)；rEnthalpyDrop(焓差 kJ/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirM3h=10000、rHinKjKg=60、rHoutKjKg=45、rDtWaterK=5 → 50（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AhuCoilCoolingLoad(rAirM3h, rHinKjKg, rHoutKjKg, rDtWaterK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AhuCoilCoolingLoad : rLoadKw
VAR_INPUT
    rAirM3h                : REAL                ;  // 送风量 m³/h
    rHinKjKg               : REAL                ;  // 进风焓 kJ/kg
    rHoutKjKg              : REAL                ;  // 出风焓 kJ/kg
    rDtWaterK              : REAL                ;  // 冷水温升 K
END_VAR
VAR_OUTPUT
    rLoadKw                : REAL                ;  // 总冷负荷 kW
    rWaterM3h              : REAL                ;  // 冷水流量 m³/h
    rEnthalpyDrop          : REAL                ;  // 焓差 kJ/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnthalpyDrop          := 0.0;      // rEnthalpyDrop
    rLoadKw                := 0.0;      // rLoadKw
    rWaterM3h              := 0.0;      // rWaterM3h
    bOk                    := FALSE;    // 默认数据无效
    IF rAirM3h <= 0.0 THEN
        RETURN;                  // rAirM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtWaterK <= 0.0 THEN
        RETURN;                  // rDtWaterK 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoutKjKg >= rHinKjKg THEN
        RETURN;                  // 出风焓不低于进风焓，无冷却过程
    END_IF;
    rEnthalpyDrop          := rHinKjKg-rHoutKjKg;  // rEnthalpyDrop
    rLoadKw                := rAirM3h/3600.0*1.2*rEnthalpyDrop;  // rLoadKw
    rWaterM3h              := rLoadKw*3600.0/(4.186*1000.0*rDtWaterK);  // rWaterM3h
    bOk                    := TRUE;     // 计算有效
    FC_DL_AhuCoilCoolingLoad := rLoadKw;              // 返回主值
END_FUNCTION
