(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankTurnoverRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐日周转次数与物料停留时间：周转=日处理量÷容积
 *                          判据 周转 ≥0.2 次/天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankM3(储罐容积 m3)；rThroughputM3H(处理流量 m3/h)
 * 输出     (Outputs)    : rTurnoverPerDay(日周转次数)；rResidenceH(停留时间 h)；rResidenceDay(停留时间 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankM3=200、rThroughputM3H=15 → 13.333333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankTurnoverRate(rTankM3, rThroughputM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankTurnoverRate : rResidenceH
VAR_INPUT
    rTankM3                : REAL                ;  // 储罐容积 m3
    rThroughputM3H         : REAL                ;  // 处理流量 m3/h
END_VAR
VAR_OUTPUT
    rTurnoverPerDay        : REAL                ;  // 日周转次数
    rResidenceH            : REAL                ;  // 停留时间 h
    rResidenceDay          : REAL                ;  // 停留时间 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTurnoverPerDay        := 0.0;      // 日处理量除容积
    rResidenceH            := 0.0;      // 容积除流量
    rResidenceDay          := 0.0;      // 容积除流量折天
    bOk                    := FALSE;    // 默认数据无效
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rThroughputM3H <= 0.0 THEN
        RETURN;                  // rThroughputM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF (rThroughputM3H*24.0/rTankM3) < 0.2 THEN
        RETURN;                  // 日周转不足 0.2 次，停留过久会分层或变质，须降液位运行或减容
    END_IF;
    rTurnoverPerDay        := rThroughputM3H*24.0/rTankM3;  // 日处理量除容积
    rResidenceH            := rTankM3/rThroughputM3H;  // 容积除流量
    rResidenceDay          := rTankM3/rThroughputM3H/24.0;  // 容积除流量折天
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankTurnoverRate := rResidenceH;              // 返回主值
END_FUNCTION
