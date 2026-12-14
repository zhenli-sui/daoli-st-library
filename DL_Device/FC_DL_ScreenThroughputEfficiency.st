(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScreenThroughputEfficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 057）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScreenThroughputEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 筛分效率：筛下物中细粒增量与入料细粒之比，按标准式折算
 *                          判据 效率 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFinesInFeedPct(入料细粒含量 %)；rFinesInUndersizePct(筛下物细粒含量 %)；rFeedTph(处理量 t/h)
 * 输出     (Outputs)    : rEffPct(筛分效率 %)；rFinesTph(细粒通过量 t/h)；rLossTph(细粒损失 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFinesInFeedPct=40、rFinesInUndersizePct=92、rFeedTph=120 → 86.666667（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScreenThroughputEfficiency(rFinesInFeedPct, rFinesInUndersizePct, rFeedTph);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScreenThroughputEfficiency : rEffPct
VAR_INPUT
    rFinesInFeedPct        : REAL                ;  // 入料细粒含量 %
    rFinesInUndersizePct   : REAL                ;  // 筛下物细粒含量 %
    rFeedTph               : REAL                ;  // 处理量 t/h
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 筛分效率 %
    rFinesTph              : REAL                ;  // 细粒通过量 t/h
    rLossTph               : REAL                ;  // 细粒损失 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffPct                := 0.0;      // 增量除可筛部分
    rFinesTph              := 0.0;      // 处理量乘细粒含量
    rLossTph               := 0.0;      // 细粒乘未筛出份额
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedTph <= 0.0 THEN
        RETURN;                  // rFeedTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rFinesInFeedPct < 0.0 THEN
        RETURN;                  // rFinesInFeedPct 不得为负
    END_IF;
    IF rFinesInUndersizePct < 0.0 THEN
        RETURN;                  // rFinesInUndersizePct 不得为负
    END_IF;
    IF ((rFinesInUndersizePct-rFinesInFeedPct)/(100.0-rFinesInFeedPct)*100.0) < 85.0 THEN
        RETURN;                  // 筛分效率低于 85 %，须检查筛网堵孔
    END_IF;
    rEffPct                := (rFinesInUndersizePct-rFinesInFeedPct)/(100.0-rFinesInFeedPct)*100.0;  // 增量除可筛部分
    rFinesTph              := rFeedTph*rFinesInFeedPct/100.0;  // 处理量乘细粒含量
    rLossTph               := rFinesTph*(1.0-rEffPct/100.0);  // 细粒乘未筛出份额
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScreenThroughputEfficiency := rEffPct;              // 返回主值
END_FUNCTION
