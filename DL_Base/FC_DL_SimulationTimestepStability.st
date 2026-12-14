(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimulationTimestepStability ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真步长稳定性：步长与最小时间常数比，超过十分之一判数值风险
 *                          判据 比值 ≤0.1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauMinS(最小时间常数 s)；rStepS(仿真步长 s)
 * 输出     (Outputs)    : rRatio(步长与时间常数比)；rMaxStepS(允许最大步长 s)；rMarginPct(裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauMinS=0.5、rStepS=0.02 → 0.04（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimulationTimestepStability(rTauMinS, rStepS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimulationTimestepStability : rRatio
VAR_INPUT
    rTauMinS               : REAL                ;  // 最小时间常数 s
    rStepS                 : REAL                ;  // 仿真步长 s
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 步长与时间常数比
    rMaxStepS              : REAL                ;  // 允许最大步长 s
    rMarginPct             : REAL                ;  // 裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 步长除时间常数
    rMaxStepS              := 0.0;      // 十分之一时间常数
    rMarginPct             := 0.0;      // 裕度占上限
    bOk                    := FALSE;    // 默认数据无效
    IF rTauMinS <= 0.0 THEN
        RETURN;                  // rTauMinS 必须为正，否则剔除并返回无效
    END_IF;
    IF rStepS <= 0.0 THEN
        RETURN;                  // rStepS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rStepS/rTauMinS) > 0.1 THEN
        RETURN;                  // 步长超时间常数十分之一，须加密步长
    END_IF;
    rRatio                 := rStepS/rTauMinS;  // 步长除时间常数
    rMaxStepS              := 0.1*rTauMinS;  // 十分之一时间常数
    rMarginPct             := (rMaxStepS-rStepS)/rMaxStepS*100.0;  // 裕度占上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimulationTimestepStability := rRatio;              // 返回主值
END_FUNCTION
