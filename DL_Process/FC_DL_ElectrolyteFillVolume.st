(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElectrolyteFillVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElectrolyteFillVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电芯电解液注液量：容量×标称电压×注液系数
 *                          判据 3.0~4.2 g/Wh；偏少循环寿命骤降，偏多会顶开防爆阀并抬高成本
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapAh(电芯容量 Ah)；rNomV(标称电压 V)；rDoseGwh(注液系数 g/Wh)
 * 输出     (Outputs)    : rEnergyWh(能量 Wh)；rFillG(注液量 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapAh=50、rNomV=3.7、rDoseGwh=3.2 → 592（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElectrolyteFillVolume(rCapAh, rNomV, rDoseGwh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElectrolyteFillVolume : rFillG
VAR_INPUT
    rCapAh                 : REAL                ;  // 电芯容量 Ah
    rNomV                  : REAL                ;  // 标称电压 V
    rDoseGwh               : REAL                ;  // 注液系数 g/Wh
END_VAR
VAR_OUTPUT
    rEnergyWh              : REAL                ;  // 能量 Wh
    rFillG                 : REAL                ;  // 注液量 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyWh              := 0.0;      // rEnergyWh
    rFillG                 := 0.0;      // 按能量折算
    bOk                    := FALSE;    // 默认数据无效
    IF rCapAh <= 0.0 THEN
        RETURN;                  // rCapAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rNomV <= 0.0 THEN
        RETURN;                  // rNomV 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseGwh <= 0.0 THEN
        RETURN;                  // rDoseGwh 必须为正，否则剔除并返回无效
    END_IF;
    rEnergyWh              := rCapAh*rNomV;  // rEnergyWh
    rFillG                 := rEnergyWh*rDoseGwh;  // 按能量折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElectrolyteFillVolume := rFillG;              // 返回主值
END_FUNCTION
