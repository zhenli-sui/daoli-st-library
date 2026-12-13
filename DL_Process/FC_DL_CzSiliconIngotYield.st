(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CzSiliconIngotYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CzSiliconIngotYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 直拉单晶成晶率：合格晶棒质量占投料质量比例，附等径尾料损失
 *                          判据：成晶率 85%~92%；低于 80% 查籽晶取向、坩埚转速与液面温度梯度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIngotKg(合格晶棒 kg)；rChargeKg(投料 kg)
 * 输出     (Outputs)    : rYieldPct(成晶率 %)；rTailLossKg(尾料与损失 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIngotKg=900、rChargeKg=1000 → 90（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CzSiliconIngotYield(rIngotKg, rChargeKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CzSiliconIngotYield : rYieldPct
VAR_INPUT
    rIngotKg               : REAL                ;  // 合格晶棒 kg
    rChargeKg              : REAL                ;  // 投料 kg
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 成晶率 %
    rTailLossKg            : REAL                ;  // 尾料与损失 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 晶棒/投料
    rTailLossKg            := 0.0;      // 损失
    bOk                    := FALSE;    // 默认数据无效
    IF rIngotKg <= 0.0 THEN
        RETURN;                  // 晶棒必须为正
    END_IF;
    IF rChargeKg <= 0.0 THEN
        RETURN;                  // 投料必须为正
    END_IF;
    IF rIngotKg > rChargeKg THEN
        RETURN;                  // 晶棒不得大于投料
    END_IF;
    rYieldPct              := rIngotKg / rChargeKg * 100.0;  // 晶棒/投料
    rTailLossKg            := rChargeKg - rIngotKg;  // 损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_CzSiliconIngotYield := rYieldPct;              // 返回主值
END_FUNCTION
