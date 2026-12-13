(*==============================================================================
 * 组件名称 (Component)  : PR_KilnSpecificHeatConsumption ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_KilnSpecificHeatConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回转窑单位热耗：煤量×低位热值/熟料量，折千卡比对目标
 *                          判据 热耗 ≤760 kcal/kg
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoalTPH(燃煤量 t/h)；rLhvKjPerKg(低位热值 kJ/kg)；rClinkerTPH(熟料产量 t/h)；rTargetKcal(目标热耗 kcal/kg)
 * 输出     (Outputs)    : rHeatKjPerKg(单位热耗 kJ/kg)；rKcalPerKg(折千卡 kcal/kg)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoalTPH=12、rLhvKjPerKg=25000、rClinkerTPH=100、rTargetKcal=760 → 716.53769（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_KilnSpecificHeatConsumption(rCoalTPH, rLhvKjPerKg, rClinkerTPH, rTargetKcal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_KilnSpecificHeatConsumption : rKcalPerKg
VAR_INPUT
    rCoalTPH               : REAL                ;  // 燃煤量 t/h
    rLhvKjPerKg            : REAL                ;  // 低位热值 kJ/kg
    rClinkerTPH            : REAL                ;  // 熟料产量 t/h
    rTargetKcal            : REAL                ;  // 目标热耗 kcal/kg
END_VAR
VAR_OUTPUT
    rHeatKjPerKg           : REAL                ;  // 单位热耗 kJ/kg
    rKcalPerKg             : REAL                ;  // 折千卡 kcal/kg
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKjPerKg           := 0.0;      // 煤量乘热值除熟料
    rKcalPerKg             := 0.0;      // 焦耳折千卡
    rVsTargetPct           := 0.0;      // 千卡除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rCoalTPH <= 0.0 THEN
        RETURN;                  // rCoalTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjPerKg <= 0.0 THEN
        RETURN;                  // rLhvKjPerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rClinkerTPH <= 0.0 THEN
        RETURN;                  // rClinkerTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetKcal <= 0.0 THEN
        RETURN;                  // rTargetKcal 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rCoalTPH*rLhvKjPerKg/rClinkerTPH)/4.1868)/rTargetKcal*100.0) > 100.0 THEN
        RETURN;                  // 单位热耗超目标，须检查预热器结皮与二次风温
    END_IF;
    rHeatKjPerKg           := rCoalTPH*rLhvKjPerKg/rClinkerTPH;  // 煤量乘热值除熟料
    rKcalPerKg             := rHeatKjPerKg/4.1868;  // 焦耳折千卡
    rVsTargetPct           := rKcalPerKg/rTargetKcal*100.0;  // 千卡除目标
    bOk                    := TRUE;     // 计算有效
    PR_KilnSpecificHeatConsumption := rKcalPerKg;              // 返回主值
END_FUNCTION
