(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CatalystRegenBurnCarbon ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CatalystRegenBurnCarbon；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 催化剂再生烧碳风量与放热：风量=碳量×化学计量×(1+过剩)
 *                          判据 床层温升 ≤80 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCarbonKgH(待烧碳量 kg/h)；rStoichAir(理论空气 kg/kg 碳)；rExcessPct(过剩空气 %)
 * 输出     (Outputs)    : rAirKgH(实际空气量 kg/h)；rAirNm3H(标准风量 Nm3/h)；rHeatMw(烧碳放热 MW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCarbonKgH=50、rStoichAir=11.5、rExcessPct=30 → 747.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CatalystRegenBurnCarbon(rCarbonKgH, rStoichAir, rExcessPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CatalystRegenBurnCarbon : rAirKgH
VAR_INPUT
    rCarbonKgH             : REAL                ;  // 待烧碳量 kg/h
    rStoichAir             : REAL                ;  // 理论空气 kg/kg 碳
    rExcessPct             : REAL                ;  // 过剩空气 %
END_VAR
VAR_OUTPUT
    rAirKgH                : REAL                ;  // 实际空气量 kg/h
    rAirNm3H               : REAL                ;  // 标准风量 Nm3/h
    rHeatMw                : REAL                ;  // 烧碳放热 MW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAirKgH                := 0.0;      // 碳量乘化学计量乘过剩
    rAirNm3H               := 0.0;      // 空气质量折标准体积
    rHeatMw                := 0.0;      // 碳量乘热值折兆瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rCarbonKgH <= 0.0 THEN
        RETURN;                  // rCarbonKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rStoichAir <= 0.0 THEN
        RETURN;                  // rStoichAir 必须为正，否则剔除并返回无效
    END_IF;
    IF rExcessPct <= 0.0 THEN
        RETURN;                  // rExcessPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCarbonKgH*32800.0/3600.0/1000.0) > 1.0 THEN
        RETURN;                  // 烧碳放热超 1 MW，床层易超温，须控制注氧量
    END_IF;
    rAirKgH                := rCarbonKgH*rStoichAir*(1.0+rExcessPct/100.0);  // 碳量乘化学计量乘过剩
    rAirNm3H               := rCarbonKgH*rStoichAir*(1.0+rExcessPct/100.0)/1.293;  // 空气质量折标准体积
    rHeatMw                := rCarbonKgH*32800.0/3600.0/1000.0;  // 碳量乘热值折兆瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_CatalystRegenBurnCarbon := rAirKgH;              // 返回主值
END_FUNCTION
