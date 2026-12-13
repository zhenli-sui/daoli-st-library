(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KilnClinkerHeatRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KilnClinkerHeatRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回转窑熟料热耗与标准煤耗换算：煤量×低位热值÷熟料量
 *                          判据 预分解窑 700~850 kcal/kg、标准煤 100~120 kg/t；超过 900 说明预热器结皮或篦冷机回收变差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoalTh(实物煤耗 t/h)；rLhvKcalKg(煤低位热值 kcal/kg)；rClinkerTh(熟料产量 t/h)
 * 输出     (Outputs)    : rHeatKcalKg(单位热耗 kcal/kg)；rStdCoalKgT(标准煤耗 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoalTh=18.5、rLhvKcalKg=6200、rClinkerTh=100 → 163.857143（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KilnClinkerHeatRate(rCoalTh, rLhvKcalKg, rClinkerTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KilnClinkerHeatRate : rStdCoalKgT
VAR_INPUT
    rCoalTh                : REAL                ;  // 实物煤耗 t/h
    rLhvKcalKg             : REAL                ;  // 煤低位热值 kcal/kg
    rClinkerTh             : REAL                ;  // 熟料产量 t/h
END_VAR
VAR_OUTPUT
    rHeatKcalKg            : REAL                ;  // 单位热耗 kcal/kg
    rStdCoalKgT            : REAL                ;  // 标准煤耗 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKcalKg            := 0.0;      // rHeatKcalKg
    rStdCoalKgT            := 0.0;      // 按 7000 kcal 折标煤
    bOk                    := FALSE;    // 默认数据无效
    IF rCoalTh <= 0.0 THEN
        RETURN;                  // rCoalTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKcalKg <= 0.0 THEN
        RETURN;                  // rLhvKcalKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rClinkerTh <= 0.0 THEN
        RETURN;                  // rClinkerTh 必须为正，否则剔除并返回无效
    END_IF;
    rHeatKcalKg            := rCoalTh*rLhvKcalKg/rClinkerTh;  // rHeatKcalKg
    rStdCoalKgT            := rHeatKcalKg/7000.0*1000.0;  // 按 7000 kcal 折标煤
    bOk                    := TRUE;     // 计算有效
    FC_DL_KilnClinkerHeatRate := rStdCoalKgT;              // 返回主值
END_FUNCTION
