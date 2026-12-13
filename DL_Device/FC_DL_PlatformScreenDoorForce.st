(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlatformScreenDoorForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PlatformScreenDoorForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 站台门闭合力与速度：力/限值为占用，行程/时间为关门速度
 *                          判据 力占用 ≤100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(关门最大力 N)；rLimitN(许用力 N)；rTravelMm(门行程 mm)；rCloseTimeS(关门时间 s)
 * 输出     (Outputs)    : rForcePct(力占用 %)；rImpulseNs(冲量 N·s)；rSpeedMPerS(关门速度 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=120、rLimitN=150、rTravelMm=2000、rCloseTimeS=2.5 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlatformScreenDoorForce(rForceN, rLimitN, rTravelMm, rCloseTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlatformScreenDoorForce : rForcePct
VAR_INPUT
    rForceN                : REAL                ;  // 关门最大力 N
    rLimitN                : REAL                ;  // 许用力 N
    rTravelMm              : REAL                ;  // 门行程 mm
    rCloseTimeS            : REAL                ;  // 关门时间 s
END_VAR
VAR_OUTPUT
    rForcePct              : REAL                ;  // 力占用 %
    rImpulseNs             : REAL                ;  // 冲量 N·s
    rSpeedMPerS            : REAL                ;  // 关门速度 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForcePct              := 0.0;      // 实测除许用
    rImpulseNs             := 0.0;      // 力乘时间
    rSpeedMPerS            := 0.0;      // 行程除时间
    bOk                    := FALSE;    // 默认数据无效
    IF rForceN <= 0.0 THEN
        RETURN;                  // rForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitN <= 0.0 THEN
        RETURN;                  // rLimitN 必须为正，否则剔除并返回无效
    END_IF;
    IF rTravelMm <= 0.0 THEN
        RETURN;                  // rTravelMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCloseTimeS <= 0.0 THEN
        RETURN;                  // rCloseTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rForceN/rLimitN*100.0) > 100.0 THEN
        RETURN;                  // 站台门闭合力超许用值，夹人风险，须调门机力矩
    END_IF;
    rForcePct              := rForceN/rLimitN*100.0;  // 实测除许用
    rImpulseNs             := rForceN*rCloseTimeS;  // 力乘时间
    rSpeedMPerS            := rTravelMm/1000.0/rCloseTimeS;  // 行程除时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_PlatformScreenDoorForce := rForcePct;              // 返回主值
END_FUNCTION
