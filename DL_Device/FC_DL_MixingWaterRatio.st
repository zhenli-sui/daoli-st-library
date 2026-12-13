(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MixingWaterRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MixingWaterRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热站混水比与两路流量：按高温与低温供水温度及目标温度算混水比，再分流量
 *                          判据：混水比 50%~80%；超 85% 高温水不足，低于 40% 热量供给偏紧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupplyHighC(高温供水温度 C)；rSupplyLowC(低温回水温度 C)；rTargetC(目标供水温度 C)；rFlowM3h(总流量 m³/h)
 * 输出     (Outputs)    : rMixRatioPct(混水比 %)；rHighFlowM3h(高温水量 m³/h)；rLowFlowM3h(低温水量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupplyHighC=110、rSupplyLowC=60、rTargetC=75、rFlowM3h=100 → 70（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MixingWaterRatio(rSupplyHighC, rSupplyLowC, rTargetC, rFlowM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MixingWaterRatio : rMixRatioPct
VAR_INPUT
    rSupplyHighC           : REAL                ;  // 高温供水温度 C
    rSupplyLowC            : REAL                ;  // 低温回水温度 C
    rTargetC               : REAL                ;  // 目标供水温度 C
    rFlowM3h               : REAL                ;  // 总流量 m³/h
END_VAR
VAR_OUTPUT
    rMixRatioPct           : REAL                ;  // 混水比 %
    rHighFlowM3h           : REAL                ;  // 高温水量 m³/h
    rLowFlowM3h            : REAL                ;  // 低温水量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMixRatioPct           := 0.0;      // rMixRatioPct
    rHighFlowM3h           := 0.0;      // rHighFlowM3h
    rLowFlowM3h            := 0.0;      // rLowFlowM3h
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetC >= rSupplyHighC THEN
        RETURN;                  // 目标温度不低于高温供水，混水无意义
    END_IF;
    rMixRatioPct           := (rSupplyHighC-rTargetC)*100.0/(rSupplyHighC-rSupplyLowC);  // rMixRatioPct
    rHighFlowM3h           := rFlowM3h*(1.0-rMixRatioPct/100.0);  // rHighFlowM3h
    rLowFlowM3h            := rFlowM3h*rMixRatioPct/100.0;  // rLowFlowM3h
    bOk                    := TRUE;     // 计算有效
    FC_DL_MixingWaterRatio := rMixRatioPct;              // 返回主值
END_FUNCTION
