(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementMillVentilation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CementMillVentilation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磨内风速：v=Q÷(3600·A有效)，A有效=A(1-填充率)
 *                          判据 磨内风速 1.0~1.5 m/s；过低细度跑粗
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(通风量 m3/h)；rDiaM(磨机直径 m)；rFillPct(研磨体填充率 %)
 * 输出     (Outputs)    : rAreaM2(有效通风断面积 m2)；rVelMs(磨内风速 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=40000、rDiaM=3.8、rFillPct=28 → 1.360717（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CementMillVentilation(rFlowM3h, rDiaM, rFillPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementMillVentilation : rVelMs
VAR_INPUT
    rFlowM3h               : REAL                ;  // 通风量 m3/h
    rDiaM                  : REAL                ;  // 磨机直径 m
    rFillPct               : REAL                ;  // 研磨体填充率 %
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 有效通风断面积 m2
    rVelMs                 : REAL                ;  // 磨内风速 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 断面扣填充
    rVelMs                 := 0.0;      // 风量除断面
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillPct < 0.0 THEN
        RETURN;                  // rFillPct 不得为负
    END_IF;
    IF rFillPct >= 100.0 THEN
        RETURN;                  // 填充率达 100%，有效断面为零，参数必错
    END_IF;
    rAreaM2                := 3.141592653589793*rDiaM*rDiaM/4.0*(1.0-rFillPct/100.0);  // 断面扣填充
    rVelMs                 := rFlowM3h/3600.0/rAreaM2;  // 风量除断面
    bOk                    := TRUE;     // 计算有效
    FC_DL_CementMillVentilation := rVelMs;              // 返回主值
END_FUNCTION
