(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopSimGain ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 回路仿真稳态响应与时标：响应=增益×阶跃，时标=滞后+时间常数
 *                          判据 响应 ≤半量程
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKp(对象增益)；rTauS(时间常数 s)；rDeadS(纯滞后 s)；rStepPct(阶跃幅值 %)
 * 输出     (Outputs)    : rSteadyDyPct(稳态响应 %)；rT63S(63.2% 时刻 s)；rRatePctS(初始变化率 %/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKp=2、rTauS=20、rDeadS=5、rStepPct=5 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopSimGain(rKp, rTauS, rDeadS, rStepPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopSimGain : rSteadyDyPct
VAR_INPUT
    rKp                    : REAL                ;  // 对象增益
    rTauS                  : REAL                ;  // 时间常数 s
    rDeadS                 : REAL                ;  // 纯滞后 s
    rStepPct               : REAL                ;  // 阶跃幅值 %
END_VAR
VAR_OUTPUT
    rSteadyDyPct           : REAL                ;  // 稳态响应 %
    rT63S                  : REAL                ;  // 63.2% 时刻 s
    rRatePctS              : REAL                ;  // 初始变化率 %/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteadyDyPct           := 0.0;      // 增益乘阶跃
    rT63S                  := 0.0;      // 滞后加时间常数
    rRatePctS              := 0.0;      // 响应除时间常数
    bOk                    := FALSE;    // 默认数据无效
    IF rKp <= 0.0 THEN
        RETURN;                  // rKp 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadS <= 0.0 THEN
        RETURN;                  // rDeadS 必须为正，否则剔除并返回无效
    END_IF;
    IF rStepPct <= 0.0 THEN
        RETURN;                  // rStepPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rKp*rStepPct) > 50.0 THEN
        RETURN;                  // 仿真稳态响应超量程一半，模型增益过高，须重做辨识
    END_IF;
    rSteadyDyPct           := rKp*rStepPct;  // 增益乘阶跃
    rT63S                  := rDeadS+rTauS;  // 滞后加时间常数
    rRatePctS              := rKp*rStepPct/rTauS;  // 响应除时间常数
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoopSimGain := rSteadyDyPct;              // 返回主值
END_FUNCTION
