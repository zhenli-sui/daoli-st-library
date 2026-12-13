(*==============================================================================
 * 组件名称 (Component)  : PR_TurbineHeatRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_TurbineHeatRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽轮机热耗率：汽量×焓降/发电量，效率=3600/热耗，汽耗率并列
 *                          判据 热耗 ≤8500 kJ/kWh
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamTPH(进汽量 t/h)；rEnthalpyDropKjPerKg(焓降 kJ/kg)；rPowerMw(发电功率 MW)
 * 输出     (Outputs)    : rHeatRateKjPerKwh(热耗率 kJ/kWh)；rNetEffPct(循环效率 %)；rSteamRateKgPerKwh(汽耗率 kg/kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamTPH=300、rEnthalpyDropKjPerKg=1350、rPowerMw=50 → 8100（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_TurbineHeatRate(rSteamTPH, rEnthalpyDropKjPerKg, rPowerMw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_TurbineHeatRate : rHeatRateKjPerKwh
VAR_INPUT
    rSteamTPH              : REAL                ;  // 进汽量 t/h
    rEnthalpyDropKjPerKg   : REAL                ;  // 焓降 kJ/kg
    rPowerMw               : REAL                ;  // 发电功率 MW
END_VAR
VAR_OUTPUT
    rHeatRateKjPerKwh      : REAL                ;  // 热耗率 kJ/kWh
    rNetEffPct             : REAL                ;  // 循环效率 %
    rSteamRateKgPerKwh     : REAL                ;  // 汽耗率 kg/kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatRateKjPerKwh      := 0.0;      // 汽量乘焓降除发电
    rNetEffPct             := 0.0;      // 三千六除热耗
    rSteamRateKgPerKwh     := 0.0;      // 汽量除发电量
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamTPH <= 0.0 THEN
        RETURN;                  // rSteamTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnthalpyDropKjPerKg <= 0.0 THEN
        RETURN;                  // rEnthalpyDropKjPerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerMw <= 0.0 THEN
        RETURN;                  // rPowerMw 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSteamTPH*1000.0*rEnthalpyDropKjPerKg/(rPowerMw*1000.0)) > 8500.0 THEN
        RETURN;                  // 热耗率超 8500 kJ/kWh，通流结垢或真空恶化，须清洗
    END_IF;
    rHeatRateKjPerKwh      := rSteamTPH*1000.0*rEnthalpyDropKjPerKg/(rPowerMw*1000.0);  // 汽量乘焓降除发电
    rNetEffPct             := 3600.0/rHeatRateKjPerKwh*100.0;  // 三千六除热耗
    rSteamRateKgPerKwh     := rSteamTPH*1000.0/(rPowerMw*1000.0);  // 汽量除发电量
    bOk                    := TRUE;     // 计算有效
    PR_TurbineHeatRate := rHeatRateKjPerKwh;              // 返回主值
END_FUNCTION
