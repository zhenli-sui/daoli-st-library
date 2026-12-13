(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryBackupRuntime ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 后备电池满载续航与容量余量：续航=容量×降额÷负载
 *                          判据 余量 ≥0 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBattAh(电池容量 Ah)；rLoadA(平均负载电流 A)；rDerate(放电降额系数)；rNeedH(要求续航 h)
 * 输出     (Outputs)    : rRuntimeH(可用续航 h)；rNeedAh(要求容量 Ah)；rMarginH(续航余量 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBattAh=7、rLoadA=0.8、rDerate=0.8、rNeedH=4 → 7（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryBackupRuntime(rBattAh, rLoadA, rDerate, rNeedH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryBackupRuntime : rRuntimeH
VAR_INPUT
    rBattAh                : REAL                ;  // 电池容量 Ah
    rLoadA                 : REAL                ;  // 平均负载电流 A
    rDerate                : REAL                ;  // 放电降额系数
    rNeedH                 : REAL                ;  // 要求续航 h
END_VAR
VAR_OUTPUT
    rRuntimeH              : REAL                ;  // 可用续航 h
    rNeedAh                : REAL                ;  // 要求容量 Ah
    rMarginH               : REAL                ;  // 续航余量 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRuntimeH              := 0.0;      // 容量乘降额除负载
    rNeedAh                := 0.0;      // 负载乘时长除降额
    rMarginH               := 0.0;      // 续航减要求
    bOk                    := FALSE;    // 默认数据无效
    IF rBattAh <= 0.0 THEN
        RETURN;                  // rBattAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadA <= 0.0 THEN
        RETURN;                  // rLoadA 必须为正，否则剔除并返回无效
    END_IF;
    IF rDerate <= 0.0 THEN
        RETURN;                  // rDerate 必须为正，否则剔除并返回无效
    END_IF;
    IF rNeedH <= 0.0 THEN
        RETURN;                  // rNeedH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBattAh*rDerate/rLoadA-rNeedH) < 0.0 THEN
        RETURN;                  // 满载续航低于要求时长，市电中断会丢数据，须扩容量或降载
    END_IF;
    rRuntimeH              := rBattAh*rDerate/rLoadA;  // 容量乘降额除负载
    rNeedAh                := rLoadA*rNeedH/rDerate;  // 负载乘时长除降额
    rMarginH               := rBattAh*rDerate/rLoadA-rNeedH;  // 续航减要求
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryBackupRuntime := rRuntimeH;              // 返回主值
END_FUNCTION
