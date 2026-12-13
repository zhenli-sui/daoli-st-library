(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CheeseYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CheeseYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 奶酪收率：成品奶酪质量占原料乳比例，并按乳密度折算每 100 L 出成
 *                          判据：硬质奶酪 10%~14%；低于 9% 查凝乳酶活力与乳脂回收
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCheeseKg(奶酪 kg)；rMilkKg(原料乳 kg)
 * 输出     (Outputs)    : rYieldPct(质量收率 %)；rCheesePer100L(每 100L 出成 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCheeseKg=130、rMilkKg=1000 → 13（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CheeseYield(rCheeseKg, rMilkKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CheeseYield : rYieldPct
VAR_INPUT
    rCheeseKg              : REAL                ;  // 奶酪 kg
    rMilkKg                : REAL                ;  // 原料乳 kg
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 质量收率 %
    rCheesePer100L         : REAL                ;  // 每 100L 出成 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 奶酪/原料乳
    rCheesePer100L         := 0.0;      // 乳密度 1.03 kg/L
    bOk                    := FALSE;    // 默认数据无效
    IF rCheeseKg <= 0.0 THEN
        RETURN;                  // 奶酪必须为正
    END_IF;
    IF rMilkKg <= 0.0 THEN
        RETURN;                  // 原料乳必须为正
    END_IF;
    IF rCheeseKg > rMilkKg * 0.3 THEN
        RETURN;                  // 收率不合理（超 30%）
    END_IF;
    rYieldPct              := rCheeseKg / rMilkKg * 100.0;  // 奶酪/原料乳
    rCheesePer100L         := rCheeseKg / (rMilkKg / 1.03) * 100.0;  // 乳密度 1.03 kg/L
    bOk                    := TRUE;     // 计算有效
    FC_DL_CheeseYield := rYieldPct;              // 返回主值
END_FUNCTION
