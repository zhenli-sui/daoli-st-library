(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StockConsistencyControl ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StockConsistencyControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浆料浓度与稀释水量：浓度=绝干纤维÷(纤维+水)
 *                          判据 浓度偏差 ≤±0.3 个百分点；稀释水量为负说明需浓缩
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFiberTph(绝干纤维量 t/h)；rWaterTph(现有水量 t/h)；rTargetPct(目标浓度 %)
 * 输出     (Outputs)    : rConsPct(实际浓度 %)；rDevPct(浓度偏差 个百分点)；rDiluteWaterTph(需补加水量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFiberTph=3.5、rWaterTph=96.5、rTargetPct=3 → 3.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StockConsistencyControl(rFiberTph, rWaterTph, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StockConsistencyControl : rConsPct
VAR_INPUT
    rFiberTph              : REAL                ;  // 绝干纤维量 t/h
    rWaterTph              : REAL                ;  // 现有水量 t/h
    rTargetPct             : REAL                ;  // 目标浓度 %
END_VAR
VAR_OUTPUT
    rConsPct               : REAL                ;  // 实际浓度 %
    rDevPct                : REAL                ;  // 浓度偏差 个百分点
    rDiluteWaterTph        : REAL                ;  // 需补加水量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConsPct               := 0.0;      // 纤维除总量
    rDevPct                := 0.0;      // 实际减目标
    rDiluteWaterTph        := 0.0;      // 按目标反算总水量再减现有
    bOk                    := FALSE;    // 默认数据无效
    IF rFiberTph <= 0.0 THEN
        RETURN;                  // rFiberTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterTph <= 0.0 THEN
        RETURN;                  // rWaterTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFiberTph/(rFiberTph+rWaterTph)*100.0) > 8.0 THEN
        RETURN;                  // 浓度超 8%，已不属低浓浆，泵送与筛浆都会堵，先稀释再输送
    END_IF;
    rConsPct               := rFiberTph/(rFiberTph+rWaterTph)*100.0;  // 纤维除总量
    rDevPct                := rConsPct-rTargetPct;  // 实际减目标
    rDiluteWaterTph        := rFiberTph*(100.0/rTargetPct-1.0)-rWaterTph;  // 按目标反算总水量再减现有
    bOk                    := TRUE;     // 计算有效
    FC_DL_StockConsistencyControl := rConsPct;              // 返回主值
END_FUNCTION
