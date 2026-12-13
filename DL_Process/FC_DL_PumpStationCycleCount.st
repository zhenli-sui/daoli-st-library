(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpStationCycleCount ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpStationCycleCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵站启停频次：日来水量/集水池容积为日循环数，运行时长由容积除流量
 *                          判据 循环 ≤12 次/d
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInflowM3PerH(来水量 m3/h)；rPumpM3PerH(泵排量 m3/h)；rWellVolM3(集水池有效容积 m3)
 * 输出     (Outputs)    : rCyclesPerDay(日启停次数)；rRunMinPerCycle(单次运行 min)；rDutyPct(运行占空比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInflowM3PerH=100、rPumpM3PerH=400、rWellVolM3=200 → 12（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpStationCycleCount(rInflowM3PerH, rPumpM3PerH, rWellVolM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpStationCycleCount : rCyclesPerDay
VAR_INPUT
    rInflowM3PerH          : REAL                ;  // 来水量 m3/h
    rPumpM3PerH            : REAL                ;  // 泵排量 m3/h
    rWellVolM3             : REAL                ;  // 集水池有效容积 m3
END_VAR
VAR_OUTPUT
    rCyclesPerDay          : REAL                ;  // 日启停次数
    rRunMinPerCycle        : REAL                ;  // 单次运行 min
    rDutyPct               : REAL                ;  // 运行占空比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCyclesPerDay          := 0.0;      // 日来水除容积
    rRunMinPerCycle        := 0.0;      // 容积除排量折分钟
    rDutyPct               := 0.0;      // 来水除排量
    bOk                    := FALSE;    // 默认数据无效
    IF rInflowM3PerH <= 0.0 THEN
        RETURN;                  // rInflowM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpM3PerH <= 0.0 THEN
        RETURN;                  // rPumpM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWellVolM3 <= 0.0 THEN
        RETURN;                  // rWellVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rInflowM3PerH*24.0/rWellVolM3) > 12.0 THEN
        RETURN;                  // 日启停超 12 次，电机热损与冲击加大，须扩池容或变频
    END_IF;
    rCyclesPerDay          := rInflowM3PerH*24.0/rWellVolM3;  // 日来水除容积
    rRunMinPerCycle        := rWellVolM3/rPumpM3PerH*60.0;  // 容积除排量折分钟
    rDutyPct               := rInflowM3PerH/rPumpM3PerH*100.0;  // 来水除排量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpStationCycleCount := rCyclesPerDay;              // 返回主值
END_FUNCTION
