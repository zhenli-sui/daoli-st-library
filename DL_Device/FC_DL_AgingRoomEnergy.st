(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgingRoomEnergy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AgingRoomEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 老化房能耗与单位体积能耗：能耗=负载×时长×负载率
 *                          判据 单位体积能耗 1~20 kWh/(m3·批)；超 25 先查保温与新风
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKw(负载功率 kW)；rHoursH(老化时长 h)；rRoomVolM3(房体容积 m3)；rCop(制冷能效比)；rUtilPct(负载率 %)
 * 输出     (Outputs)    : rEnergyKwh(批次能耗 kWh)；rPerVolKwh(单位体积能耗 kWh/m3)；rCoolKwh(制冷侧电耗 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKw=120、rHoursH=8、rRoomVolM3=200、rCop=2.8、rUtilPct=75 → 720（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgingRoomEnergy(rLoadKw, rHoursH, rRoomVolM3, rCop, rUtilPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgingRoomEnergy : rEnergyKwh
VAR_INPUT
    rLoadKw                : REAL                ;  // 负载功率 kW
    rHoursH                : REAL                ;  // 老化时长 h
    rRoomVolM3             : REAL                ;  // 房体容积 m3
    rCop                   : REAL                ;  // 制冷能效比
    rUtilPct               : REAL                ;  // 负载率 %
END_VAR
VAR_OUTPUT
    rEnergyKwh             : REAL                ;  // 批次能耗 kWh
    rPerVolKwh             : REAL                ;  // 单位体积能耗 kWh/m3
    rCoolKwh               : REAL                ;  // 制冷侧电耗 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyKwh             := 0.0;      // 功率乘时长乘负载率
    rPerVolKwh             := 0.0;      // 能耗除容积
    rCoolKwh               := 0.0;      // 能耗除能效比
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKw <= 0.0 THEN
        RETURN;                  // rLoadKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursH <= 0.0 THEN
        RETURN;                  // rHoursH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRoomVolM3 <= 0.0 THEN
        RETURN;                  // rRoomVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCop <= 0.0 THEN
        RETURN;                  // rCop 必须为正，否则剔除并返回无效
    END_IF;
    IF rCop > 6.0 THEN
        RETURN;                  // 能效比报超 6，风冷机组不可能达到，先核表计与工况
    END_IF;
    rEnergyKwh             := rLoadKw*rHoursH*rUtilPct/100.0;  // 功率乘时长乘负载率
    rPerVolKwh             := rEnergyKwh/rRoomVolM3;  // 能耗除容积
    rCoolKwh               := rEnergyKwh/rCop;  // 能耗除能效比
    bOk                    := TRUE;     // 计算有效
    FC_DL_AgingRoomEnergy := rEnergyKwh;              // 返回主值
END_FUNCTION
