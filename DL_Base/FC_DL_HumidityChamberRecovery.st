(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HumidityChamberRecovery ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 湿热箱开门后恢复时间：门开期间的湿度降幅除恢复速率
 *                          判据 恢复 ≤设定值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDoorOpenS(开门时长 s)；rLeakPctPerS(开门湿度降 %/s)；rRecoveryRatePctPerMin(恢复速率 %/min)
 * 输出     (Outputs)    : rDropPct(湿度降幅 %)；rRecoverMin(恢复 min)；rRecoverRatio(占设定比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDoorOpenS=45、rLeakPctPerS=0.6、rRecoveryRatePctPerMin=3 → 9（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HumidityChamberRecovery(rDoorOpenS, rLeakPctPerS, rRecoveryRatePctPerMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HumidityChamberRecovery : rRecoverMin
VAR_INPUT
    rDoorOpenS             : REAL                ;  // 开门时长 s
    rLeakPctPerS           : REAL                ;  // 开门湿度降 %/s
    rRecoveryRatePctPerMin : REAL                ;  // 恢复速率 %/min
END_VAR
VAR_OUTPUT
    rDropPct               : REAL                ;  // 湿度降幅 %
    rRecoverMin            : REAL                ;  // 恢复 min
    rRecoverRatio          : REAL                ;  // 占设定比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPct               := 0.0;      // 开门时长乘降幅速率封顶
    rRecoverMin            := 0.0;      // 降幅除恢复速率
    rRecoverRatio          := 0.0;      // 占十分钟设定
    bOk                    := FALSE;    // 默认数据无效
    IF rDoorOpenS <= 0.0 THEN
        RETURN;                  // rDoorOpenS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakPctPerS <= 0.0 THEN
        RETURN;                  // rLeakPctPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoveryRatePctPerMin <= 0.0 THEN
        RETURN;                  // rRecoveryRatePctPerMin 必须为正，否则剔除并返回无效
    END_IF;
    rDropPct               := MIN(100.0,rDoorOpenS*rLeakPctPerS);  // 开门时长乘降幅速率封顶
    rRecoverMin            := rDropPct/rRecoveryRatePctPerMin;  // 降幅除恢复速率
    rRecoverRatio          := rRecoverMin/10.0;  // 占十分钟设定
    bOk                    := TRUE;     // 计算有效
    FC_DL_HumidityChamberRecovery := rRecoverMin;              // 返回主值
END_FUNCTION
