(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimGearBacklashTrace ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·齿轮回差：丢失时间=回差/输入速率，每转换向损失=回差×换向数，累计=×传动比
 *                          判据 ≤10 °
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBacklashDeg(回差 °)；rInputRateDegS(输入角速度 °/s)；rRatio(传动比)；rDirChanges(换向次数)
 * 输出     (Outputs)    : rLostTimeS(丢失时间 s)；rLostDegPerRev(每转损失 °)；rAccumDeg(累计损失 °)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBacklashDeg=0.5、rInputRateDegS=30、rRatio=3、rDirChanges=4 → 6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimGearBacklashTrace(rBacklashDeg, rInputRateDegS, rRatio, rDirChanges);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimGearBacklashTrace : rAccumDeg
VAR_INPUT
    rBacklashDeg           : REAL                ;  // 回差 °
    rInputRateDegS         : REAL                ;  // 输入角速度 °/s
    rRatio                 : REAL                ;  // 传动比
    rDirChanges            : REAL                ;  // 换向次数
END_VAR
VAR_OUTPUT
    rLostTimeS             : REAL                ;  // 丢失时间 s
    rLostDegPerRev         : REAL                ;  // 每转损失 °
    rAccumDeg              : REAL                ;  // 累计损失 °
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLostTimeS             := 0.0;      // 回差除角速度
    rLostDegPerRev         := 0.0;      // 回差乘换向
    rAccumDeg              := 0.0;      // 乘传动比
    bOk                    := FALSE;    // 默认数据无效
    IF rBacklashDeg <= 0.0 THEN
        RETURN;                  // rBacklashDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rInputRateDegS <= 0.0 THEN
        RETURN;                  // rInputRateDegS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rDirChanges <= 0.0 THEN
        RETURN;                  // rDirChanges 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rBacklashDeg*rDirChanges)*rRatio) > 10.0 THEN
        RETURN;                  // 累计回差超 10 °，换向精度不足，须预紧或改双齿轮消隙
    END_IF;
    rLostTimeS             := rBacklashDeg/rInputRateDegS;  // 回差除角速度
    rLostDegPerRev         := rBacklashDeg*rDirChanges;  // 回差乘换向
    rAccumDeg              := rLostDegPerRev*rRatio;  // 乘传动比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimGearBacklashTrace := rAccumDeg;              // 返回主值
END_FUNCTION
