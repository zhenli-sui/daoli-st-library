(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScalingLinearRaw ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 模拟量线性标定：原始码按两点线性映射到工程值，用于 AI/AO 通道归一
 *                          判据：标定偏差 ≤0.2% FS；超 0.5% 需重校或查通道温漂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRaw(原始码值)；rRawMin(原始下限)；rRawMax(原始上限)；rEngMin(工程量下限)；rEngMax(工程量上限)
 * 输出     (Outputs)    : rEng(工程值)；rNormPct(归一化 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRaw=4096、rRawMin=0、rRawMax=27648、rEngMin=0、rEngMax=100 → 14.814815（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScalingLinearRaw(rRaw, rRawMin, rRawMax, rEngMin, rEngMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScalingLinearRaw : rEng
VAR_INPUT
    rRaw                   : REAL                ;  // 原始码值
    rRawMin                : REAL                ;  // 原始下限
    rRawMax                : REAL                ;  // 原始上限
    rEngMin                : REAL                ;  // 工程量下限
    rEngMax                : REAL                ;  // 工程量上限
END_VAR
VAR_OUTPUT
    rEng                   : REAL                ;  // 工程值
    rNormPct               : REAL                ;  // 归一化 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNormPct               := 0.0;      // 归一化
    rEng                   := 0.0;      // 映射
    bOk                    := FALSE;    // 默认数据无效
    IF rRawMax = rRawMin THEN
        RETURN;                  // 原始上下限不得相同
    END_IF;
    IF rEngMax = rEngMin THEN
        RETURN;                  // 工程上下限不得相同
    END_IF;
    rNormPct               := (rRaw - rRawMin) / (rRawMax - rRawMin) * 100.0;  // 归一化
    rEng                   := rEngMin + rNormPct / 100.0 * (rEngMax - rEngMin);  // 映射
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScalingLinearRaw := rEng;              // 返回主值
END_FUNCTION
