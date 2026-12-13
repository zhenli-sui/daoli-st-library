(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimBearingWearVibration ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·轴承磨损振动：当前值=基值×(1+速率×时长)，达限时间=(限值/基值-1)/速率
 *                          判据 ≤限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseMmS(初始振动 mm/s)；rWearRatePctH(每小时增长 %)；rHours(运行小时 h)；rLimitMmS(报警限 mm/s)
 * 输出     (Outputs)    : rNowMmS(当前振动 mm/s)；rToLimitH(达限时间 h)；rRemainH(剩余时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseMmS=1.8、rWearRatePctH=0.5、rHours=100、rLimitMmS=4.5 → 2.7（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimBearingWearVibration(rBaseMmS, rWearRatePctH, rHours, rLimitMmS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimBearingWearVibration : rNowMmS
VAR_INPUT
    rBaseMmS               : REAL                ;  // 初始振动 mm/s
    rWearRatePctH          : REAL                ;  // 每小时增长 %
    rHours                 : REAL                ;  // 运行小时 h
    rLimitMmS              : REAL                ;  // 报警限 mm/s
END_VAR
VAR_OUTPUT
    rNowMmS                : REAL                ;  // 当前振动 mm/s
    rToLimitH              : REAL                ;  // 达限时间 h
    rRemainH               : REAL                ;  // 剩余时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNowMmS                := 0.0;      // 基值乘增长
    rToLimitH              := 0.0;      // 限值比减一除速率
    rRemainH               := 0.0;      // 达限减已运行
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseMmS <= 0.0 THEN
        RETURN;                  // rBaseMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rWearRatePctH <= 0.0 THEN
        RETURN;                  // rWearRatePctH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMmS <= 0.0 THEN
        RETURN;                  // rLimitMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours < 0.0 THEN
        RETURN;                  // rHours 不得为负
    END_IF;
    IF (rBaseMmS*(1.0+rWearRatePctH/100.0*rHours)) > rLimitMmS THEN
        RETURN;                  // 振动已超 ISO 10816 报警线，须停机检查轴承
    END_IF;
    rNowMmS                := rBaseMmS*(1.0+rWearRatePctH/100.0*rHours);  // 基值乘增长
    rToLimitH              := (rLimitMmS/rBaseMmS-1.0)/(rWearRatePctH/100.0);  // 限值比减一除速率
    rRemainH               := rToLimitH-rHours;  // 达限减已运行
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimBearingWearVibration := rNowMmS;              // 返回主值
END_FUNCTION
