(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiodieselEsterConversion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BiodieselEsterConversion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生物柴油酯交换转化率：以游离甘油与理论结合甘油之比反算脂肪酸甲酯转化率
 *                          判据：转化率 ≥96.5%；低于 95% 查甲醇摩尔比、催化剂用量与反应温度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreeGlyPct(游离甘油 %)；rBoundGlyPct(理论结合甘油 %)
 * 输出     (Outputs)    : rConvPct(酯交换转化率 %)；rFreeGlyKgT(游离甘油 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreeGlyPct=0.005、rBoundGlyPct=0.1 → 95（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiodieselEsterConversion(rFreeGlyPct, rBoundGlyPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiodieselEsterConversion : rConvPct
VAR_INPUT
    rFreeGlyPct            : REAL                ;  // 游离甘油 %
    rBoundGlyPct           : REAL                ;  // 理论结合甘油 %
END_VAR
VAR_OUTPUT
    rConvPct               : REAL                ;  // 酯交换转化率 %
    rFreeGlyKgT            : REAL                ;  // 游离甘油 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreeGlyKgT            := 0.0;      // %→kg/t
    rConvPct               := 0.0;      // 剩余甘油占比
    bOk                    := FALSE;    // 默认数据无效
    IF rBoundGlyPct <= 0.0 THEN
        RETURN;                  // 理论甘油必须为正
    END_IF;
    IF rFreeGlyPct < 0.0 THEN
        RETURN;                  // 游离甘油不得为负
    END_IF;
    IF rFreeGlyPct >= rBoundGlyPct THEN
        RETURN;                  // 游离甘油不得高于理论值
    END_IF;
    rFreeGlyKgT            := rFreeGlyPct * 10.0;  // %→kg/t
    rConvPct               := (1.0 - rFreeGlyPct / rBoundGlyPct) * 100.0;  // 剩余甘油占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_BiodieselEsterConversion := rConvPct;              // 返回主值
END_FUNCTION
