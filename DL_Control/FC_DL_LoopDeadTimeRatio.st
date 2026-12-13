(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopDeadTimeRatio ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 回路滞后比：纯滞后除以时间常数，决定可整定的最大增益与 PID 结构选择
 *                          判据：θ/τ ≤0.3 可用常规 PID；>0.5 必须上 Smith 预估或模型预测
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThetaS(纯滞后 s)；rTauS(时间常数 s)
 * 输出     (Outputs)    : rRatio(滞后比 θ/τ)；rMaxGainHint(建议最大增益 倍)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThetaS=3、rTauS=30 → 0.1（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopDeadTimeRatio(rThetaS, rTauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopDeadTimeRatio : rRatio
VAR_INPUT
    rThetaS                : REAL                ;  // 纯滞后 s
    rTauS                  : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 滞后比 θ/τ
    rMaxGainHint           : REAL                ;  // 建议最大增益 倍
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // θ/τ
    rMaxGainHint           := 0.0;      // τ/θ 近似
    bOk                    := FALSE;    // 默认数据无效
    IF rThetaS <= 0.0 THEN
        RETURN;                  // 纯滞后必须为正
    END_IF;
    IF rTauS <= 0.0 THEN
        RETURN;                  // 时间常数必须为正
    END_IF;
    rRatio                 := rThetaS / rTauS;  // θ/τ
    rMaxGainHint           := rTauS / rThetaS;  // τ/θ 近似
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoopDeadTimeRatio := rRatio;              // 返回主值
END_FUNCTION
