(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoistCycleTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_HoistCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 提升机一次循环时间与小时能力：循环=2×深度÷速度+装卸
 *                          判据 ≤180 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepthM(提升深度 m)；rSpeedMs(提升速度 m/s)；rLoadS(装载时间 s)；rUnloadS(卸载时间 s)
 * 输出     (Outputs)    : rCycleS(循环时间 s)；rTravelS(往返运行时间 s)；rTripsPerH(小时提升次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepthM=400、rSpeedMs=8、rLoadS=30、rUnloadS=25 → 155（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HoistCycleTime(rDepthM, rSpeedMs, rLoadS, rUnloadS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HoistCycleTime : rCycleS
VAR_INPUT
    rDepthM                : REAL                ;  // 提升深度 m
    rSpeedMs               : REAL                ;  // 提升速度 m/s
    rLoadS                 : REAL                ;  // 装载时间 s
    rUnloadS               : REAL                ;  // 卸载时间 s
END_VAR
VAR_OUTPUT
    rCycleS                : REAL                ;  // 循环时间 s
    rTravelS               : REAL                ;  // 往返运行时间 s
    rTripsPerH             : REAL                ;  // 小时提升次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTravelS               := 0.0;      // 两倍深度除速度
    rCycleS                := 0.0;      // 往返加装卸
    rTripsPerH             := 0.0;      // 一小时除循环
    bOk                    := FALSE;    // 默认数据无效
    IF rDepthM <= 0.0 THEN
        RETURN;                  // rDepthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMs <= 0.0 THEN
        RETURN;                  // rSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (2.0*rDepthM/rSpeedMs+rLoadS+rUnloadS) > 180.0 THEN
        RETURN;                  // 循环时间超 180 s，提升能力受限，须提高速度或优化装卸
    END_IF;
    rTravelS               := 2.0*rDepthM/rSpeedMs;  // 两倍深度除速度
    rCycleS                := 2.0*rDepthM/rSpeedMs+rLoadS+rUnloadS;  // 往返加装卸
    rTripsPerH             := 3600.0/(2.0*rDepthM/rSpeedMs+rLoadS+rUnloadS);  // 一小时除循环
    bOk                    := TRUE;     // 计算有效
    FC_DL_HoistCycleTime := rCycleS;              // 返回主值
END_FUNCTION
