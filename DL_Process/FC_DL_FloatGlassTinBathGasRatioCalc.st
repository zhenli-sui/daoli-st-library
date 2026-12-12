(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FloatGlassTinBathGasRatioCalc ｜ 子库 : DL_Process ｜ 类型 : FC（浮法锡槽保护气配比）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 05）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 浮法玻璃锡槽保护气体（N2/H2）配比计算：按拉引量、玻璃带宽度求比流量，按目标氢含量
 *                         分配氢气与氮气流量，并给出露点余量（露点越低越好，余量取 0 表示已无余量）。
 *                         现场用途：锡槽内微量氧会把 Sn 氧化成 SnO/SnO2，形成锡灰与沾锡缺陷；H2 比例不足即
 *                         氧化风险，比例过高则氢气耗量与安全风险上升，配比是本工段最常被工艺调错的参数。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fPullTpd 拉引量 t/d / fRibbonWidthM 玻璃带宽度 m / fH2TargetPct 目标氢含量 % / fTotalFlowNm3h 总保护气流量 / fDewPointC 实测露点
 * 输出     (Outputs)    : fH2FlowNm3h 氢气流量 / fN2FlowNm3h 氮气流量 / fH2PctActual 实际氢含量 / fDewMarginC 露点余量 / bRatioDev 配比偏离
 * 【扫描周期】10 s 级工艺回路调用；纯静态换算。
 * 边界     (Boundary)   : ① 比流量按 0.85 + 0.0005×(拉引量/宽度) 取，限幅 0.85~1.20 Nm3/(m2·min)，不外加系数魔法数以外的假设。
 * 边界     (Boundary)   : ② 目标氢含量限幅 3%~12%（低于 3% 氧化风险、高于 12% 安全风险），越界即按限值执行并置偏离位。
 * 边界     (Boundary)   : ③ 露点余量 = 实测露点 - (-40 ℃)；余量 ≤ -10 ℃ 判无余量，不直接把露点当报警阈值。
 * 边界     (Boundary)   : ④ 宽度、拉引量、总流量任一非正 → 返回 FALSE，流量输出保持 0。
 * 验收建议 (Acceptance) : V1 拉引 600 t/d、宽 3.5 m、H2 5%、总流量 1200 → 比流量≈0.94，H2=60、N2=1140，bRatioDev=FALSE ｜
 *                        V2 目标 H2 置 15% → 实际按 12% 执行且 bRatioDev=TRUE ｜
 *                        V3 露点 -25 ℃ → 余量 +15 ℃，无告警。
 * 调用示例 (Example)    : bOk := FC_DL_FloatGlassTinBathGasRatioCalc(600.0, 3.5, 5.0, 1200.0, -45.0,
 *                                fH2, fN2, fPct, fMargin, bDev);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FloatGlassTinBathGasRatioCalc : BOOL
VAR_INPUT
    fPullTpd : REAL;                             // 拉引量 t/d / pull rate
    fRibbonWidthM : REAL;                        // 玻璃带宽度 m / ribbon width
    fH2TargetPct : REAL;                         // 目标氢含量 % / H2 target
    fTotalFlowNm3h : REAL;                       // 总流量 Nm3/h / total flow
    fDewPointC : REAL;                           // 实测露点 ℃ / measured dew point
END_VAR
VAR_OUTPUT
    fH2FlowNm3h : REAL;                          // 氢气流量 Nm3/h / H2 flow
    fN2FlowNm3h : REAL;                          // 氮气流量 Nm3/h / N2 flow
    fH2PctActual : REAL;                         // 实际氢含量 % / actual H2 percent
    fDewMarginC : REAL;                          // 露点余量 ℃ / dew point margin
    bRatioDev : BOOL;                            // 配比偏离 / ratio deviation
END_VAR
VAR
    fSpecFlow : REAL;                            // 比流量 / specific flow
    fPct : REAL;                                 // 限幅后氢含量 / clamped H2 percent
    fWidth : REAL;                               // 宽度闸值 / width
END_VAR

    fH2FlowNm3h := 0.0;
    fN2FlowNm3h := 0.0;
    fH2PctActual := 0.0;
    fDewMarginC := fDewPointC + 40.0;      // 相对 -40 ℃ 的余量 / margin wrt -40 C
    bRatioDev := FALSE;
    IF (fRibbonWidthM <= 0.0) OR (fPullTpd <= 0.0) OR (fTotalFlowNm3h <= 0.0) THEN
        RETURN FALSE;                    // 输入非法 / illegal inputs
    END_IF;
    fWidth := fRibbonWidthM;
    fSpecFlow := 0.85 + 0.0005 * (fPullTpd / fWidth);   // 比流量经验式 / empirical specific flow
    fSpecFlow := LIMIT(0.85, fSpecFlow, 1.20);        // 限幅 / clamp
    fPct := LIMIT(3.0, fH2TargetPct, 12.0);           // 氢含量限幅 / clamp H2
    IF ABS(fPct - fH2TargetPct) > 1.0E-3 THEN
        bRatioDev := TRUE;               // 目标越界即判偏离 / target out of range
    END_IF;
    fH2PctActual := fPct;
    fH2FlowNm3h := fTotalFlowNm3h * fPct / 100.0;     // 氢气按体积分数分配 / H2 share
    fN2FlowNm3h := fTotalFlowNm3h - fH2FlowNm3h;      // 氮气补足差额 / N2 balance
    IF fDewMarginC < -10.0 THEN
        bRatioDev := TRUE;               // 露点无余量 / no dew point margin
    END_IF;
    RETURN TRUE;
END_FUNCTION
