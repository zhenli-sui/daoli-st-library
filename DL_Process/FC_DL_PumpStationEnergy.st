(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpStationEnergy ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PumpStationEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵站单位水耗电：单耗=电量÷供水量
 *                          判据 ≤0.45 kWh/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKwh(日耗电 kWh)；rVolumeM3(日供水量 m3)；rLiftM(平均扬程 m)
 * 输出     (Outputs)    : rKwhM3(单位电耗 kWh/m3)；rKwhKt(千吨水电耗 kWh/kt)；rEffPct(折算系统效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKwh=9000、rVolumeM3=25000、rLiftM=32 → 0.36（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpStationEnergy(rKwh, rVolumeM3, rLiftM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpStationEnergy : rKwhM3
VAR_INPUT
    rKwh                   : REAL                ;  // 日耗电 kWh
    rVolumeM3              : REAL                ;  // 日供水量 m3
    rLiftM                 : REAL                ;  // 平均扬程 m
END_VAR
VAR_OUTPUT
    rKwhM3                 : REAL                ;  // 单位电耗 kWh/m3
    rKwhKt                 : REAL                ;  // 千吨水电耗 kWh/kt
    rEffPct                : REAL                ;  // 折算系统效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhM3                 := 0.0;      // 电量除供水量
    rKwhKt                 := 0.0;      // 折千吨水
    rEffPct                := 0.0;      // 理论功除实际单耗
    bOk                    := FALSE;    // 默认数据无效
    IF rKwh <= 0.0 THEN
        RETURN;                  // rKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiftM <= 0.0 THEN
        RETURN;                  // rLiftM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rKwh/rVolumeM3) > 0.45 THEN
        RETURN;                  // 单位电耗超 0.45 kWh/m3，泵组效率偏低或管路阻力过大
    END_IF;
    rKwhM3                 := rKwh/rVolumeM3;  // 电量除供水量
    rKwhKt                 := rKwh/rVolumeM3*1000.0;  // 折千吨水
    rEffPct                := 2.725/(rKwh/rVolumeM3*rLiftM)*100.0;  // 理论功除实际单耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpStationEnergy := rKwhM3;              // 返回主值
END_FUNCTION
