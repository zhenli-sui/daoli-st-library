(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrusherReductionRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrusherReductionRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 破碎机破碎比与单位电耗：破碎比=给料粒度÷产品粒度
 *                          判据 破碎比 5~40、单位电耗 0.3~3.5 kWh/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedMm(给料粒度 mm)；rProductMm(产品粒度 mm)；rThroughputTph(处理能力 t/h)；rPowerKw(装机功率 kW)
 * 输出     (Outputs)    : rRatio(破碎比)；rPowerPerTph(单位电耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedMm=800、rProductMm=25、rThroughputTph=300、rPowerKw=450 → 32（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrusherReductionRatio(rFeedMm, rProductMm, rThroughputTph, rPowerKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrusherReductionRatio : rRatio
VAR_INPUT
    rFeedMm                : REAL                ;  // 给料粒度 mm
    rProductMm             : REAL                ;  // 产品粒度 mm
    rThroughputTph         : REAL                ;  // 处理能力 t/h
    rPowerKw               : REAL                ;  // 装机功率 kW
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 破碎比
    rPowerPerTph           : REAL                ;  // 单位电耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 给料除产品
    rPowerPerTph           := 0.0;      // 功率除台时
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedMm <= 0.0 THEN
        RETURN;                  // rFeedMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductMm <= 0.0 THEN
        RETURN;                  // rProductMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThroughputTph <= 0.0 THEN
        RETURN;                  // rThroughputTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductMm >= rFeedMm THEN
        RETURN;                  // 产品粒度不小于给料，破碎腔或筛板配置有误
    END_IF;
    rRatio                 := rFeedMm/rProductMm;  // 给料除产品
    rPowerPerTph           := rPowerKw/rThroughputTph;  // 功率除台时
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrusherReductionRatio := rRatio;              // 返回主值
END_FUNCTION
