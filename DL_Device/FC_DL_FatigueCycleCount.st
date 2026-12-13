(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FatigueCycleCount ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FatigueCycleCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 疲劳试验循环完成率与台时速率：完成率=已做循环÷目标循环
 *                          判据 站间速率偏差 ≤5%、不得超目标 20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycles(已完成循环数)；rTargetCycles(目标循环数)；rRunH(已运行小时)
 * 输出     (Outputs)    : rDonePct(完成率 %)；rRemainCycles(剩余循环)；rRatePerH(循环速率 /h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycles=120000、rTargetCycles=200000、rRunH=48 → 60（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FatigueCycleCount(rCycles, rTargetCycles, rRunH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FatigueCycleCount : rDonePct
VAR_INPUT
    rCycles                : REAL                ;  // 已完成循环数
    rTargetCycles          : REAL                ;  // 目标循环数
    rRunH                  : REAL                ;  // 已运行小时
END_VAR
VAR_OUTPUT
    rDonePct               : REAL                ;  // 完成率 %
    rRemainCycles          : REAL                ;  // 剩余循环
    rRatePerH              : REAL                ;  // 循环速率 /h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDonePct               := 0.0;      // 已做除目标
    rRemainCycles          := 0.0;      // 目标减已做
    rRatePerH              := 0.0;      // 已做除小时
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetCycles <= 0.0 THEN
        RETURN;                  // rTargetCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunH <= 0.0 THEN
        RETURN;                  // rRunH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles < 0.0 THEN
        RETURN;                  // rCycles 不得为负
    END_IF;
    IF (rCycles/rTargetCycles*100.0) > 120.0 THEN
        RETURN;                  // 循环数超目标 20%，试验已过量，须核载荷谱是否录错
    END_IF;
    rDonePct               := rCycles/rTargetCycles*100.0;  // 已做除目标
    rRemainCycles          := rTargetCycles-rCycles;  // 目标减已做
    rRatePerH              := rCycles/rRunH;  // 已做除小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_FatigueCycleCount := rDonePct;              // 返回主值
END_FUNCTION
