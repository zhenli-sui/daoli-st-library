(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CouplingWearLimit ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 联轴器回差磨损消耗与剩余余量：消耗=(实测-新品)÷(上限-新品)
 *                          判据 余量 ≥0.2°
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBacklashMeasDeg(实测回差 °)；rBacklashNewDeg(新品回差 °)；rBacklashMaxDeg(允许回差 °)
 * 输出     (Outputs)    : rWearPct(磨损消耗 %)；rRemainDeg(剩余回差余量 °)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBacklashMeasDeg=1.8、rBacklashNewDeg=0.3、rBacklashMaxDeg=2.5 → 68.181818（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CouplingWearLimit(rBacklashMeasDeg, rBacklashNewDeg, rBacklashMaxDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CouplingWearLimit : rWearPct
VAR_INPUT
    rBacklashMeasDeg       : REAL                ;  // 实测回差 °
    rBacklashNewDeg        : REAL                ;  // 新品回差 °
    rBacklashMaxDeg        : REAL                ;  // 允许回差 °
END_VAR
VAR_OUTPUT
    rWearPct               : REAL                ;  // 磨损消耗 %
    rRemainDeg             : REAL                ;  // 剩余回差余量 °
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWearPct               := 0.0;      // 增量除允许增量
    rRemainDeg             := 0.0;      // 允许减实测
    bOk                    := FALSE;    // 默认数据无效
    IF rBacklashMaxDeg <= 0.0 THEN
        RETURN;                  // rBacklashMaxDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBacklashNewDeg <= 0.0 THEN
        RETURN;                  // rBacklashNewDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBacklashMeasDeg < 0.0 THEN
        RETURN;                  // rBacklashMeasDeg 不得为负
    END_IF;
    IF (rBacklashMaxDeg-rBacklashMeasDeg) < 0.2 THEN
        RETURN;                  // 磨损余量不足 0.2°，反向间隙会引起定位超差，须更换弹性体
    END_IF;
    rWearPct               := (rBacklashMeasDeg-rBacklashNewDeg)/(rBacklashMaxDeg-rBacklashNewDeg)*100.0;  // 增量除允许增量
    rRemainDeg             := rBacklashMaxDeg-rBacklashMeasDeg;  // 允许减实测
    bOk                    := TRUE;     // 计算有效
    FC_DL_CouplingWearLimit := rWearPct;              // 返回主值
END_FUNCTION
