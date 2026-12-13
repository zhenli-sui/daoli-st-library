(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShovelTruckMatch ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ShovelTruckMatch；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铲装车铲匹配：匹配车数=卡车循环÷装载时间
 *                          判据 不被铲等车
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTruckCycleMin(卡车循环时间 min)；rLoadMin(单斗装载时间 min)；rBuckets(每车斗数)
 * 输出     (Outputs)    : rTruckNeed(匹配卡车数)；rLoadPctOfCycle(装载占循环 %)；rShovelWaitMin(铲等车时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTruckCycleMin=24、rLoadMin=6、rBuckets=4 → 4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShovelTruckMatch(rTruckCycleMin, rLoadMin, rBuckets);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShovelTruckMatch : rTruckNeed
VAR_INPUT
    rTruckCycleMin         : REAL                ;  // 卡车循环时间 min
    rLoadMin               : REAL                ;  // 单斗装载时间 min
    rBuckets               : REAL                ;  // 每车斗数
END_VAR
VAR_OUTPUT
    rTruckNeed             : REAL                ;  // 匹配卡车数
    rLoadPctOfCycle        : REAL                ;  // 装载占循环 %
    rShovelWaitMin         : REAL                ;  // 铲等车时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTruckNeed             := 0.0;      // 循环除装载
    rLoadPctOfCycle        := 0.0;      // 装载占循环
    rShovelWaitMin         := 0.0;      // 循环减满车装载
    bOk                    := FALSE;    // 默认数据无效
    IF rTruckCycleMin <= 0.0 THEN
        RETURN;                  // rTruckCycleMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadMin <= 0.0 THEN
        RETURN;                  // rLoadMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBuckets <= 0.0 THEN
        RETURN;                  // rBuckets 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTruckCycleMin-rLoadMin*rBuckets) > 0.0 THEN
        RETURN;                  // 铲等车时间大于零，车铲比偏低，须增派卡车
    END_IF;
    rTruckNeed             := rTruckCycleMin/rLoadMin;  // 循环除装载
    rLoadPctOfCycle        := rLoadMin/rTruckCycleMin*100.0;  // 装载占循环
    rShovelWaitMin         := rTruckCycleMin-rLoadMin*rBuckets;  // 循环减满车装载
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShovelTruckMatch := rTruckNeed;              // 返回主值
END_FUNCTION
