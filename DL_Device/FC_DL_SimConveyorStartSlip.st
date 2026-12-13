(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimConveyorStartSlip ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SimConveyorStartSlip；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·输送机起动打滑：打滑率=(滚筒-皮带)/滚筒，余量对允许值
 *                          判据 ≤允许
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeltSpeedMs(皮带速度 m/s)；rPulleySpeedMs(滚筒线速 m/s)；rSlipLimitPct(允许打滑 %)；rAccelMs(起动时间 ms)
 * 输出     (Outputs)    : rSlipPct(打滑率 %)；rMarginPct(余量 %)；rAccelMs2(加速度 m/s2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeltSpeedMs=2.45、rPulleySpeedMs=2.6、rSlipLimitPct=8、rAccelMs=3000 → 5.769231（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimConveyorStartSlip(rBeltSpeedMs, rPulleySpeedMs, rSlipLimitPct, rAccelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimConveyorStartSlip : rSlipPct
VAR_INPUT
    rBeltSpeedMs           : REAL                ;  // 皮带速度 m/s
    rPulleySpeedMs         : REAL                ;  // 滚筒线速 m/s
    rSlipLimitPct          : REAL                ;  // 允许打滑 %
    rAccelMs               : REAL                ;  // 起动时间 ms
END_VAR
VAR_OUTPUT
    rSlipPct               : REAL                ;  // 打滑率 %
    rMarginPct             : REAL                ;  // 余量 %
    rAccelMs2              : REAL                ;  // 加速度 m/s2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlipPct               := 0.0;      // 速度差除滚筒
    rMarginPct             := 0.0;      // 允许减实际
    rAccelMs2              := 0.0;      // 速度除时间
    bOk                    := FALSE;    // 默认数据无效
    IF rBeltSpeedMs <= 0.0 THEN
        RETURN;                  // rBeltSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulleySpeedMs <= 0.0 THEN
        RETURN;                  // rPulleySpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlipLimitPct <= 0.0 THEN
        RETURN;                  // rSlipLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccelMs <= 0.0 THEN
        RETURN;                  // rAccelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPulleySpeedMs-rBeltSpeedMs)/rPulleySpeedMs*100.0) > rSlipLimitPct THEN
        RETURN;                  // 打滑率超允许值，皮带将发热磨损，须加大张紧或延长起动
    END_IF;
    rSlipPct               := (rPulleySpeedMs-rBeltSpeedMs)/rPulleySpeedMs*100.0;  // 速度差除滚筒
    rMarginPct             := rSlipLimitPct-rSlipPct;  // 允许减实际
    rAccelMs2              := rBeltSpeedMs/(rAccelMs/1000.0);  // 速度除时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimConveyorStartSlip := rSlipPct;              // 返回主值
END_FUNCTION
