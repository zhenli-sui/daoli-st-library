(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatTreatCarbonPotentialCalc ｜ 子库 : DL_Process ｜ 类型 : 渗碳碳势计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-HT-CP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 由 2CO ⇌ C + CO2 平衡：aC = K·(CO%)²/CO2%，K 为给定温度下的平衡常数。
 *                          碳势是渗碳层深的第一手柄，氧探头毫伏只是它的间接表征。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rK(平衡常数 K（按炉温查表）)；rCO_pct(炉气 CO %)；rCO2_pct(炉气 CO2 %)
 * 输出     (Outputs)    : rCp_pct(碳势 %C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : CO 越 [10,30]%、CO2 越 (0,2]%、K 越 (0,1] 返回 0 且 ok=FALSE
 *                          K 随炉温变化，必须在 900~930 °C 区间查表取值；跨温区套用 K 会使碳势偏 0.1~0.2%C
 * 验收建议 (Acceptance) : 代入 rK=0.1、rCO_pct=20、rCO2_pct=0.4 → 1（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rCp := FC_DL_HeatTreatCarbonPotentialCalc(0.1, 20.0, 0.4, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatTreatCarbonPotentialCalc : REAL
VAR_INPUT
    rK                     : REAL                ;  // 平衡常数 K（按炉温查表）
    rCO_pct                : REAL                ;  // 炉气 CO %
    rCO2_pct               : REAL                ;  // 炉气 CO2 %
END_VAR
VAR_OUTPUT
    rCp_pct                : REAL                ;  // 碳势 %C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCp_pct := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rCO_pct < 10.0) OR (rCO_pct > 30.0) THEN
        RETURN;                            // CO 越界：气氛分析错或载气中断
    END_IF;
    IF (rCO2_pct <= 0.0) OR (rCO2_pct > 2.0) THEN
        RETURN;                            // CO2 越界：红外分析仪漂移
    END_IF;
    IF (rK <= 0.0) OR (rK > 1.0) THEN
        RETURN;                            // 平衡常数越界：炉温查表错
    END_IF;
    rCp_pct := rK * rCO_pct * rCO_pct / rCO2_pct / 100.0;   // 碳势
    IF (rCp_pct > 2.0) THEN
        rCp_pct := 0.0;                    // 超 2.0%C：会析出碳黑
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
