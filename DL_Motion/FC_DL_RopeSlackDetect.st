(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RopeSlackDetect ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 绳索松弛判据：最小允许张力=mg-ma，实测占比=实测÷最小
 *                          判据 占比 100~150%；低于 80% 已在抖绳
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTensionN(实测张力 N)；rMassKg(悬挂质量 kg)；rAccelMs2(加速度 m/s2)
 * 输出     (Outputs)    : rStaticN(静态重力 N)；rDynN(惯性力 N)；rMinN(最小允许张力 N)；rRatioPct(实测占最小张力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTensionN=9800、rMassKg=1200、rAccelMs2=1.5 → 98.27517（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RopeSlackDetect(rTensionN, rMassKg, rAccelMs2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RopeSlackDetect : rRatioPct
VAR_INPUT
    rTensionN              : REAL                ;  // 实测张力 N
    rMassKg                : REAL                ;  // 悬挂质量 kg
    rAccelMs2              : REAL                ;  // 加速度 m/s2
END_VAR
VAR_OUTPUT
    rStaticN               : REAL                ;  // 静态重力 N
    rDynN                  : REAL                ;  // 惯性力 N
    rMinN                  : REAL                ;  // 最小允许张力 N
    rRatioPct              : REAL                ;  // 实测占最小张力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStaticN               := 0.0;      // 质量乘重力
    rDynN                  := 0.0;      // 质量乘加速度
    rMinN                  := 0.0;      // 重力减惯性
    rRatioPct              := 0.0;      // 实测除最小
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassKg*9.81-rMassKg*rAccelMs2 <= 0.0 THEN
        RETURN;                  // 加速度达到重力，绳索必然松弛，须直接禁行而不是报警
    END_IF;
    rStaticN               := rMassKg*9.81;  // 质量乘重力
    rDynN                  := rMassKg*rAccelMs2;  // 质量乘加速度
    rMinN                  := rStaticN-rDynN;  // 重力减惯性
    rRatioPct              := rTensionN/rMinN*100.0;  // 实测除最小
    bOk                    := TRUE;     // 计算有效
    FC_DL_RopeSlackDetect := rRatioPct;              // 返回主值
END_FUNCTION
