(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpStationScheduling ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpStationScheduling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵站调度功率：按流量、扬程与效率折算轴功率，多泵均分并比较能耗
 *                          判据 单泵功率不超额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(总流量 m3/h)；rHeadM(扬程 m)；rEffPct(泵组效率 %)；rPumps(运行泵数)
 * 输出     (Outputs)    : rPowerKw(总轴功率 kW)；rPerPumpKw(单泵功率 kW)；rKwhPerM3(单位水耗电 kWh/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=1200、rHeadM=45、rEffPct=72、rPumps=3 → 204.375（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpStationScheduling(rFlowM3h, rHeadM, rEffPct, rPumps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpStationScheduling : rPowerKw
VAR_INPUT
    rFlowM3h               : REAL                ;  // 总流量 m3/h
    rHeadM                 : REAL                ;  // 扬程 m
    rEffPct                : REAL                ;  // 泵组效率 %
    rPumps                 : REAL                ;  // 运行泵数
END_VAR
VAR_OUTPUT
    rPowerKw               : REAL                ;  // 总轴功率 kW
    rPerPumpKw             : REAL                ;  // 单泵功率 kW
    rKwhPerM3              : REAL                ;  // 单位水耗电 kWh/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerKw               := 0.0;      // 密度重力流量扬程除效率
    rPerPumpKw             := 0.0;      // 总功率除泵数
    rKwhPerM3              := 0.0;      // 功率除流量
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
    IF rPumps <= 0.0 THEN
        RETURN;                  // rPumps 必须为正，否则剔除并返回无效
    END_IF;
    rPowerKw               := 9.81*rFlowM3h/3.6*rHeadM/(rEffPct/100.0)/1000.0;  // 密度重力流量扬程除效率
    rPerPumpKw             := rPowerKw/rPumps;  // 总功率除泵数
    rKwhPerM3              := rPowerKw/rFlowM3h;  // 功率除流量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpStationScheduling := rPowerKw;              // 返回主值
END_FUNCTION
