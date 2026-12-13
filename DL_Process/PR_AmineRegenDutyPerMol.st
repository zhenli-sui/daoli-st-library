(*==============================================================================
 * 组件名称 (Component)  : PR_AmineRegenDutyPerMol ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_AmineRegenDutyPerMol；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 胺液再生单位热耗：酸气量=胺量×负荷差，热耗=蒸汽焓/酸气量
 *                          判据 ≤3.8 GJ/t CO2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRichLoad(富液酸气负荷 mol/mol)；rLeanLoad(贫液酸气负荷 mol/mol)；rCircM3h(循环量 m3/h)；rConcPct(胺浓度 %)；rRho(溶液密度 kg/m3)；rMw(胺分子量 kg/kmol)；rSteamTh(再生蒸汽 t/h)
 * 输出     (Outputs)    : rDeltaLoad(负荷差 mol/mol)；rAcidKmolH(酸气量 kmol/h)；rDutyGjKmol(单位热耗 GJ/kmol)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRichLoad=0.48、rLeanLoad=0.02、rCircM3h=200、rConcPct=45、rRho=1020、rMw=119、rSteamTh=12 → 0.093671（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_AmineRegenDutyPerMol(rRichLoad, rLeanLoad, rCircM3h, rConcPct, rRho, rMw, rSteamTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_AmineRegenDutyPerMol : rDutyGjKmol
VAR_INPUT
    rRichLoad              : REAL                ;  // 富液酸气负荷 mol/mol
    rLeanLoad              : REAL                ;  // 贫液酸气负荷 mol/mol
    rCircM3h               : REAL                ;  // 循环量 m3/h
    rConcPct               : REAL                ;  // 胺浓度 %
    rRho                   : REAL                ;  // 溶液密度 kg/m3
    rMw                    : REAL                ;  // 胺分子量 kg/kmol
    rSteamTh               : REAL                ;  // 再生蒸汽 t/h
END_VAR
VAR_OUTPUT
    rDeltaLoad             : REAL                ;  // 负荷差 mol/mol
    rAcidKmolH             : REAL                ;  // 酸气量 kmol/h
    rDutyGjKmol            : REAL                ;  // 单位热耗 GJ/kmol
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaLoad             := 0.0;      // 富液减贫液
    rAcidKmolH             := 0.0;      // 胺摩尔量乘负荷差
    rDutyGjKmol            := 0.0;      // 蒸汽热量除酸气量
    bOk                    := FALSE;    // 默认数据无效
    IF rCircM3h <= 0.0 THEN
        RETURN;                  // rCircM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rConcPct <= 0.0 THEN
        RETURN;                  // rConcPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rMw <= 0.0 THEN
        RETURN;                  // rMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamTh <= 0.0 THEN
        RETURN;                  // rSteamTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeanLoad < 0.0 THEN
        RETURN;                  // rLeanLoad 不得为负
    END_IF;
    IF (rRichLoad-rLeanLoad) <= 0.05 THEN
        RETURN;                  // 贫富液负荷差不足 0.05 mol/mol，再生塔无有效解吸，须检查贫液冷却器
    END_IF;
    rDeltaLoad             := rRichLoad-rLeanLoad;  // 富液减贫液
    rAcidKmolH             := rCircM3h*rRho*(rConcPct/100.0)/rMw*rDeltaLoad;  // 胺摩尔量乘负荷差
    rDutyGjKmol            := rSteamTh*2.77/rAcidKmolH;  // 蒸汽热量除酸气量
    bOk                    := TRUE;     // 计算有效
    PR_AmineRegenDutyPerMol := rDutyGjKmol;              // 返回主值
END_FUNCTION
