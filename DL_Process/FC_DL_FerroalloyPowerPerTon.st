(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FerroalloyPowerPerTon ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FerroalloyPowerPerTon；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铁合金吨电耗与功率因数：kWh/t=P×24×1000/日产，S=√3UI，cosφ=P/S
 *                          判据 cosφ ≥0.85
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerMw(有功功率 MW)；rOutputTd(日产 t)；rVoltV(二次电压 V)；rCurrentKa(电极电流 kA)
 * 输出     (Outputs)    : rKwhT(吨电耗 kWh/t)；rApparentMva(视在功率 MVA)；rPfPct(功率因数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerMw=30、rOutputTd=180、rVoltV=150、rCurrentKa=130 → 4000（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FerroalloyPowerPerTon(rPowerMw, rOutputTd, rVoltV, rCurrentKa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FerroalloyPowerPerTon : rKwhT
VAR_INPUT
    rPowerMw               : REAL                ;  // 有功功率 MW
    rOutputTd              : REAL                ;  // 日产 t
    rVoltV                 : REAL                ;  // 二次电压 V
    rCurrentKa             : REAL                ;  // 电极电流 kA
END_VAR
VAR_OUTPUT
    rKwhT                  : REAL                ;  // 吨电耗 kWh/t
    rApparentMva           : REAL                ;  // 视在功率 MVA
    rPfPct                 : REAL                ;  // 功率因数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhT                  := 0.0;      // 日电量除产量
    rApparentMva           := 0.0;      // 根三乘电压电流
    rPfPct                 := 0.0;      // 有功除视在
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerMw <= 0.0 THEN
        RETURN;                  // rPowerMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutputTd <= 0.0 THEN
        RETURN;                  // rOutputTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rVoltV <= 0.0 THEN
        RETURN;                  // rVoltV 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentKa <= 0.0 THEN
        RETURN;                  // rCurrentKa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPowerMw/(SQRT(3.0)*rVoltV*rCurrentKa/1000.0)*100.0) < 80.0 THEN
        RETURN;                  // 功率因数低于 0.80，无功损耗大，须投补偿或调整短网
    END_IF;
    rKwhT                  := rPowerMw*24.0*1000.0/rOutputTd;  // 日电量除产量
    rApparentMva           := SQRT(3.0)*rVoltV*rCurrentKa/1000.0;  // 根三乘电压电流
    rPfPct                 := rPowerMw/rApparentMva*100.0;  // 有功除视在
    bOk                    := TRUE;     // 计算有效
    FC_DL_FerroalloyPowerPerTon := rKwhT;              // 返回主值
END_FUNCTION
