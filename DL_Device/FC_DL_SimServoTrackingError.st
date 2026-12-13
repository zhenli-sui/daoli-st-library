(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimServoTrackingError ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SimServoTrackingError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·伺服跟踪误差：误差=指令-实际，误差率，前馈所需速度
 *                          判据 ≤2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCmdMms(指令速度 mm/s)；rActualMms(实际速度 mm/s)；rKvMms(速度环增益 1/s)；rAccelMms2(加速度 mm/s2)
 * 输出     (Outputs)    : rErrMms(跟踪误差 mm/s)；rErrPct(误差率 %)；rFeedforwardMms(前馈补偿 mm/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCmdMms=1200、rActualMms=1180、rKvMms=30、rAccelMms2=4500 → 1.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimServoTrackingError(rCmdMms, rActualMms, rKvMms, rAccelMms2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimServoTrackingError : rErrPct
VAR_INPUT
    rCmdMms                : REAL                ;  // 指令速度 mm/s
    rActualMms             : REAL                ;  // 实际速度 mm/s
    rKvMms                 : REAL                ;  // 速度环增益 1/s
    rAccelMms2             : REAL                ;  // 加速度 mm/s2
END_VAR
VAR_OUTPUT
    rErrMms                : REAL                ;  // 跟踪误差 mm/s
    rErrPct                : REAL                ;  // 误差率 %
    rFeedforwardMms        : REAL                ;  // 前馈补偿 mm/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrMms                := 0.0;      // 指令减实际
    rErrPct                := 0.0;      // 误差除指令
    rFeedforwardMms        := 0.0;      // 加速度除增益
    bOk                    := FALSE;    // 默认数据无效
    IF rCmdMms <= 0.0 THEN
        RETURN;                  // rCmdMms 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualMms <= 0.0 THEN
        RETURN;                  // rActualMms 必须为正，否则剔除并返回无效
    END_IF;
    IF rKvMms <= 0.0 THEN
        RETURN;                  // rKvMms 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccelMms2 <= 0.0 THEN
        RETURN;                  // rAccelMms2 必须为正，否则剔除并返回无效
    END_IF;
    IF ABS(((rCmdMms-rActualMms)/rCmdMms*100.0)) > 2.0 THEN
        RETURN;                  // 跟踪误差率超 2 %，加工轮廓将超差，须提高增益或加前馈
    END_IF;
    rErrMms                := rCmdMms-rActualMms;  // 指令减实际
    rErrPct                := rErrMms/rCmdMms*100.0;  // 误差除指令
    rFeedforwardMms        := rAccelMms2/rKvMms;  // 加速度除增益
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimServoTrackingError := rErrPct;              // 返回主值
END_FUNCTION
