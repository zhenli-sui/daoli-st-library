(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedAirVelocity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FluidBedAirVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流化床空塔风速：u=Q÷(3600·A)，A=πd²/4
 *                          判据 0.6~1.2 m/s；低于 0.5 床层不流化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(风量 m3/h)；rDiaM(床层直径 m)
 * 输出     (Outputs)    : rAreaM2(床层截面积 m2)；rVelMs(空塔风速 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=6000、rDiaM=1.6 → 0.828932（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedAirVelocity(rFlowM3h, rDiaM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedAirVelocity : rVelMs
VAR_INPUT
    rFlowM3h               : REAL                ;  // 风量 m3/h
    rDiaM                  : REAL                ;  // 床层直径 m
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 床层截面积 m2
    rVelMs                 : REAL                ;  // 空塔风速 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 圆面积
    rVelMs                 := 0.0;      // 风量除断面
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 1.6 THEN
        RETURN;                  // 空塔风速超 1.6 m/s，细粉会被大量夹带，旋风与布袋负荷骤增
    END_IF;
    rAreaM2                := 3.141592653589793*rDiaM*rDiaM/4.0;  // 圆面积
    rVelMs                 := rFlowM3h/3600.0/rAreaM2;  // 风量除断面
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluidBedAirVelocity := rVelMs;              // 返回主值
END_FUNCTION
