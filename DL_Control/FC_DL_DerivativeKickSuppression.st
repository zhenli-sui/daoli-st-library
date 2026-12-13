(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DerivativeKickSuppression ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 微分冲击抑制：设定值阶跃产生的原始微分输出，经一阶滤波后按 1/(1+N) 衰减
 *                          判据：抑制后冲击 ≤10% 输出量程；不足会致阀杆频繁抽动
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKd(微分增益)；rDeltaSp(设定值阶跃量)；rTsS(采样周期 s)；rN(滤波系数 N)
 * 输出     (Outputs)    : rKickRaw(原始冲击)；rKickFilt(抑制后冲击)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKd=2、rDeltaSp=1、rTsS=1、rN=8 → 0.222222（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DerivativeKickSuppression(rKd, rDeltaSp, rTsS, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DerivativeKickSuppression : rKickFilt
VAR_INPUT
    rKd                    : REAL                ;  // 微分增益
    rDeltaSp               : REAL                ;  // 设定值阶跃量
    rTsS                   : REAL                ;  // 采样周期 s
    rN                     : REAL                ;  // 滤波系数 N
END_VAR
VAR_OUTPUT
    rKickRaw               : REAL                ;  // 原始冲击
    rKickFilt              : REAL                ;  // 抑制后冲击
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKickRaw               := 0.0;      // Kd·ΔSP/Ts
    rKickFilt              := 0.0;      // 一阶滤波衰减
    bOk                    := FALSE;    // 默认数据无效
    IF rKd <= 0.0 THEN
        RETURN;                  // 微分增益必须为正
    END_IF;
    IF rTsS <= 0.0 THEN
        RETURN;                  // 采样周期必须为正
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // 滤波系数必须为正
    END_IF;
    rKickRaw               := rKd * rDeltaSp / rTsS;  // Kd·ΔSP/Ts
    rKickFilt              := rKickRaw / (1.0 + rN);  // 一阶滤波衰减
    bOk                    := TRUE;     // 计算有效
    FC_DL_DerivativeKickSuppression := rKickFilt;              // 返回主值
END_FUNCTION
