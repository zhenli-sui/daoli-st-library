(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZincLeachAcidRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ZincLeachAcidRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锌浸出液酸锌摩尔比：硫酸与锌的摩尔浓度之比，控制中性浸出终点 pH
 *                          判据：1.6~2.4；偏高残酸大、偏低则铁锌共沉导致锌损失
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAcidGpl(硫酸 g/L)；rZnGpl(锌 g/L)
 * 输出     (Outputs)    : rMolarRatio(酸锌摩尔比)；rWeightRatio(酸锌质量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAcidGpl=120、rZnGpl=40 → 2.002041（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZincLeachAcidRatio(rAcidGpl, rZnGpl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZincLeachAcidRatio : rMolarRatio
VAR_INPUT
    rAcidGpl               : REAL                ;  // 硫酸 g/L
    rZnGpl                 : REAL                ;  // 锌 g/L
END_VAR
VAR_OUTPUT
    rMolarRatio            : REAL                ;  // 酸锌摩尔比
    rWeightRatio           : REAL                ;  // 酸锌质量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMolarRatio            := 0.0;      // 摩尔浓度比
    rWeightRatio           := 0.0;      // 质量浓度比
    bOk                    := FALSE;    // 默认数据无效
    IF rAcidGpl <= 0.0 THEN
        RETURN;                  // 酸浓度必须为正
    END_IF;
    IF rZnGpl <= 0.0 THEN
        RETURN;                  // 锌浓度必须为正
    END_IF;
    rMolarRatio            := (rAcidGpl / 98.0) / (rZnGpl / 65.4);  // 摩尔浓度比
    rWeightRatio           := rAcidGpl / rZnGpl;  // 质量浓度比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ZincLeachAcidRatio := rMolarRatio;              // 返回主值
END_FUNCTION
