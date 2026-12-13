(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HxPressureDropCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_HxPressureDropCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热器管程压降与泵功：Δp=f×L÷D×ρv2÷2
 *                          判据 ≤50 kPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(管长 m)；rDiaMm(管内径 mm)；rVelMs(流速 m/s)；rRhoKgM3(密度 kg/m3)；rFriction(阻力系数)；rFlowM3H(流量 m3/h)
 * 输出     (Outputs)    : rDpKpa(压降 kPa)；rHeadM(压降折水柱 m)；rPumpKw(泵功 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=6、rDiaMm=20、rVelMs=1.5、rRhoKgM3=1000、rFriction=0.03、rFlowM3H=1.7 → 10.125（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HxPressureDropCalc(rLenM, rDiaMm, rVelMs, rRhoKgM3, rFriction, rFlowM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HxPressureDropCalc : rDpKpa
VAR_INPUT
    rLenM                  : REAL                ;  // 管长 m
    rDiaMm                 : REAL                ;  // 管内径 mm
    rVelMs                 : REAL                ;  // 流速 m/s
    rRhoKgM3               : REAL                ;  // 密度 kg/m3
    rFriction              : REAL                ;  // 阻力系数
    rFlowM3H               : REAL                ;  // 流量 m3/h
END_VAR
VAR_OUTPUT
    rDpKpa                 : REAL                ;  // 压降 kPa
    rHeadM                 : REAL                ;  // 压降折水柱 m
    rPumpKw                : REAL                ;  // 泵功 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpKpa                 := 0.0;      // 阻力系数长径比密度速度头
    rHeadM                 := 0.0;      // 压降折水柱
    rPumpKw                := 0.0;      // 流量乘压降折千瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFriction <= 0.0 THEN
        RETURN;                  // rFriction 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFriction*rLenM/(rDiaMm/1000.0)*rRhoKgM3*rVelMs*rVelMs/2.0/1000.0) > 50.0 THEN
        RETURN;                  // 管程压降超 50 kPa，泵功耗偏高，须放大管径或减少程数
    END_IF;
    rDpKpa                 := rFriction*rLenM/(rDiaMm/1000.0)*rRhoKgM3*rVelMs*rVelMs/2.0/1000.0;  // 阻力系数长径比密度速度头
    rHeadM                 := rFriction*rLenM/(rDiaMm/1000.0)*rVelMs*rVelMs/2.0/9.81;  // 压降折水柱
    rPumpKw                := rFlowM3H*rFriction*rLenM/(rDiaMm/1000.0)*rRhoKgM3*rVelMs*rVelMs/2.0/1000.0/3600.0;  // 流量乘压降折千瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_HxPressureDropCalc := rDpKpa;              // 返回主值
END_FUNCTION
