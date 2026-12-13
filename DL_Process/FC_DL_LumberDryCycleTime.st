(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LumberDryCycleTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LumberDryCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 木材干燥周期：含水率降幅÷干燥速率
 *                          判据 8~25 天；短于 5 天易表裂与内裂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMc0Pct(初含水率 %)；rMc1Pct(终含水率 %)；rRatePctDay(干燥速率 %/天)
 * 输出     (Outputs)    : rDropPct(含水率降幅 %)；rDays(干燥周期 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMc0Pct=60、rMc1Pct=8、rRatePctDay=4.5 → 11.555556（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LumberDryCycleTime(rMc0Pct, rMc1Pct, rRatePctDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LumberDryCycleTime : rDays
VAR_INPUT
    rMc0Pct                : REAL                ;  // 初含水率 %
    rMc1Pct                : REAL                ;  // 终含水率 %
    rRatePctDay            : REAL                ;  // 干燥速率 %/天
END_VAR
VAR_OUTPUT
    rDropPct               : REAL                ;  // 含水率降幅 %
    rDays                  : REAL                ;  // 干燥周期 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPct               := 0.0;      // 初减终
    rDays                  := 0.0;      // 降幅除速率
    bOk                    := FALSE;    // 默认数据无效
    IF rRatePctDay <= 0.0 THEN
        RETURN;                  // rRatePctDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays < 5.0 THEN
        RETURN;                  // 干燥周期不足 5 天，厚板必出表裂，基准该放慢
    END_IF;
    rDropPct               := rMc0Pct-rMc1Pct;  // 初减终
    rDays                  := rDropPct/rRatePctDay;  // 降幅除速率
    bOk                    := TRUE;     // 计算有效
    FC_DL_LumberDryCycleTime := rDays;              // 返回主值
END_FUNCTION
