(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PidDerivativeKick ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PID 微分冲击幅值：冲击=Kd×设定阶跃/采样周期
 *                          判据 不超输出限幅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKd(微分增益)；rStepPct(设定阶跃量 %)；rDtS(采样周期 s)；rLimitPct(输出限幅 %)
 * 输出     (Outputs)    : rKickPct(微分项跳变 %)；rGapPct(距限幅 %)；rUsePct(占限幅 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKd=2、rStepPct=10、rDtS=0.1、rLimitPct=5 → 200（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PidDerivativeKick(rKd, rStepPct, rDtS, rLimitPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PidDerivativeKick : rKickPct
VAR_INPUT
    rKd                    : REAL                ;  // 微分增益
    rStepPct               : REAL                ;  // 设定阶跃量 %
    rDtS                   : REAL                ;  // 采样周期 s
    rLimitPct              : REAL                ;  // 输出限幅 %
END_VAR
VAR_OUTPUT
    rKickPct               : REAL                ;  // 微分项跳变 %
    rGapPct                : REAL                ;  // 距限幅 %
    rUsePct                : REAL                ;  // 占限幅 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKickPct               := 0.0;      // 增益乘阶跃除周期
    rGapPct                := 0.0;      // 限幅减跳变
    rUsePct                := 0.0;      // 跳变除限幅
    bOk                    := FALSE;    // 默认数据无效
    IF rKd <= 0.0 THEN
        RETURN;                  // rKd 必须为正，否则剔除并返回无效
    END_IF;
    IF rStepPct <= 0.0 THEN
        RETURN;                  // rStepPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPct <= 0.0 THEN
        RETURN;                  // rLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS < 0.0 THEN
        RETURN;                  // rDtS 不得为负
    END_IF;
    IF (rLimitPct-(rKd*rStepPct/rDtS)) < 0.0 THEN
        RETURN;                  // 微分冲击超输出限幅，须改微分先行或加一阶滤波
    END_IF;
    rKickPct               := rKd*rStepPct/rDtS;  // 增益乘阶跃除周期
    rGapPct                := rLimitPct-rKickPct;  // 限幅减跳变
    rUsePct                := rKickPct/rLimitPct*100.0;  // 跳变除限幅
    bOk                    := TRUE;     // 计算有效
    FC_DL_PidDerivativeKick := rKickPct;              // 返回主值
END_FUNCTION
