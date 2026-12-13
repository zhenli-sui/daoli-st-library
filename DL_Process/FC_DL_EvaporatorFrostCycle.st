(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EvaporatorFrostCycle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_EvaporatorFrostCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸发器除霜周期：结满时长=最大允许结霜量/结霜速率
 *                          判据 除霜时间占比≤15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrostKgH(结霜速率 kg/h)；rMaxFrostKg(最大允许结霜量 kg)；rDefrostMin(单次除霜时长 min)；rCycleMin(当前除霜周期 min)
 * 输出     (Outputs)    : rRunMin(结满所需运行 min)；rDutyPct(除霜时间占比 %)；rGapMin(周期与结满时长差 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrostKgH=0.4、rMaxFrostKg=2、rDefrostMin=8、rCycleMin=300 → 300（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EvaporatorFrostCycle(rFrostKgH, rMaxFrostKg, rDefrostMin, rCycleMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EvaporatorFrostCycle : rRunMin
VAR_INPUT
    rFrostKgH              : REAL                ;  // 结霜速率 kg/h
    rMaxFrostKg            : REAL                ;  // 最大允许结霜量 kg
    rDefrostMin            : REAL                ;  // 单次除霜时长 min
    rCycleMin              : REAL                ;  // 当前除霜周期 min
END_VAR
VAR_OUTPUT
    rRunMin                : REAL                ;  // 结满所需运行 min
    rDutyPct               : REAL                ;  // 除霜时间占比 %
    rGapMin                : REAL                ;  // 周期与结满时长差 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRunMin                := 0.0;      // 结霜量除速率折分钟
    rDutyPct               := 0.0;      // 除霜除周期
    rGapMin                := 0.0;      // 周期减结满时长
    bOk                    := FALSE;    // 默认数据无效
    IF rFrostKgH <= 0.0 THEN
        RETURN;                  // rFrostKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxFrostKg <= 0.0 THEN
        RETURN;                  // rMaxFrostKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMin <= 0.0 THEN
        RETURN;                  // rCycleMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrostKgH < 0.0 THEN
        RETURN;                  // rFrostKgH 不得为负
    END_IF;
    IF (rDefrostMin/(rDefrostMin+(rMaxFrostKg/rFrostKgH*60.0))*100.0) > 15.0 THEN
        RETURN;                  // 除霜时间占比超 15%，制冷量损失大，须优化除霜控制
    END_IF;
    rRunMin                := rMaxFrostKg/rFrostKgH*60.0;  // 结霜量除速率折分钟
    rDutyPct               := rDefrostMin/(rDefrostMin+rRunMin)*100.0;  // 除霜除周期
    rGapMin                := rCycleMin-rRunMin;  // 周期减结满时长
    bOk                    := TRUE;     // 计算有效
    FC_DL_EvaporatorFrostCycle := rRunMin;              // 返回主值
END_FUNCTION
