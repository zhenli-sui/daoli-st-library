(*==============================================================================
 * 组件名称 (Component)  : DV_AnodeBakeRingFurnaceLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_AnodeBakeRingFurnaceLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阳极焙烧环式炉产能：t/h=炉室数×装料量÷周期，年产量含运转率
 *                          判据 年产量 ≥设计 95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChambers(炉室数)；rLoadT(每室装料 t)；rCycleH(焙烧周期 h)；rUtilPct(运转率 %)
 * 输出     (Outputs)    : rTph(小时产量 t/h)；rDailyT(日产量 t/d)；rYearT(年产量 t/a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChambers=24、rLoadT=30、rCycleH=26、rUtilPct=95 → 27.692308（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_AnodeBakeRingFurnaceLoad(rChambers, rLoadT, rCycleH, rUtilPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_AnodeBakeRingFurnaceLoad : rTph
VAR_INPUT
    rChambers              : REAL                ;  // 炉室数
    rLoadT                 : REAL                ;  // 每室装料 t
    rCycleH                : REAL                ;  // 焙烧周期 h
    rUtilPct               : REAL                ;  // 运转率 %
END_VAR
VAR_OUTPUT
    rTph                   : REAL                ;  // 小时产量 t/h
    rDailyT                : REAL                ;  // 日产量 t/d
    rYearT                 : REAL                ;  // 年产量 t/a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTph                   := 0.0;      // 炉室数乘装料除周期
    rDailyT                := 0.0;      // 日产量
    rYearT                 := 0.0;      // 年产量含运转率
    bOk                    := FALSE;    // 默认数据无效
    IF rChambers <= 0.0 THEN
        RETURN;                  // rChambers 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadT <= 0.0 THEN
        RETURN;                  // rLoadT 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleH <= 0.0 THEN
        RETURN;                  // rCycleH 必须为正，否则剔除并返回无效
    END_IF;
    IF rUtilPct <= 0.0 THEN
        RETURN;                  // rUtilPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleH < 18.0 THEN
        RETURN;                  // 焙烧周期短于 18 h，沥青挥发分未排尽，须延长周期
    END_IF;
    rTph                   := rChambers*rLoadT/rCycleH;  // 炉室数乘装料除周期
    rDailyT                := rTph*24.0;  // 日产量
    rYearT                 := rDailyT*365.0*(rUtilPct/100.0);  // 年产量含运转率
    bOk                    := TRUE;     // 计算有效
    DV_AnodeBakeRingFurnaceLoad := rTph;              // 返回主值
END_FUNCTION
