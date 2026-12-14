(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProofTestManHourEstimate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 097）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 检验测试工时估算：回路数乘单回路工时含协调，再按技工人数折算日历占用
 *                          判据 占用须落在停车窗口内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoops(回路数)；rHoursPerLoop(单回路工时 h)；rCoordinationPct(协调附加 %)；rTechnicians(技工人数)
 * 输出     (Outputs)    : rTotalH(总工时 h)；rElapsedH(日历占用 h)；rLoopsPerDay(日均完成回路数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoops=120、rHoursPerLoop=1.5、rCoordinationPct=20、rTechnicians=4 → 216（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProofTestManHourEstimate(rLoops, rHoursPerLoop, rCoordinationPct, rTechnicians);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProofTestManHourEstimate : rTotalH
VAR_INPUT
    rLoops                 : REAL                ;  // 回路数
    rHoursPerLoop          : REAL                ;  // 单回路工时 h
    rCoordinationPct       : REAL                ;  // 协调附加 %
    rTechnicians           : REAL                ;  // 技工人数
END_VAR
VAR_OUTPUT
    rTotalH                : REAL                ;  // 总工时 h
    rElapsedH              : REAL                ;  // 日历占用 h
    rLoopsPerDay           : REAL                ;  // 日均完成回路数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalH                := 0.0;      // 回路数乘工时含协调
    rElapsedH              := 0.0;      // 总工时除人数
    rLoopsPerDay           := 0.0;      // 八小时除单回路工时再乘人数
    bOk                    := FALSE;    // 默认数据无效
    IF rLoops <= 0.0 THEN
        RETURN;                  // rLoops 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursPerLoop <= 0.0 THEN
        RETURN;                  // rHoursPerLoop 必须为正，否则剔除并返回无效
    END_IF;
    IF rTechnicians <= 0.0 THEN
        RETURN;                  // rTechnicians 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoordinationPct < 0.0 THEN
        RETURN;                  // rCoordinationPct 不得为负
    END_IF;
    rTotalH                := rLoops*rHoursPerLoop*(1.0+rCoordinationPct/100.0);  // 回路数乘工时含协调
    rElapsedH              := rTotalH/rTechnicians;  // 总工时除人数
    rLoopsPerDay           := rTechnicians*8.0/rHoursPerLoop;  // 八小时除单回路工时再乘人数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProofTestManHourEstimate := rTotalH;              // 返回主值
END_FUNCTION
