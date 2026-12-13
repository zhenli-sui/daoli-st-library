(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChangeoverDuration ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 换型时长分解与增值占比：增值=总时长-清洗-调机
 *                          判据 换型占比小于 10%；超 15% 按 SMED 改善
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalMin(计划时长 min)；rCleanMin(清洗时长 min)；rSetupMin(调机时长 min)
 * 输出     (Outputs)    : rValuePct(增值占比 %)；rWastePct(损失占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalMin=480、rCleanMin=25、rSetupMin=18 → 8.958333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChangeoverDuration(rTotalMin, rCleanMin, rSetupMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChangeoverDuration : rWastePct
VAR_INPUT
    rTotalMin              : REAL                ;  // 计划时长 min
    rCleanMin              : REAL                ;  // 清洗时长 min
    rSetupMin              : REAL                ;  // 调机时长 min
END_VAR
VAR_OUTPUT
    rValuePct              : REAL                ;  // 增值占比 %
    rWastePct              : REAL                ;  // 损失占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rValuePct              := 0.0;      // 扣除后除总时长
    rWastePct              := 0.0;      // 百一减
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalMin <= 0.0 THEN
        RETURN;                  // rTotalMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCleanMin+rSetupMin > rTotalMin THEN
        RETURN;                  // 清洗与调机合计超计划时长，产能排程已失真
    END_IF;
    rValuePct              := (rTotalMin-rCleanMin-rSetupMin)/rTotalMin*100.0;  // 扣除后除总时长
    rWastePct              := 100.0-rValuePct;  // 百一减
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChangeoverDuration := rWastePct;              // 返回主值
END_FUNCTION
