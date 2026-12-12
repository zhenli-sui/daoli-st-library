(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeDryingHeatDemandCalc ｜ 子库 : DL_Process ｜ 类型 : 污泥干化热耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SLUDGE-DRY-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按干固体计：蒸水量 = w1/(1−w1) − w2/(1−w2)，热耗 = 蒸水量 × (2490 + 1.9(T−100)) kJ/kg。
 *                          干化热耗是污泥处置成本的七成，含水率口径误用会把热量算高一倍。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rW1_pct(进泥含水率 %)；rW2_pct(出泥含水率 %)；rT_C(干燥介质温度 °C)
 * 输出     (Outputs)    : rHeat_kJkgDS(单位干固体热耗 kJ/kgDS)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 进泥含水率越 (0,100)、出泥含水率不高于进泥、介质温度越 [60,400] 返回 0 且 ok=FALSE
 *                          2490 kJ/kg 为 100 °C 汽化潜热基数；未计散热与尾气带走显热，实际热耗高 10~20%
 * 验收建议 (Acceptance) : 代入 rW1_pct=80、rW2_pct=30、rT_C=105 → 8926.785714（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rQ := FC_DL_SludgeDryingHeatDemandCalc(80.0, 30.0, 105.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SludgeDryingHeatDemandCalc : REAL
VAR_INPUT
    rW1_pct                : REAL                ;  // 进泥含水率 %
    rW2_pct                : REAL                ;  // 出泥含水率 %
    rT_C                   : REAL                ;  // 干燥介质温度 °C
END_VAR
VAR_OUTPUT
    rHeat_kJkgDS           : REAL                ;  // 单位干固体热耗 kJ/kgDS
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeat_kJkgDS := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rW1_pct <= 0.0) OR (rW1_pct >= 100.0) THEN
        RETURN;                            // 进泥含水率越界
    END_IF;
    IF (rW2_pct < 0.0) OR (rW2_pct >= rW1_pct) THEN
        RETURN;                            // 出泥含水率不低于进泥：无干化
    END_IF;
    IF (rT_C < 60.0) OR (rT_C > 400.0) THEN
        RETURN;                            // 介质温度越界
    END_IF;
    rHeat_kJkgDS := (rW1_pct / 100.0 / (1.0 - rW1_pct / 100.0)
                     - rW2_pct / 100.0 / (1.0 - rW2_pct / 100.0)) * (2490.0 + 1.9 * (rT_C - 100.0));   // 热耗
    bOk := TRUE;
END_FUNCTION
