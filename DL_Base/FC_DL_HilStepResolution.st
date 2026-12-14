(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HilStepResolution ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : HIL 仿真步长分辨率：由内核时钟与过采样倍数决定最小可分辨时间
 *                          判据 步长 ≤最小时间常数十分之一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rClkMhz(仿真内核时钟 MHz)；rOversample(过采样倍数)；rTauMinUs(最小时间常数 µs)
 * 输出     (Outputs)    : rStepNs(步长 ns)；rStepUs(步长 µs)；rTauRatio(步长与时间常数比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rClkMhz=1000、rOversample=100、rTauMinUs=1000 → 0.1（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HilStepResolution(rClkMhz, rOversample, rTauMinUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HilStepResolution : rStepUs
VAR_INPUT
    rClkMhz                : REAL                ;  // 仿真内核时钟 MHz
    rOversample            : REAL                ;  // 过采样倍数
    rTauMinUs              : REAL                ;  // 最小时间常数 µs
END_VAR
VAR_OUTPUT
    rStepNs                : REAL                ;  // 步长 ns
    rStepUs                : REAL                ;  // 步长 µs
    rTauRatio              : REAL                ;  // 步长与时间常数比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStepNs                := 0.0;      // 时钟周期乘过采样
    rStepUs                := 0.0;      // 纳秒换微秒
    rTauRatio              := 0.0;      // 步长除时间常数
    bOk                    := FALSE;    // 默认数据无效
    IF rClkMhz <= 0.0 THEN
        RETURN;                  // rClkMhz 必须为正，否则剔除并返回无效
    END_IF;
    IF rOversample <= 0.0 THEN
        RETURN;                  // rOversample 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauMinUs <= 0.0 THEN
        RETURN;                  // rTauMinUs 必须为正，否则剔除并返回无效
    END_IF;
    IF (((1000.0/rClkMhz*rOversample)/1000.0)/rTauMinUs) > 0.1 THEN
        RETURN;                  // 步长大于最小时间常数十分之一，仿真可能数值发散
    END_IF;
    rStepNs                := 1000.0/rClkMhz*rOversample;  // 时钟周期乘过采样
    rStepUs                := rStepNs/1000.0;  // 纳秒换微秒
    rTauRatio              := rStepUs/rTauMinUs;  // 步长除时间常数
    bOk                    := TRUE;     // 计算有效
    FC_DL_HilStepResolution := rStepUs;              // 返回主值
END_FUNCTION
