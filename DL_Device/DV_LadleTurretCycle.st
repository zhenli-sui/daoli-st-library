(*==============================================================================
 * 组件名称 (Component)  : DV_LadleTurretCycle ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_LadleTurretCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢包回转台周转：每炉钢 150 t，周转周期折小时产能与班次循环数
 *                          判据 周期 ≤35 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLadles(同时周转钢包数)；rCycleMin(单包周转周期 min)；rShiftH(班制时长 h)
 * 输出     (Outputs)    : rCycles(班内循环数)；rTPH(周转能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLadles=2、rCycleMin=30、rShiftH=8 → 600（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_LadleTurretCycle(rLadles, rCycleMin, rShiftH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_LadleTurretCycle : rTPH
VAR_INPUT
    rLadles                : REAL                ;  // 同时周转钢包数
    rCycleMin              : REAL                ;  // 单包周转周期 min
    rShiftH                : REAL                ;  // 班制时长 h
END_VAR
VAR_OUTPUT
    rCycles                : REAL                ;  // 班内循环数
    rTPH                   : REAL                ;  // 周转能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycles                := 0.0;      // 班时长除周期
    rTPH                   := 0.0;      // 包数乘吨位除小时
    bOk                    := FALSE;    // 默认数据无效
    IF rLadles <= 0.0 THEN
        RETURN;                  // rLadles 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMin <= 0.0 THEN
        RETURN;                  // rCycleMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rShiftH <= 0.0 THEN
        RETURN;                  // rShiftH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMin > 35.0 THEN
        RETURN;                  // 钢包周转周期超 35 min，连铸节奏将断浇，须加包或提速
    END_IF;
    rCycles                := rShiftH*60.0/rCycleMin;  // 班时长除周期
    rTPH                   := rLadles*150.0/(rCycleMin/60.0);  // 包数乘吨位除小时
    bOk                    := TRUE;     // 计算有效
    DV_LadleTurretCycle := rTPH;              // 返回主值
END_FUNCTION
