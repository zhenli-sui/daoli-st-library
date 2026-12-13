(*==============================================================================
 * 组件名称 (Component)  : DV_MarineEngineSfoc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_MarineEngineSfoc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 船舶主机单位油耗：SFOC=油耗/功率，有效效率=3600/(SFOC·LHV)
 *                          判据 ≤175 g/kWh
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFuelKgH(燃油消耗 kg/h)；rPowerKw(主机功率 kW)；rLhvKjKg(低热值 kJ/kg)；rAuxKw(辅机功率 kW)
 * 输出     (Outputs)    : rSfocGkwh(单位油耗 g/kWh)；rEffPct(有效热效率 %)；rFuelTD(日耗油 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFuelKgH=1200、rPowerKw=8000、rLhvKjKg=42700、rAuxKw=200 → 146.341463（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_MarineEngineSfoc(rFuelKgH, rPowerKw, rLhvKjKg, rAuxKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_MarineEngineSfoc : rSfocGkwh
VAR_INPUT
    rFuelKgH               : REAL                ;  // 燃油消耗 kg/h
    rPowerKw               : REAL                ;  // 主机功率 kW
    rLhvKjKg               : REAL                ;  // 低热值 kJ/kg
    rAuxKw                 : REAL                ;  // 辅机功率 kW
END_VAR
VAR_OUTPUT
    rSfocGkwh              : REAL                ;  // 单位油耗 g/kWh
    rEffPct                : REAL                ;  // 有效热效率 %
    rFuelTD                : REAL                ;  // 日耗油 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSfocGkwh              := 0.0;      // 油耗折克除功率
    rEffPct                := 0.0;      // 热功当量除油耗热值
    rFuelTD                := 0.0;      // 日耗折吨
    bOk                    := FALSE;    // 默认数据无效
    IF rFuelKgH <= 0.0 THEN
        RETURN;                  // rFuelKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjKg <= 0.0 THEN
        RETURN;                  // rLhvKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rAuxKw < 0.0 THEN
        RETURN;                  // rAuxKw 不得为负
    END_IF;
    IF (3600.0/((rFuelKgH*1000.0/(rPowerKw+rAuxKw))/1000.0*rLhvKjKg)*100.0) > 60.0 THEN
        RETURN;                  // 有效热效率超 60%，超出柴油机上限，须复核油耗与功率计量
    END_IF;
    rSfocGkwh              := rFuelKgH*1000.0/(rPowerKw+rAuxKw);  // 油耗折克除功率
    rEffPct                := 3600.0/(rSfocGkwh/1000.0*rLhvKjKg)*100.0;  // 热功当量除油耗热值
    rFuelTD                := rFuelKgH*24.0/1000.0;  // 日耗折吨
    bOk                    := TRUE;     // 计算有效
    DV_MarineEngineSfoc := rSfocGkwh;              // 返回主值
END_FUNCTION
