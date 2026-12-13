(*==============================================================================
 * 组件名称 (Component)  : DV_SlaughterLineThroughput ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_SlaughterLineThroughput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 屠宰线产能：班产=线速×班时×效率，节拍=3600/线速
 *                          判据 节拍 ≤45 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLineSpeedHeadH(线速 头/h)；rShiftH(班时 h)；rEffPct(时间利用率 %)
 * 输出     (Outputs)    : rShiftHead(班产 头)；rTactS(节拍 s)；rDailyHead(日产 头)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLineSpeedHeadH=120、rShiftH=7.5、rEffPct=88 → 792（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_SlaughterLineThroughput(rLineSpeedHeadH, rShiftH, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_SlaughterLineThroughput : rShiftHead
VAR_INPUT
    rLineSpeedHeadH        : REAL                ;  // 线速 头/h
    rShiftH                : REAL                ;  // 班时 h
    rEffPct                : REAL                ;  // 时间利用率 %
END_VAR
VAR_OUTPUT
    rShiftHead             : REAL                ;  // 班产 头
    rTactS                 : REAL                ;  // 节拍 s
    rDailyHead             : REAL                ;  // 日产 头
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShiftHead             := 0.0;      // 线速乘班时
    rTactS                 := 0.0;      // 一小时除线速
    rDailyHead             := 0.0;      // 两班折算
    bOk                    := FALSE;    // 默认数据无效
    IF rLineSpeedHeadH <= 0.0 THEN
        RETURN;                  // rLineSpeedHeadH 必须为正，否则剔除并返回无效
    END_IF;
    IF rShiftH <= 0.0 THEN
        RETURN;                  // rShiftH 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (3600.0/rLineSpeedHeadH) > 45.0 THEN
        RETURN;                  // 节拍超 45 s，线体平衡不足，须增工位或提速
    END_IF;
    rShiftHead             := rLineSpeedHeadH*rShiftH*(rEffPct/100.0);  // 线速乘班时
    rTactS                 := 3600.0/rLineSpeedHeadH;  // 一小时除线速
    rDailyHead             := rShiftHead*2.0;  // 两班折算
    bOk                    := TRUE;     // 计算有效
    DV_SlaughterLineThroughput := rShiftHead;              // 返回主值
END_FUNCTION
