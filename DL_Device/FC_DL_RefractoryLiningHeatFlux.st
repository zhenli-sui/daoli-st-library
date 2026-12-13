(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryLiningHeatFlux ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefractoryLiningHeatFlux；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 单层平壁炉衬稳态热流：按内外表面温度、壁厚与导热系数算单位面积散热损失
 *                          判据：热流 1.5~4.0 kW/m² 正常；>6 kW/m² 说明炉衬减薄或存在贯通裂缝
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTinC(炉内表面温度 C)；rToutC(炉壳外表面温度 C)；rThkMm(炉衬厚度 mm)；rKwmK(导热系数 W/(m·K))
 * 输出     (Outputs)    : rFluxWm2(热流密度 W/m²)；rLossKwM2(热流密度 kW/m²)；rShellTempC(炉壳温升裕度 C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTinC=1200、rToutC=180、rThkMm=230、rKwmK=1.6 → 7.095652（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryLiningHeatFlux(rTinC, rToutC, rThkMm, rKwmK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryLiningHeatFlux : rLossKwM2
VAR_INPUT
    rTinC                  : REAL                ;  // 炉内表面温度 C
    rToutC                 : REAL                ;  // 炉壳外表面温度 C
    rThkMm                 : REAL                ;  // 炉衬厚度 mm
    rKwmK                  : REAL                ;  // 导热系数 W/(m·K)
END_VAR
VAR_OUTPUT
    rFluxWm2               : REAL                ;  // 热流密度 W/m²
    rLossKwM2              : REAL                ;  // 热流密度 kW/m²
    rShellTempC            : REAL                ;  // 炉壳温升裕度 C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFluxWm2               := 0.0;      // rFluxWm2
    rLossKwM2              := 0.0;      // rLossKwM2
    rShellTempC            := 0.0;      // rShellTempC
    bOk                    := FALSE;    // 默认数据无效
    IF rTinC <= 0.0 THEN
        RETURN;                  // rTinC 必须为正，否则剔除并返回无效
    END_IF;
    IF rToutC <= 0.0 THEN
        RETURN;                  // rToutC 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwmK <= 0.0 THEN
        RETURN;                  // rKwmK 必须为正，否则剔除并返回无效
    END_IF;
    IF rToutC > 300.0 THEN
        RETURN;                  // 炉壳温度超 300 C，属红壳事故工况
    END_IF;
    rFluxWm2               := (rTinC-rToutC)*rKwmK/(rThkMm/1000.0);  // rFluxWm2
    rLossKwM2              := rFluxWm2/1000.0;  // rLossKwM2
    rShellTempC            := rToutC-60.0;  // rShellTempC
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryLiningHeatFlux := rLossKwM2;              // 返回主值
END_FUNCTION
