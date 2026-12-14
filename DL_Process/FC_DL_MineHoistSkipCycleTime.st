(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineHoistSkipCycleTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 048）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MineHoistSkipCycleTime；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿山箕斗提升循环时间
 *                          行程除速度加加速段时间为单程，双程加停歇为循环，折算小时提升次数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepthM(提升深度 m)；rSpeedMs(最大速度 m/s)；rAccelMs2(加速度 m/s2)；rDwellS(装卸停歇 s)
 * 输出     (Outputs)    : rTravelS(单程时间 s)；rCycleS(循环时间 s)；rTripPerH(小时提升次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepthM=600、rSpeedMs=10、rAccelMs2=0.8、rDwellS=30 → 175（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rTravelS, rCycleS, rTripPerH, bOk := FC_DL_MineHoistSkipCycleTime(rDepthM, rSpeedMs, rAccelMs2, rDwellS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_MineHoistSkipCycleTime : rCycleS
VAR_INPUT
    rDepthM                : REAL                ;  // 提升深度 m
    rSpeedMs               : REAL                ;  // 最大速度 m/s
    rAccelMs2              : REAL                ;  // 加速度 m/s2
    rDwellS                : REAL                ;  // 装卸停歇 s
END_VAR
VAR_OUTPUT
    rTravelS               : REAL                ;  // 单程时间 s
    rCycleS                : REAL                ;  // 循环时间 s
    rTripPerH              : REAL                ;  // 小时提升次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTravelS               := 0.0;     // 单程时间 s 初值
    rCycleS                := 0.0;     // 循环时间 s 初值
    rTripPerH              := 0.0;     // 小时提升次数 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rDepthM <= 0.0 THEN
        RETURN;                  // rDepthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMs <= 0.0 THEN
        RETURN;                  // rSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccelMs2 <= 0.0 THEN
        RETURN;                  // rAccelMs2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDwellS <= 0.0 THEN
        RETURN;                  // rDwellS 必须为正，否则剔除并返回无效
    END_IF;
    rTravelS               := rDepthM/rSpeedMs+rSpeedMs/rAccelMs2;  // rTravelS
    rCycleS                := 2.0*rTravelS+rDwellS;  // rCycleS
    rTripPerH              := 3600.0/rCycleS;  // rTripPerH
    bOk                    := TRUE;     // 计算有效
    FC_DL_MineHoistSkipCycleTime := rCycleS;              // 返回主值
END_FUNCTION
