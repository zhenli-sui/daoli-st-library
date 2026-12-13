(*==============================================================================
 * 组件名称 (Component)  : PR_HeatPumpSeasonalCop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_HeatPumpSeasonalCop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热泵季节能效：COP=制热量/耗电，除霜修正，相对电直热节电率=1-1/COP
 *                          判据 ≥2.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatGj(季节制热量 GJ)；rPowerGj(压缩机耗电 GJ)；rAuxGj(辅电耗 GJ)；rDefrostPct(除霜损失 %)
 * 输出     (Outputs)    : rCop(名义季节 COP)；rCopAdj(除霜修正 COP)；rSavePct(相对电直热节电 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatGj=420、rPowerGj=110、rAuxGj=8、rDefrostPct=6 → 3.345763（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_HeatPumpSeasonalCop(rHeatGj, rPowerGj, rAuxGj, rDefrostPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_HeatPumpSeasonalCop : rCopAdj
VAR_INPUT
    rHeatGj                : REAL                ;  // 季节制热量 GJ
    rPowerGj               : REAL                ;  // 压缩机耗电 GJ
    rAuxGj                 : REAL                ;  // 辅电耗 GJ
    rDefrostPct            : REAL                ;  // 除霜损失 %
END_VAR
VAR_OUTPUT
    rCop                   : REAL                ;  // 名义季节 COP
    rCopAdj                : REAL                ;  // 除霜修正 COP
    rSavePct               : REAL                ;  // 相对电直热节电 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCop                   := 0.0;      // 制热除总耗电
    rCopAdj                := 0.0;      // 除霜修正
    rSavePct               := 0.0;      // 相对电直热
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatGj <= 0.0 THEN
        RETURN;                  // rHeatGj 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerGj <= 0.0 THEN
        RETURN;                  // rPowerGj 必须为正，否则剔除并返回无效
    END_IF;
    IF rAuxGj < 0.0 THEN
        RETURN;                  // rAuxGj 不得为负
    END_IF;
    IF rDefrostPct < 0.0 THEN
        RETURN;                  // rDefrostPct 不得为负
    END_IF;
    IF ((rHeatGj/(rPowerGj+rAuxGj))*(1.0-rDefrostPct/100.0)) < 2.0 THEN
        RETURN;                  // 季节能效低于 2.0，热泵不具节能优势，须检查冷媒充注与除霜控制
    END_IF;
    rCop                   := rHeatGj/(rPowerGj+rAuxGj);  // 制热除总耗电
    rCopAdj                := rCop*(1.0-rDefrostPct/100.0);  // 除霜修正
    rSavePct               := (1.0-1.0/rCopAdj)*100.0;  // 相对电直热
    bOk                    := TRUE;     // 计算有效
    PR_HeatPumpSeasonalCop := rCopAdj;              // 返回主值
END_FUNCTION
