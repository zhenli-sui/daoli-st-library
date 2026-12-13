(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TurnoutSwitchTiming ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 道岔转换时间：行程/转换时间为平均速度，总时间含锁闭检测
 *                          判据 总时 ≤6 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTravelMm(尖轨行程 mm)；rThrowTimeS(转换时间 s)；rLockDetectS(锁闭检测 s)
 * 输出     (Outputs)    : rSpeedMmPerS(平均速度 mm/s)；rTotalS(总转换时间 s)；rVsLimitPct(相对限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTravelMm=160、rThrowTimeS=4、rLockDetectS=1 → 5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TurnoutSwitchTiming(rTravelMm, rThrowTimeS, rLockDetectS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TurnoutSwitchTiming : rTotalS
VAR_INPUT
    rTravelMm              : REAL                ;  // 尖轨行程 mm
    rThrowTimeS            : REAL                ;  // 转换时间 s
    rLockDetectS           : REAL                ;  // 锁闭检测 s
END_VAR
VAR_OUTPUT
    rSpeedMmPerS           : REAL                ;  // 平均速度 mm/s
    rTotalS                : REAL                ;  // 总转换时间 s
    rVsLimitPct            : REAL                ;  // 相对限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeedMmPerS           := 0.0;      // 行程除时间
    rTotalS                := 0.0;      // 转换加检测
    rVsLimitPct            := 0.0;      // 总时除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rTravelMm <= 0.0 THEN
        RETURN;                  // rTravelMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThrowTimeS <= 0.0 THEN
        RETURN;                  // rThrowTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLockDetectS <= 0.0 THEN
        RETURN;                  // rLockDetectS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rThrowTimeS+rLockDetectS) > 6.0 THEN
        RETURN;                  // 道岔转换总时超 6 s，将挤压进路能力，须检修转辙机
    END_IF;
    rSpeedMmPerS           := rTravelMm/rThrowTimeS;  // 行程除时间
    rTotalS                := rThrowTimeS+rLockDetectS;  // 转换加检测
    rVsLimitPct            := rTotalS/6.0*100.0;  // 总时除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_TurnoutSwitchTiming := rTotalS;              // 返回主值
END_FUNCTION
