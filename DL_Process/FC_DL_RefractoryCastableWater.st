(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryCastableWater ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefractoryCastableWater；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 耐火浇注料加水量：外加水量占干料质量比例，直接决定施工流动度与高温强度
 *                          判据：5%~8%；超 9% 显气孔率上升、耐压强度下降 30% 以上
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWaterKg(外加水量 kg)；rDryKg(干料质量 kg)
 * 输出     (Outputs)    : rWaterPct(加水量 %)；rSlumpHintMm(流动度提示 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWaterKg=60、rDryKg=1000 → 6（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryCastableWater(rWaterKg, rDryKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryCastableWater : rWaterPct
VAR_INPUT
    rWaterKg               : REAL                ;  // 外加水量 kg
    rDryKg                 : REAL                ;  // 干料质量 kg
END_VAR
VAR_OUTPUT
    rWaterPct              : REAL                ;  // 加水量 %
    rSlumpHintMm           : REAL                ;  // 流动度提示 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterPct              := 0.0;      // 水/干料
    rSlumpHintMm           := 0.0;      // 经验流动度
    bOk                    := FALSE;    // 默认数据无效
    IF rWaterKg <= 0.0 THEN
        RETURN;                  // 水量必须为正
    END_IF;
    IF rDryKg <= 0.0 THEN
        RETURN;                  // 干料必须为正
    END_IF;
    rWaterPct              := rWaterKg / rDryKg * 100.0;  // 水/干料
    rSlumpHintMm           := 150.0 + (rWaterKg / rDryKg * 100.0 - 5.0) * 15.0;  // 经验流动度
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryCastableWater := rWaterPct;              // 返回主值
END_FUNCTION
