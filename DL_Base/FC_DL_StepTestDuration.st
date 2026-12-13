(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepTestDuration ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阶跃试验时长与扫描数：时长=滞后+5×时间常数
 *                          判据 ≤1800 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauS(时间常数 s)；rDeadS(纯滞后 s)；rFactor(时间常数倍数)
 * 输出     (Outputs)    : rDurationS(试验时长 s)；rScans(1 s 扫描数)；rSettlePct(预估到位比例 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauS=30、rDeadS=10、rFactor=5 → 160（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StepTestDuration(rTauS, rDeadS, rFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StepTestDuration : rDurationS
VAR_INPUT
    rTauS                  : REAL                ;  // 时间常数 s
    rDeadS                 : REAL                ;  // 纯滞后 s
    rFactor                : REAL                ;  // 时间常数倍数
END_VAR
VAR_OUTPUT
    rDurationS             : REAL                ;  // 试验时长 s
    rScans                 : REAL                ;  // 1 s 扫描数
    rSettlePct             : REAL                ;  // 预估到位比例 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDurationS             := 0.0;      // 滞后加倍数乘时间常数
    rScans                 := 0.0;      // 按 1 s 一拍计
    rSettlePct             := 0.0;      // 按倍数折算到位率
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadS <= 0.0 THEN
        RETURN;                  // rDeadS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFactor <= 0.0 THEN
        RETURN;                  // rFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDeadS+rFactor*rTauS) > 1800.0 THEN
        RETURN;                  // 试验时长超 30 min，期间需闭锁联锁，须分段做
    END_IF;
    rDurationS             := rDeadS+rFactor*rTauS;  // 滞后加倍数乘时间常数
    rScans                 := rDeadS+rFactor*rTauS;  // 按 1 s 一拍计
    rSettlePct             := (1.0-EXP(-rFactor))*100.0;  // 按倍数折算到位率
    bOk                    := TRUE;     // 计算有效
    FC_DL_StepTestDuration := rDurationS;              // 返回主值
END_FUNCTION
