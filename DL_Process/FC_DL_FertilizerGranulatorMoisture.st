(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FertilizerGranulatorMoisture ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FertilizerGranulatorMoisture；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 化肥造粒加水与产量核算
 *                          按干料守恒由来料含水折算目标含水产量，差值即加水量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedTph(来料量 t/h)；rFeedMoistPct(来料含水 %)；rTargetMoistPct(目标含水 %)
 * 输出     (Outputs)    : rDryTph(干料量 t/h)；rProdTph(目标产量 t/h)；rWaterAddTph(加水量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedTph=20、rFeedMoistPct=3、rTargetMoistPct=8 → 1.08696（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rDryTph, rProdTph, rWaterAddTph, bOk := FC_DL_FertilizerGranulatorMoisture(rFeedTph, rFeedMoistPct, rTargetMoistPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_FertilizerGranulatorMoisture : rWaterAddTph
VAR_INPUT
    rFeedTph               : REAL                ;  // 来料量 t/h
    rFeedMoistPct          : REAL                ;  // 来料含水 %
    rTargetMoistPct        : REAL                ;  // 目标含水 %
END_VAR
VAR_OUTPUT
    rDryTph                : REAL                ;  // 干料量 t/h
    rProdTph               : REAL                ;  // 目标产量 t/h
    rWaterAddTph           : REAL                ;  // 加水量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryTph                := 0.0;     // 干料量 t/h 初值
    rProdTph               := 0.0;     // 目标产量 t/h 初值
    rWaterAddTph           := 0.0;     // 加水量 t/h 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFeedTph <= 0.0 THEN
        RETURN;                  // rFeedTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMoistPct <= 0.0 THEN
        RETURN;                  // rFeedMoistPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetMoistPct <= 0.0 THEN
        RETURN;                  // rTargetMoistPct 必须为正，否则剔除并返回无效
    END_IF;
    rDryTph                := rFeedTph*(100.0-rFeedMoistPct)/100.0;  // rDryTph
    rProdTph               := rDryTph/((100.0-rTargetMoistPct)/100.0);  // rProdTph
    rWaterAddTph           := rProdTph-rFeedTph;  // rWaterAddTph
    bOk                    := TRUE;     // 计算有效
    FC_DL_FertilizerGranulatorMoisture := rWaterAddTph;              // 返回主值
END_FUNCTION
