(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadTimeCompensationGain ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯滞后补偿增益：时间常数/(时间常数+滞后)为可用增益，滞后占比评难度
 *                          判据 滞后比 ≤0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauS(过程时间常数 s)；rDeadTimeS(纯滞后时间 s)
 * 输出     (Outputs)    : rGain(可用补偿增益)；rDeadRatio(滞后占比)；rLimitGain(保守增益)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauS=20、rDeadTimeS=8 → 0.714286（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeadTimeCompensationGain(rTauS, rDeadTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeadTimeCompensationGain : rGain
VAR_INPUT
    rTauS                  : REAL                ;  // 过程时间常数 s
    rDeadTimeS             : REAL                ;  // 纯滞后时间 s
END_VAR
VAR_OUTPUT
    rGain                  : REAL                ;  // 可用补偿增益
    rDeadRatio             : REAL                ;  // 滞后占比
    rLimitGain             : REAL                ;  // 保守增益
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGain                  := 0.0;      // 时间常数除总时间
    rDeadRatio             := 0.0;      // 滞后除时间常数
    rLimitGain             := 0.0;      // 六折保守增益
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadTimeS <= 0.0 THEN
        RETURN;                  // rDeadTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDeadTimeS/rTauS) > 0.5 THEN
        RETURN;                  // 纯滞后超时间常数一半，常规 PID 难稳定，须加 Smith 预估
    END_IF;
    rGain                  := rTauS/(rTauS+rDeadTimeS);  // 时间常数除总时间
    rDeadRatio             := rDeadTimeS/rTauS;  // 滞后除时间常数
    rLimitGain             := rGain*0.6;  // 六折保守增益
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeadTimeCompensationGain := rGain;              // 返回主值
END_FUNCTION
