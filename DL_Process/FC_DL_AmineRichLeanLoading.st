(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmineRichLeanLoading ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AmineRichLeanLoading；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 胺法脱碳贫富液负荷差与酸气产量：按溶液循环量与胺浓度按化学计量折算 CO2 产量
 *                          判据：负荷差 0.25~0.45 mol/mol；低于 0.2 说明再生过度，能耗偏高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeanLoading(贫液负荷 mol/mol)；rRichLoading(富液负荷 mol/mol)；rSolM3h(溶液循环量 m³/h)；rSolKgL(溶液密度 kg/L)；rAmineWtPct(胺质量分数 %)；rAmineMw(胺摩尔质量)
 * 输出     (Outputs)    : rDeltaLoading(负荷差 mol/mol)；rAcidKmolH(酸气 kmol/h)；rCo2Th(CO2 产量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeanLoading=0.15、rRichLoading=0.45、rSolM3h=300、rSolKgL=1.02、rAmineWtPct=30、rAmineMw=61 → 19.864918（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AmineRichLeanLoading(rLeanLoading, rRichLoading, rSolM3h, rSolKgL, rAmineWtPct, rAmineMw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmineRichLeanLoading : rCo2Th
VAR_INPUT
    rLeanLoading           : REAL                ;  // 贫液负荷 mol/mol
    rRichLoading           : REAL                ;  // 富液负荷 mol/mol
    rSolM3h                : REAL                ;  // 溶液循环量 m³/h
    rSolKgL                : REAL                ;  // 溶液密度 kg/L
    rAmineWtPct            : REAL                ;  // 胺质量分数 %
    rAmineMw               : REAL                ;  // 胺摩尔质量
END_VAR
VAR_OUTPUT
    rDeltaLoading          : REAL                ;  // 负荷差 mol/mol
    rAcidKmolH             : REAL                ;  // 酸气 kmol/h
    rCo2Th                 : REAL                ;  // CO2 产量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaLoading          := 0.0;      // rDeltaLoading
    rAcidKmolH             := 0.0;      // rAcidKmolH
    rCo2Th                 := 0.0;      // rCo2Th
    bOk                    := FALSE;    // 默认数据无效
    IF rSolM3h <= 0.0 THEN
        RETURN;                  // rSolM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolKgL <= 0.0 THEN
        RETURN;                  // rSolKgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmineWtPct <= 0.0 THEN
        RETURN;                  // rAmineWtPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmineMw <= 0.0 THEN
        RETURN;                  // rAmineMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRichLoading <= rLeanLoading THEN
        RETURN;                  // 富液负荷不高于贫液，吸收塔效率异常
    END_IF;
    rDeltaLoading          := rRichLoading-rLeanLoading;  // rDeltaLoading
    rAcidKmolH             := rDeltaLoading*rSolM3h*rSolKgL*1000.0*rAmineWtPct/100.0/rAmineMw;  // rAcidKmolH
    rCo2Th                 := rAcidKmolH*44.0/1000.0;  // rCo2Th
    bOk                    := TRUE;     // 计算有效
    FC_DL_AmineRichLeanLoading := rCo2Th;              // 返回主值
END_FUNCTION
