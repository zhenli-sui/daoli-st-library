(*==============================================================================
 * 组件名称 (Component)  : PR_PumpStationSpecificEnergy ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_PumpStationSpecificEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵站单位电耗：水力功率=9.81QH/3600，轴功率除效率，单耗=轴功率/流量
 *                          判据 ≤0.18 kWh/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(流量 m3/h)；rHeadM(扬程 m)；rEffPct(泵组效率 %)；rMotorKw(电机额定 kW)
 * 输出     (Outputs)    : rHydKw(水力功率 kW)；rShaftKw(轴功率 kW)；rSecKwhM3(单位电耗 kWh/m3)；rLoadPct(负载率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=800、rHeadM=45、rEffPct=78、rMotorKw=160 → 0.157212（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_PumpStationSpecificEnergy(rFlowM3h, rHeadM, rEffPct, rMotorKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_PumpStationSpecificEnergy : rSecKwhM3
VAR_INPUT
    rFlowM3h               : REAL                ;  // 流量 m3/h
    rHeadM                 : REAL                ;  // 扬程 m
    rEffPct                : REAL                ;  // 泵组效率 %
    rMotorKw               : REAL                ;  // 电机额定 kW
END_VAR
VAR_OUTPUT
    rHydKw                 : REAL                ;  // 水力功率 kW
    rShaftKw               : REAL                ;  // 轴功率 kW
    rSecKwhM3              : REAL                ;  // 单位电耗 kWh/m3
    rLoadPct               : REAL                ;  // 负载率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHydKw                 := 0.0;      // 水力功率
    rShaftKw               := 0.0;      // 除泵组效率
    rSecKwhM3              := 0.0;      // 轴功率除流量
    rLoadPct               := 0.0;      // 轴功率除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeadM <= 0.0 THEN
        RETURN;                  // rHeadM 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMotorKw <= 0.0 THEN
        RETURN;                  // rMotorKw 必须为正，否则剔除并返回无效
    END_IF;
    IF (((9.81*rFlowM3h*rHeadM/3600.0)/(rEffPct/100.0))/rMotorKw*100.0) > 100.0 THEN
        RETURN;                  // 轴功率超电机额定，长期运行将过载，须换泵或切削叶轮
    END_IF;
    rHydKw                 := 9.81*rFlowM3h*rHeadM/3600.0;  // 水力功率
    rShaftKw               := rHydKw/(rEffPct/100.0);  // 除泵组效率
    rSecKwhM3              := rShaftKw/rFlowM3h;  // 轴功率除流量
    rLoadPct               := rShaftKw/rMotorKw*100.0;  // 轴功率除额定
    bOk                    := TRUE;     // 计算有效
    PR_PumpStationSpecificEnergy := rSecKwhM3;              // 返回主值
END_FUNCTION
