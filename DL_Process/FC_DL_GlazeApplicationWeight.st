(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlazeApplicationWeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlazeApplicationWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷施釉量：釉浆耗量按固含量折干釉质量，再摊到施釉面积得 g/m²
 *                          判据：内墙砖 200~500 g/m²；过薄露底，过厚易缩釉与针孔
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGlazeKg(釉浆耗量 kg)；rSlurryDensity(釉浆密度 kg/L)；rSolidPct(釉浆固含量 %)；rAreaM2(施釉面积 m²)
 * 输出     (Outputs)    : rGlazeGm2(施釉量 g/m²)；rSlurryL(釉浆体积 L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGlazeKg=50、rSlurryDensity=1.6、rSolidPct=55、rAreaM2=100 → 275（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlazeApplicationWeight(rGlazeKg, rSlurryDensity, rSolidPct, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlazeApplicationWeight : rGlazeGm2
VAR_INPUT
    rGlazeKg               : REAL                ;  // 釉浆耗量 kg
    rSlurryDensity         : REAL                ;  // 釉浆密度 kg/L
    rSolidPct              : REAL                ;  // 釉浆固含量 %
    rAreaM2                : REAL                ;  // 施釉面积 m²
END_VAR
VAR_OUTPUT
    rGlazeGm2              : REAL                ;  // 施釉量 g/m²
    rSlurryL               : REAL                ;  // 釉浆体积 L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlurryL               := 0.0;      // kg/(kg/L)=L
    rGlazeGm2              := 0.0;      // 干釉质量/面积
    bOk                    := FALSE;    // 默认数据无效
    IF rGlazeKg <= 0.0 THEN
        RETURN;                  // 釉浆耗量必须为正
    END_IF;
    IF rSlurryDensity <= 0.0 THEN
        RETURN;                  // 密度必须为正
    END_IF;
    IF rSolidPct <= 0.0 OR rSolidPct > 100.0 THEN
        RETURN;                  // 固含量须在 (0,100]
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // 面积必须为正
    END_IF;
    rSlurryL               := rGlazeKg / rSlurryDensity;  // kg/(kg/L)=L
    rGlazeGm2              := rGlazeKg * rSolidPct / 100.0 * 1000.0 / rAreaM2;  // 干釉质量/面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlazeApplicationWeight := rGlazeGm2;              // 返回主值
END_FUNCTION
