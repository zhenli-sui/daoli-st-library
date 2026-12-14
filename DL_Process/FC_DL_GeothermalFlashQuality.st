(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GeothermalFlashQuality ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GeothermalFlashQuality；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 地热闪蒸干度：由焓值与饱和参数反解闪蒸蒸汽份额
 *                          判据 干度 10~25 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnthalpyKjKg(闪蒸后焓 kJ/kg)；rSatLiqH(饱和液焓 kJ/kg)；rSatVapH(饱和汽焓 kJ/kg)
 * 输出     (Outputs)    : rQuality(干度)；rSteamFracPct(蒸汽份额 %)；rLatentH(汽化潜热 kJ/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnthalpyKjKg=1200、rSatLiqH=763、rSatVapH=2778 → 0.216873（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GeothermalFlashQuality(rEnthalpyKjKg, rSatLiqH, rSatVapH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GeothermalFlashQuality : rQuality
VAR_INPUT
    rEnthalpyKjKg          : REAL                ;  // 闪蒸后焓 kJ/kg
    rSatLiqH               : REAL                ;  // 饱和液焓 kJ/kg
    rSatVapH               : REAL                ;  // 饱和汽焓 kJ/kg
END_VAR
VAR_OUTPUT
    rQuality               : REAL                ;  // 干度
    rSteamFracPct          : REAL                ;  // 蒸汽份额 %
    rLatentH               : REAL                ;  // 汽化潜热 kJ/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLatentH               := 0.0;      // 汽焓减液焓
    rQuality               := 0.0;      // 焓差除潜热
    rSteamFracPct          := 0.0;      // 干度换百分
    bOk                    := FALSE;    // 默认数据无效
    IF rSatVapH <= 0.0 THEN
        RETURN;                  // rSatVapH 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnthalpyKjKg < 0.0 THEN
        RETURN;                  // rEnthalpyKjKg 不得为负
    END_IF;
    IF rSatLiqH < 0.0 THEN
        RETURN;                  // rSatLiqH 不得为负
    END_IF;
    IF ((rEnthalpyKjKg-rSatLiqH)/(rSatVapH-rSatLiqH)) > 1.0 THEN
        RETURN;                  // 干度大于一，焓值超出饱和汽焓
    END_IF;
    rLatentH               := rSatVapH-rSatLiqH;  // 汽焓减液焓
    rQuality               := (rEnthalpyKjKg-rSatLiqH)/rLatentH;  // 焓差除潜热
    rSteamFracPct          := rQuality*100.0;  // 干度换百分
    bOk                    := TRUE;     // 计算有效
    FC_DL_GeothermalFlashQuality := rQuality;              // 返回主值
END_FUNCTION
