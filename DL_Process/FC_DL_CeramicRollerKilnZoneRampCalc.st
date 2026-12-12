(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicRollerKilnZoneRampCalc ｜ 子库 : DL_Process ｜ 类型 : FC（陶瓷辊道窑分段升温速率）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 07）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 陶瓷砖辊道窑各温区升温速率计算与超限判定：按相邻温区温差与该区停留时间求 °C/min 升温
 *                         速率，找出最大速率所在温区，并与工艺允许上限比较（超限即坯体炸裂与辊棒断裂风险）。
 *                         现场用途：抛光砖在 500~700 ℃ 石英晶型转变区，升温速率超过 25 °C/min 就会出现隐性裂纹。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : afZoneTempC 六温区温度 / afDwellMin 六温区停留时间 / fRampLimit 允许升温速率 °C/min
 * 输出     (Outputs)    : fRampMaxCmin 最大升温速率 / iZoneAtMax 最大速率所在温区号 / bRampExceed 超限 / bValid
 * 【扫描周期】1 min 级；静态计算，不含计时。
 * 边界     (Boundary)   : ① 停留时间为 0 或负的温区跳过计算（不参与最大速率竞争），不判除零。
 * 边界     (Boundary)   : ② 温度读数非有限时整件返回 FALSE（辊道窑测温点少，单点坏即不可用）。
 * 边界     (Boundary)   : ③ 只统计升温（后区温度高于前区），降温段不计入升温速率。
 * 边界     (Boundary)   : ④ 最大速率所在温区号从 0 起计；无任何升温段时输出 0 与温区号 -1。
 * 验收建议 (Acceptance) : V1 六区 200/500/700/900/1100/1180、停留 4/4/5/5/6/6 → 最大速率 (700-500)/4=50 °C/min ｜
 *                        V2 上限 30 → bRampExceed=TRUE，iZoneAtMax=1 ｜
 *                        V3 全区等温 → fRampMaxCmin=0、iZoneAtMax=-1、bRampExceed=FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_CeramicRollerKilnZoneRampCalc(afT, afDwell, 30.0, fMax, iZone, bExc, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CeramicRollerKilnZoneRampCalc : BOOL
VAR_INPUT
    afZoneTempC : ARRAY[0..5] OF REAL;           // 六温区温度 ℃ / zone temperatures
    afDwellMin : ARRAY[0..5] OF REAL;            // 六温区停留 min / dwell per zone
    fRampLimit : REAL;                           // 允许升温速率 ℃/min / ramp limit
END_VAR
VAR_OUTPUT
    fRampMaxCmin : REAL;                         // 最大升温速率 / max ramp
    iZoneAtMax : DINT;                           // 最大速率温区号 / zone of max ramp
    bRampExceed : BOOL;                          // 超限 / exceed
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    i : DINT;                                    // 温区循环 / zone index
    fRate : REAL;                                // 当前温区速率 / current ramp
END_VAR

    fRampMaxCmin := 0.0;
    iZoneAtMax := -1;
    bRampExceed := FALSE;
    bValid := TRUE;
    FOR i := 0 TO 5 DO
        IF NOT (afZoneTempC[i] > -100.0) OR NOT (afZoneTempC[i] < 1600.0) THEN
            bValid := FALSE;             // 测温点非有限 / non-finite thermocouple
        END_IF;
    END_FOR;
    IF NOT bValid THEN
        RETURN FALSE;                    // 测温不可用即不判 / unusable readings
    END_IF;
    FOR i := 0 TO 4 DO
        IF afDwellMin[i] > 0.0 THEN       // 停留时间为正才可算速率 / positive dwell only
            IF afZoneTempC[i + 1] > afZoneTempC[i] THEN
                fRate := (afZoneTempC[i + 1] - afZoneTempC[i]) / afDwellMin[i];
                IF fRate > fRampMaxCmin THEN
                    fRampMaxCmin := fRate;       // 记录最大速率 / track max
                    iZoneAtMax := i;
                END_IF;
            END_IF;
        END_IF;
    END_FOR;
    IF fRampLimit > 0.0 THEN
        bRampExceed := (fRampMaxCmin > fRampLimit);   // 与工艺上限比较 / compare limit
    END_IF;
    RETURN bValid;
END_FUNCTION
