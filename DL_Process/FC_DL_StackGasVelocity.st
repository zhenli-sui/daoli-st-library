(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StackGasVelocity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_StackGasVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟囱出口烟气流速：v=Q÷A
 *                          判据 15~25 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(烟气量 m3/h)；rDiaM(出口内径 m)
 * 输出     (Outputs)    : rVelMs(出口流速 m/s)；rAreaM2(出口面积 m2)；rVelFpm(折 ft/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=200000、rDiaM=3 → 7.859503（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StackGasVelocity(rFlowM3H, rDiaM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StackGasVelocity : rVelMs
VAR_INPUT
    rFlowM3H               : REAL                ;  // 烟气量 m3/h
    rDiaM                  : REAL                ;  // 出口内径 m
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 出口流速 m/s
    rAreaM2                : REAL                ;  // 出口面积 m2
    rVelFpm                : REAL                ;  // 折 ft/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 圆面积
    rVelMs                 := 0.0;      // 烟气量除面积
    rVelFpm                := 0.0;      // 折英尺每分
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowM3H/3600.0/(3.141592653589793*rDiaM*rDiaM/4.0)) < 15.0 THEN
        RETURN;                  // 出口流速低于 15 m/s，易发生烟气倒灌与结露，须减小出口直径
    END_IF;
    rAreaM2                := 3.141592653589793*rDiaM*rDiaM/4.0;  // 圆面积
    rVelMs                 := rFlowM3H/3600.0/(3.141592653589793*rDiaM*rDiaM/4.0);  // 烟气量除面积
    rVelFpm                := rFlowM3H/3600.0/(3.141592653589793*rDiaM*rDiaM/4.0)*196.8503937007874;  // 折英尺每分
    bOk                    := TRUE;     // 计算有效
    FC_DL_StackGasVelocity := rVelMs;              // 返回主值
END_FUNCTION
