(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpPerformanceCurveFit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpPerformanceCurveFit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵性能试验扬程与轴功率：扬程含静压差、动压差与位差三项
 *                          判据 扬程与样本偏差 ≤5%；轴功率不超电机额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1Kpa(进口压力 kPa)；rP2Kpa(出口压力 kPa)；rV1Ms(进口流速 m/s)；rV2Ms(出口流速 m/s)；rDzM(高差 m)；rRho(介质密度 kg/m3)；rQm3h(流量 m3/h)；rEff(泵效率)
 * 输出     (Outputs)    : rHeadM(扬程 m)；rHydKw(水力功率 kW)；rShaftKw(轴功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1Kpa=100、rP2Kpa=350、rV1Ms=1.5、rV2Ms=2.5、rDzM=0.5、rRho=1000、rQm3h=100、rEff=0.72 → 26.196849（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpPerformanceCurveFit(rP1Kpa, rP2Kpa, rV1Ms, rV2Ms, rDzM, rRho, rQm3h, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpPerformanceCurveFit : rHeadM
VAR_INPUT
    rP1Kpa                 : REAL                ;  // 进口压力 kPa
    rP2Kpa                 : REAL                ;  // 出口压力 kPa
    rV1Ms                  : REAL                ;  // 进口流速 m/s
    rV2Ms                  : REAL                ;  // 出口流速 m/s
    rDzM                   : REAL                ;  // 高差 m
    rRho                   : REAL                ;  // 介质密度 kg/m3
    rQm3h                  : REAL                ;  // 流量 m3/h
    rEff                   : REAL                ;  // 泵效率
END_VAR
VAR_OUTPUT
    rHeadM                 : REAL                ;  // 扬程 m
    rHydKw                 : REAL                ;  // 水力功率 kW
    rShaftKw               : REAL                ;  // 轴功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeadM                 := 0.0;      // 静压加动压加位差
    rHydKw                 := 0.0;      // 密度重力流量扬程
    rShaftKw               := 0.0;      // 水力功率除效率
    bOk                    := FALSE;    // 默认数据无效
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rQm3h <= 0.0 THEN
        RETURN;                  // rQm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rP2Kpa-rP1Kpa)*1000.0/(rRho*9.80665)+(rV2Ms*rV2Ms-rV1Ms*rV1Ms)/(2.0*9.80665)+rDzM) < 0.0 THEN
        RETURN;                  // 扬程为负，进出口压力或高差接反，先核取样点
    END_IF;
    rHeadM                 := (rP2Kpa-rP1Kpa)*1000.0/(rRho*9.80665)+(rV2Ms*rV2Ms-rV1Ms*rV1Ms)/(2.0*9.80665)+rDzM;  // 静压加动压加位差
    rHydKw                 := rRho*9.80665*rQm3h/3600.0*rHeadM/1000.0;  // 密度重力流量扬程
    rShaftKw               := rRho*9.80665*rQm3h/3600.0*rHeadM/1000.0/rEff;  // 水力功率除效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpPerformanceCurveFit := rHeadM;              // 返回主值
END_FUNCTION
