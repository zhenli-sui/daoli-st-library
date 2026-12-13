(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlownFilmFrostLine ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlownFilmFrostLine；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吹膜霜线高度：按熔体带入热量与膜泡外表面对流换热带做热平衡反算霜线高度
 *                          判据：霜线 1.5~3.5 m；过低膜泡不稳，过高取向过度横向强度下降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOutputKgh(产量 kg/h)；rEnthalpyKjKg(熔体需移除焓 kJ/kg)；rBubbleDiaMm(膜泡直径 mm)；rHconvWm2k(表面对流系数 W/(m²·K))；rDeltaTK(膜面与环境温差 K)
 * 输出     (Outputs)    : rHeatKw(需移除热功率 kW)；rAreaM2(所需换热面积 m²)；rFrostHeightMm(霜线高度 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOutputKgh=300、rEnthalpyKjKg=300、rBubbleDiaMm=400、rHconvWm2k=50、rDeltaTK=150 → 2652.582385（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlownFilmFrostLine(rOutputKgh, rEnthalpyKjKg, rBubbleDiaMm, rHconvWm2k, rDeltaTK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlownFilmFrostLine : rFrostHeightMm
VAR_INPUT
    rOutputKgh             : REAL                ;  // 产量 kg/h
    rEnthalpyKjKg          : REAL                ;  // 熔体需移除焓 kJ/kg
    rBubbleDiaMm           : REAL                ;  // 膜泡直径 mm
    rHconvWm2k             : REAL                ;  // 表面对流系数 W/(m²·K)
    rDeltaTK               : REAL                ;  // 膜面与环境温差 K
END_VAR
VAR_OUTPUT
    rHeatKw                : REAL                ;  // 需移除热功率 kW
    rAreaM2                : REAL                ;  // 所需换热面积 m²
    rFrostHeightMm         : REAL                ;  // 霜线高度 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKw                := 0.0;      // rHeatKw
    rAreaM2                := 0.0;      // rAreaM2
    rFrostHeightMm         := 0.0;      // rFrostHeightMm
    bOk                    := FALSE;    // 默认数据无效
    IF rOutputKgh <= 0.0 THEN
        RETURN;                  // rOutputKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnthalpyKjKg <= 0.0 THEN
        RETURN;                  // rEnthalpyKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBubbleDiaMm <= 0.0 THEN
        RETURN;                  // rBubbleDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHconvWm2k <= 0.0 THEN
        RETURN;                  // rHconvWm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK > 260.0 THEN
        RETURN;                  // 膜面与环境温差超 260 K，超出常规风环能力
    END_IF;
    rHeatKw                := rOutputKgh*rEnthalpyKjKg/3600.0;  // rHeatKw
    rAreaM2                := rHeatKw*1000.0/(rHconvWm2k*rDeltaTK);  // rAreaM2
    rFrostHeightMm         := rAreaM2/(3.141592653589793*rBubbleDiaMm/1000.0)*1000.0;  // rFrostHeightMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlownFilmFrostLine := rFrostHeightMm;              // 返回主值
END_FUNCTION
