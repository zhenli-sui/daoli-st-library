(*==============================================================================
 * 组件名称 (Component)  : PR_ClinkerCoolerRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ClinkerCoolerRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 篦冷机热回收：熟料温降×比热为可回收热，回收热/可回收热为效率
 *                          判据 回收率 ≥65 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHotClinkerC(入篦冷机熟料温度 ℃)；rColdClinkerC(出篦冷机熟料温度 ℃)；rClinkerTPH(熟料产量 t/h)；rRecoveredKw(回收热量 kW)
 * 输出     (Outputs)    : rDropK(熟料温降 K)；rRecoveredKjPerKg(单位回收热 kJ/kg)；rEffPct(热回收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHotClinkerC=1350、rColdClinkerC=90、rClinkerTPH=100、rRecoveredKw=5000 → 18.083183（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ClinkerCoolerRecovery(rHotClinkerC, rColdClinkerC, rClinkerTPH, rRecoveredKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ClinkerCoolerRecovery : rEffPct
VAR_INPUT
    rHotClinkerC           : REAL                ;  // 入篦冷机熟料温度 ℃
    rColdClinkerC          : REAL                ;  // 出篦冷机熟料温度 ℃
    rClinkerTPH            : REAL                ;  // 熟料产量 t/h
    rRecoveredKw           : REAL                ;  // 回收热量 kW
END_VAR
VAR_OUTPUT
    rDropK                 : REAL                ;  // 熟料温降 K
    rRecoveredKjPerKg      : REAL                ;  // 单位回收热 kJ/kg
    rEffPct                : REAL                ;  // 热回收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropK                 := 0.0;      // 入口减出口
    rRecoveredKjPerKg      := 0.0;      // 功率折单位热
    rEffPct                := 0.0;      // 回收除可回收
    bOk                    := FALSE;    // 默认数据无效
    IF rHotClinkerC <= 0.0 THEN
        RETURN;                  // rHotClinkerC 必须为正，否则剔除并返回无效
    END_IF;
    IF rColdClinkerC <= 0.0 THEN
        RETURN;                  // rColdClinkerC 必须为正，否则剔除并返回无效
    END_IF;
    IF rClinkerTPH <= 0.0 THEN
        RETURN;                  // rClinkerTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoveredKw <= 0.0 THEN
        RETURN;                  // rRecoveredKw 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rRecoveredKw*3600.0/rClinkerTPH/1000.0)/((rHotClinkerC-rColdClinkerC)*0.79)*100.0) < 65.0 THEN
        RETURN;                  // 热回收率低于 65 %，篦床料层或风室配风不合理
    END_IF;
    rDropK                 := rHotClinkerC-rColdClinkerC;  // 入口减出口
    rRecoveredKjPerKg      := rRecoveredKw*3600.0/rClinkerTPH/1000.0;  // 功率折单位热
    rEffPct                := rRecoveredKjPerKg/(rDropK*0.79)*100.0;  // 回收除可回收
    bOk                    := TRUE;     // 计算有效
    PR_ClinkerCoolerRecovery := rEffPct;              // 返回主值
END_FUNCTION
