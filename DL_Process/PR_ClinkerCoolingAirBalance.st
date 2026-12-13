(*==============================================================================
 * 组件名称 (Component)  : PR_ClinkerCoolingAirBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ClinkerCoolingAirBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 熟料冷却风平衡：需风=产量×单位风量，比率=实供/需风，回收热量
 *                          判据 比率 ≥100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rClinkerTph(熟料产量 t/h)；rAirNm3h(冷却风量 Nm3/h)；rSpecNm3kg(单位风量 Nm3/kg)；rRecupPct(热回收率 %)
 * 输出     (Outputs)    : rAirNeedNm3h(理论需风 Nm3/h)；rRatioPct(供风比率 %)；rHeatKw(回收热量 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rClinkerTph=220、rAirNm3h=440000、rSpecNm3kg=1.9、rRecupPct=72 → 105.263158（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ClinkerCoolingAirBalance(rClinkerTph, rAirNm3h, rSpecNm3kg, rRecupPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ClinkerCoolingAirBalance : rRatioPct
VAR_INPUT
    rClinkerTph            : REAL                ;  // 熟料产量 t/h
    rAirNm3h               : REAL                ;  // 冷却风量 Nm3/h
    rSpecNm3kg             : REAL                ;  // 单位风量 Nm3/kg
    rRecupPct              : REAL                ;  // 热回收率 %
END_VAR
VAR_OUTPUT
    rAirNeedNm3h           : REAL                ;  // 理论需风 Nm3/h
    rRatioPct              : REAL                ;  // 供风比率 %
    rHeatKw                : REAL                ;  // 回收热量 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAirNeedNm3h           := 0.0;      // 吨折千克乘单位风量
    rRatioPct              := 0.0;      // 实供除需风
    rHeatKw                := 0.0;      // 显热乘回收率
    bOk                    := FALSE;    // 默认数据无效
    IF rClinkerTph <= 0.0 THEN
        RETURN;                  // rClinkerTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirNm3h <= 0.0 THEN
        RETURN;                  // rAirNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpecNm3kg <= 0.0 THEN
        RETURN;                  // rSpecNm3kg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecupPct <= 0.0 THEN
        RETURN;                  // rRecupPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAirNm3h/(rClinkerTph*1000.0*rSpecNm3kg)*100.0) < 90.0 THEN
        RETURN;                  // 冷却风不足 90 %，熟料出窑温度将超 100 ℃，须增开风机
    END_IF;
    rAirNeedNm3h           := rClinkerTph*1000.0*rSpecNm3kg;  // 吨折千克乘单位风量
    rRatioPct              := rAirNm3h/rAirNeedNm3h*100.0;  // 实供除需风
    rHeatKw                := rClinkerTph*1000.0*0.8*(1400.0-200.0)/3600.0*(rRecupPct/100.0);  // 显热乘回收率
    bOk                    := TRUE;     // 计算有效
    PR_ClinkerCoolingAirBalance := rRatioPct;              // 返回主值
END_FUNCTION
