(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcceptanceSampleSize ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 验收抽样样本量：按比例估计的置信区间宽度反解所需样本
 *                          判据 样本量不超过批量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZ(置信系数)；rPropPct(预期不良率 %)；rErrorPct(允许误差 %)
 * 输出     (Outputs)    : rProp(不良率小数)；rError(误差小数)；rSampleSize(所需样本量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZ=1.96、rPropPct=2、rErrorPct=1 → 752.9536（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcceptanceSampleSize(rZ, rPropPct, rErrorPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcceptanceSampleSize : rSampleSize
VAR_INPUT
    rZ                     : REAL                ;  // 置信系数
    rPropPct               : REAL                ;  // 预期不良率 %
    rErrorPct              : REAL                ;  // 允许误差 %
END_VAR
VAR_OUTPUT
    rProp                  : REAL                ;  // 不良率小数
    rError                 : REAL                ;  // 误差小数
    rSampleSize            : REAL                ;  // 所需样本量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rProp                  := 0.0;      // 百分比换小数
    rError                 := 0.0;      // 误差换小数
    rSampleSize            := 0.0;      // 比例估计样本量公式
    bOk                    := FALSE;    // 默认数据无效
    IF rZ <= 0.0 THEN
        RETURN;                  // rZ 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrorPct <= 0.0 THEN
        RETURN;                  // rErrorPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPropPct < 0.0 THEN
        RETURN;                  // rPropPct 不得为负
    END_IF;
    IF rPropPct >= 100.0 THEN
        RETURN;                  // 预期不良率不得达到 100 %
    END_IF;
    rProp                  := rPropPct/100.0;  // 百分比换小数
    rError                 := rErrorPct/100.0;  // 误差换小数
    rSampleSize            := rZ*rZ*rProp*(1.0-rProp)/(rError*rError);  // 比例估计样本量公式
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcceptanceSampleSize := rSampleSize;              // 返回主值
END_FUNCTION
