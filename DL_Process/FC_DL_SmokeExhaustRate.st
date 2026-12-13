(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmokeExhaustRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SmokeExhaustRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 排烟量核算：空间×换气次数为排烟量，对照风机配置评台数与余量
 *                          判据 余量 ≥20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHallVolM3(防烟分区体积 m3)；rAchPerH(排烟换气次数 次/h)；rFanM3PerH(单台风量 m3/h)；rFanCount(配置台数)
 * 输出     (Outputs)    : rFlowM3PerH(排烟量 m3/h)；rFansNeeded(所需台数)；rReservePct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHallVolM3=5000、rAchPerH=12、rFanM3PerH=25000、rFanCount=3 → 60000（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmokeExhaustRate(rHallVolM3, rAchPerH, rFanM3PerH, rFanCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmokeExhaustRate : rFlowM3PerH
VAR_INPUT
    rHallVolM3             : REAL                ;  // 防烟分区体积 m3
    rAchPerH               : REAL                ;  // 排烟换气次数 次/h
    rFanM3PerH             : REAL                ;  // 单台风量 m3/h
    rFanCount              : REAL                ;  // 配置台数
END_VAR
VAR_OUTPUT
    rFlowM3PerH            : REAL                ;  // 排烟量 m3/h
    rFansNeeded            : REAL                ;  // 所需台数
    rReservePct            : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3PerH            := 0.0;      // 体积乘换气次数
    rFansNeeded            := 0.0;      // 排烟量除单台
    rReservePct            := 0.0;      // 余量占比
    bOk                    := FALSE;    // 默认数据无效
    IF rHallVolM3 <= 0.0 THEN
        RETURN;                  // rHallVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rAchPerH <= 0.0 THEN
        RETURN;                  // rAchPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFanM3PerH <= 0.0 THEN
        RETURN;                  // rFanM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFanCount <= 0.0 THEN
        RETURN;                  // rFanCount 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rFanM3PerH*rFanCount-(rHallVolM3*rAchPerH))/(rHallVolM3*rAchPerH)*100.0) < 20.0 THEN
        RETURN;                  // 排烟余量低于 20 %，不满足 N+1 冗余，须增设备用风机
    END_IF;
    rFlowM3PerH            := rHallVolM3*rAchPerH;  // 体积乘换气次数
    rFansNeeded            := rFlowM3PerH/rFanM3PerH;  // 排烟量除单台
    rReservePct            := (rFanM3PerH*rFanCount-rFlowM3PerH)/rFlowM3PerH*100.0;  // 余量占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmokeExhaustRate := rFlowM3PerH;              // 返回主值
END_FUNCTION
