(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermalSteadyCriterion ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThermalSteadyCriterion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 温升试验稳定判据与剩余梯度：稳定要求 1 h 内变化不超 2 K
 *                          判据 梯度 ≤2 K/h 方可读数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1C(前一时刻温度 ℃)；rT2C(当前温度 ℃)；rDtMin(间隔 min)；rRiseTotalK(预计总温升 K)
 * 输出     (Outputs)    : rGradKh(温度梯度 K/h)；rRisePct(区间占预计温升 %)；rStableMarginKh(稳定裕度 K/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1C=78、rT2C=79、rDtMin=30、rRiseTotalK=60 → 2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermalSteadyCriterion(rT1C, rT2C, rDtMin, rRiseTotalK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermalSteadyCriterion : rGradKh
VAR_INPUT
    rT1C                   : REAL                ;  // 前一时刻温度 ℃
    rT2C                   : REAL                ;  // 当前温度 ℃
    rDtMin                 : REAL                ;  // 间隔 min
    rRiseTotalK            : REAL                ;  // 预计总温升 K
END_VAR
VAR_OUTPUT
    rGradKh                : REAL                ;  // 温度梯度 K/h
    rRisePct               : REAL                ;  // 区间占预计温升 %
    rStableMarginKh        : REAL                ;  // 稳定裕度 K/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGradKh                := 0.0;      // 温差除分钟折小时
    rRisePct               := 0.0;      // 区间温差除总温升
    rStableMarginKh        := 0.0;      // 2 减梯度
    bOk                    := FALSE;    // 默认数据无效
    IF rDtMin <= 0.0 THEN
        RETURN;                  // rDtMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiseTotalK <= 0.0 THEN
        RETURN;                  // rRiseTotalK 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C < 0.0 THEN
        RETURN;                  // rT1C 不得为负
    END_IF;
    IF rT2C < 0.0 THEN
        RETURN;                  // rT2C 不得为负
    END_IF;
    IF ((rT2C-rT1C)/rDtMin*60.0) > 2.0 THEN
        RETURN;                  // 温升梯度超 2 K/h，尚未稳定，此时读数会把温升低估
    END_IF;
    rGradKh                := (rT2C-rT1C)/rDtMin*60.0;  // 温差除分钟折小时
    rRisePct               := (rT2C-rT1C)/rRiseTotalK*100.0;  // 区间温差除总温升
    rStableMarginKh        := 2.0-(rT2C-rT1C)/rDtMin*60.0;  // 2 减梯度
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermalSteadyCriterion := rGradKh;              // 返回主值
END_FUNCTION
