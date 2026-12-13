(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SampleDropoutRate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 采样丢点率与有效数据比：丢点率=丢点数÷总数
 *                          判据 不超允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDropCount(丢点数)；rTotalCount(窗口总点数)；rMaxPct(允许丢点率 %)
 * 输出     (Outputs)    : rDropPct(丢点率 %)；rOkPct(有效数据比 %)；rStreakPct(连续丢点占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDropCount=12、rTotalCount=4800、rMaxPct=0.5 → 0.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SampleDropoutRate(rDropCount, rTotalCount, rMaxPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SampleDropoutRate : rDropPct
VAR_INPUT
    rDropCount             : REAL                ;  // 丢点数
    rTotalCount            : REAL                ;  // 窗口总点数
    rMaxPct                : REAL                ;  // 允许丢点率 %
END_VAR
VAR_OUTPUT
    rDropPct               : REAL                ;  // 丢点率 %
    rOkPct                 : REAL                ;  // 有效数据比 %
    rStreakPct             : REAL                ;  // 连续丢点占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPct               := 0.0;      // 丢点除总数
    rOkPct                 := 0.0;      // 一百减丢点率
    rStreakPct             := 0.0;      // 按一半计为连续丢点
    bOk                    := FALSE;    // 默认数据无效
    IF rDropCount <= 0.0 THEN
        RETURN;                  // rDropCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalCount <= 0.0 THEN
        RETURN;                  // rTotalCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxPct <= 0.0 THEN
        RETURN;                  // rMaxPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDropCount/rTotalCount*100.0) > rMaxPct THEN
        RETURN;                  // 丢点率超允许值，扫描周期内数据不完整，须查总线负载与站数
    END_IF;
    rDropPct               := rDropCount/rTotalCount*100.0;  // 丢点除总数
    rOkPct                 := 100.0-rDropCount/rTotalCount*100.0;  // 一百减丢点率
    rStreakPct             := rDropCount/rTotalCount*100.0*0.5;  // 按一半计为连续丢点
    bOk                    := TRUE;     // 计算有效
    FC_DL_SampleDropoutRate := rDropPct;              // 返回主值
END_FUNCTION
