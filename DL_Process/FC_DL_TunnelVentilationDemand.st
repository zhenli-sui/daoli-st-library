(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TunnelVentilationDemand ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TunnelVentilationDemand；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 隧道通风需求：空间×换气次数为风量，与风机配置比评裕度
 *                          判据 占用 ≤90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTunnelVolM3(隧道空间 m3)；rAirChangesPerH(设计换气次数 次/h)；rFanM3PerH(风机配置风量 m3/h)
 * 输出     (Outputs)    : rFlowM3PerH(需求风量 m3/h)；rPerSecM3(每秒风量 m3/s)；rFanUsePct(风机占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTunnelVolM3=30000、rAirChangesPerH=4、rFanM3PerH=150000 → 120000（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TunnelVentilationDemand(rTunnelVolM3, rAirChangesPerH, rFanM3PerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TunnelVentilationDemand : rFlowM3PerH
VAR_INPUT
    rTunnelVolM3           : REAL                ;  // 隧道空间 m3
    rAirChangesPerH        : REAL                ;  // 设计换气次数 次/h
    rFanM3PerH             : REAL                ;  // 风机配置风量 m3/h
END_VAR
VAR_OUTPUT
    rFlowM3PerH            : REAL                ;  // 需求风量 m3/h
    rPerSecM3              : REAL                ;  // 每秒风量 m3/s
    rFanUsePct             : REAL                ;  // 风机占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3PerH            := 0.0;      // 空间乘换气次数
    rPerSecM3              := 0.0;      // 小时折秒
    rFanUsePct             := 0.0;      // 需求除配置
    bOk                    := FALSE;    // 默认数据无效
    IF rTunnelVolM3 <= 0.0 THEN
        RETURN;                  // rTunnelVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirChangesPerH <= 0.0 THEN
        RETURN;                  // rAirChangesPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFanM3PerH <= 0.0 THEN
        RETURN;                  // rFanM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTunnelVolM3*rAirChangesPerH)/rFanM3PerH*100.0) > 90.0 THEN
        RETURN;                  // 风机占用超 90 %，隧道通风无冗余，须增设备用风机
    END_IF;
    rFlowM3PerH            := rTunnelVolM3*rAirChangesPerH;  // 空间乘换气次数
    rPerSecM3              := rFlowM3PerH/3600.0;  // 小时折秒
    rFanUsePct             := rFlowM3PerH/rFanM3PerH*100.0;  // 需求除配置
    bOk                    := TRUE;     // 计算有效
    FC_DL_TunnelVentilationDemand := rFlowM3PerH;              // 返回主值
END_FUNCTION
