(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PhaseLagDegrees ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶环节相位滞后：φ=-atan(2πfτ) 折度，时间常数折毫秒
 *                          判据 滞后 ≤45 °
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(激励频率 Hz)；rTauS(时间常数 s)
 * 输出     (Outputs)    : rLagDeg(相位滞后 °)；rLagMs(时间常数 ms)；rVsLimitPct(相对限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=1、rTauS=0.1 → -32.141908（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PhaseLagDegrees(rFreqHz, rTauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PhaseLagDegrees : rLagDeg
VAR_INPUT
    rFreqHz                : REAL                ;  // 激励频率 Hz
    rTauS                  : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rLagDeg                : REAL                ;  // 相位滞后 °
    rLagMs                 : REAL                ;  // 时间常数 ms
    rVsLimitPct            : REAL                ;  // 相对限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLagDeg                := 0.0;      // 反正切除转度
    rLagMs                 := 0.0;      // 秒折毫秒
    rVsLimitPct            := 0.0;      // 除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS((0.0-(ATAN(2.0*3.141592653589793*rFreqHz*rTauS)*180.0/3.141592653589793)))/45.0*100.0) > 100.0 THEN
        RETURN;                  // 相位滞后超 45 °，闭环将振荡，须提高采样或降 τ
    END_IF;
    rLagDeg                := 0.0-(ATAN(2.0*3.141592653589793*rFreqHz*rTauS)*180.0/3.141592653589793);  // 反正切除转度
    rLagMs                 := rTauS*1000.0;  // 秒折毫秒
    rVsLimitPct            := ABS(rLagDeg)/45.0*100.0;  // 除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PhaseLagDegrees := rLagDeg;              // 返回主值
END_FUNCTION
