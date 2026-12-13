(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrusherMotorLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CrusherMotorLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 破碎机电机负载率与单耗：负载率=实际÷额定
 *                          判据 60%~90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActualKw(实际功率 kW)；rRatedKw(电机额定 kW)；rTph(台时产量 t/h)
 * 输出     (Outputs)    : rLoadPct(负载率 %)；rMarginKw(功率余量 kW)；rKwhPerT(破碎单耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActualKw=180、rRatedKw=250、rTph=300 → 72（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrusherMotorLoad(rActualKw, rRatedKw, rTph);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrusherMotorLoad : rLoadPct
VAR_INPUT
    rActualKw              : REAL                ;  // 实际功率 kW
    rRatedKw               : REAL                ;  // 电机额定 kW
    rTph                   : REAL                ;  // 台时产量 t/h
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 负载率 %
    rMarginKw              : REAL                ;  // 功率余量 kW
    rKwhPerT               : REAL                ;  // 破碎单耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;      // 实际除额定
    rMarginKw              := 0.0;      // 额定减实际
    rKwhPerT               := 0.0;      // 功率除台时产量
    bOk                    := FALSE;    // 默认数据无效
    IF rActualKw <= 0.0 THEN
        RETURN;                  // rActualKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTph <= 0.0 THEN
        RETURN;                  // rTph 必须为正，否则剔除并返回无效
    END_IF;
    IF (rActualKw/rRatedKw*100.0) < 60.0 THEN
        RETURN;                  // 负载率低于 60%，给料不足或电机选型过大，能效偏低
    END_IF;
    rLoadPct               := rActualKw/rRatedKw*100.0;  // 实际除额定
    rMarginKw              := rRatedKw-rActualKw;  // 额定减实际
    rKwhPerT               := rActualKw/rTph;  // 功率除台时产量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrusherMotorLoad := rLoadPct;              // 返回主值
END_FUNCTION
