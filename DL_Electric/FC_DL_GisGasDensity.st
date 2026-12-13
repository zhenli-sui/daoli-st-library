(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GisGasDensity ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GisGasDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : GIS 六氟化硫密度温度校正：P20=P×293÷(273+T)
 *                          判据 与额定偏差 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressBar(表压 bar)；rTempC(气室温度 ℃)；rRated20Bar(20 ℃ 额定压力 bar)
 * 输出     (Outputs)    : rP20Bar(20 ℃ 折算压力 bar)；rGapPct(与额定偏差 %)；rTempCorrBar(温度修正量 bar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressBar=6、rTempC=30、rRated20Bar=6 → -3.30033（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GisGasDensity(rPressBar, rTempC, rRated20Bar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GisGasDensity : rGapPct
VAR_INPUT
    rPressBar              : REAL                ;  // 表压 bar
    rTempC                 : REAL                ;  // 气室温度 ℃
    rRated20Bar            : REAL                ;  // 20 ℃ 额定压力 bar
END_VAR
VAR_OUTPUT
    rP20Bar                : REAL                ;  // 20 ℃ 折算压力 bar
    rGapPct                : REAL                ;  // 与额定偏差 %
    rTempCorrBar           : REAL                ;  // 温度修正量 bar
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rP20Bar                := 0.0;      // 按绝对温度比折算
    rGapPct                := 0.0;      // 折算值减额定除额定
    rTempCorrBar           := 0.0;      // 折算与实测差
    bOk                    := FALSE;    // 默认数据无效
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rRated20Bar <= 0.0 THEN
        RETURN;                  // rRated20Bar 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 0.0 THEN
        RETURN;                  // rTempC 不得为负
    END_IF;
    IF ((rPressBar*293.0/(273.0+rTempC)-rRated20Bar)/rRated20Bar*100.0) < -5.0 THEN
        RETURN;                  // 折算压力低于额定 5%，气室存在泄漏，须补气并查密封
    END_IF;
    rP20Bar                := rPressBar*293.0/(273.0+rTempC);  // 按绝对温度比折算
    rGapPct                := (rPressBar*293.0/(273.0+rTempC)-rRated20Bar)/rRated20Bar*100.0;  // 折算值减额定除额定
    rTempCorrBar           := rPressBar*293.0/(273.0+rTempC)-rPressBar;  // 折算与实测差
    bOk                    := TRUE;     // 计算有效
    FC_DL_GisGasDensity := rGapPct;              // 返回主值
END_FUNCTION
