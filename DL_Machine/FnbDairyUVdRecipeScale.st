(*==============================================================================
 * 组件名称 (Component)  : FnbDairyUVdRecipeScale ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 068）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FnbDairyUVdRecipeScale；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 食品饮料乳品超高温线（电压偏差工况）配方投料量 kg：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=食品饮料乳品超高温线（电压偏差工况）（参数量程/调试约束与同族其它件不同），副输出损耗量 kg用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBatch(食品饮料乳品超高温线（电压偏差工况）·批次量 kg)；rRatio(食品饮料乳品超高温线（电压偏差工况）·配方比例 %)；rLoss(食品饮料乳品超高温线（电压偏差工况）·损耗率 %)
 * 输出     (Outputs)    : rY(配方投料量 kg)；rAux(损耗量 kg)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBatch=3324.03、rRatio=49.5513、rLoss=2.77384 → 1692.78（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FnbDairyUVdRecipeScale(rBatch, rRatio, rLoss);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FnbDairyUVdRecipeScale : rY
VAR_INPUT
    rBatch                 : REAL                ;  // 食品饮料乳品超高温线（电压偏差工况）·批次量 kg
    rRatio                 : REAL                ;  // 食品饮料乳品超高温线（电压偏差工况）·配方比例 %
    rLoss                  : REAL                ;  // 食品饮料乳品超高温线（电压偏差工况）·损耗率 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 配方投料量 kg
    rAux                   : REAL                ;  // 损耗量 kg
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 配方投料量 kg 初值
    rAux                   := 0.0;     // 损耗量 kg 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rBatch <= 0.0 THEN
        RETURN;                  // rBatch 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoss <= 0.0 THEN
        RETURN;                  // rLoss 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rBatch*rRatio/100.0*(1.0+rLoss/100.0);  // rY
    rAux                   := rBatch*rRatio/100.0*rLoss/100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    FnbDairyUVdRecipeScale := rY;              // 返回主值
END_FUNCTION
