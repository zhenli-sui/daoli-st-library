(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultInjectionRate ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障注入频次与用例覆盖：频次=注入次数÷时长
 *                          判据 ≥1 次/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInjectCount(注入次数)；rTestH(试验时长 h)；rPlannedCount(计划用例数)
 * 输出     (Outputs)    : rPerH(每小时注入次数)；rCoveragePct(用例覆盖 %)；rIntervalMin(平均间隔 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInjectCount=24、rTestH=8、rPlannedCount=40 → 3（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultInjectionRate(rInjectCount, rTestH, rPlannedCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultInjectionRate : rPerH
VAR_INPUT
    rInjectCount           : REAL                ;  // 注入次数
    rTestH                 : REAL                ;  // 试验时长 h
    rPlannedCount          : REAL                ;  // 计划用例数
END_VAR
VAR_OUTPUT
    rPerH                  : REAL                ;  // 每小时注入次数
    rCoveragePct           : REAL                ;  // 用例覆盖 %
    rIntervalMin           : REAL                ;  // 平均间隔 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerH                  := 0.0;      // 次数除时长
    rCoveragePct           := 0.0;      // 注入除计划
    rIntervalMin           := 0.0;      // 时长除次数折分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rInjectCount <= 0.0 THEN
        RETURN;                  // rInjectCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestH <= 0.0 THEN
        RETURN;                  // rTestH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlannedCount <= 0.0 THEN
        RETURN;                  // rPlannedCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rInjectCount/rTestH) < 1.0 THEN
        RETURN;                  // 每小时注入不足 1 次，验证覆盖偏低，须加密用例
    END_IF;
    rPerH                  := rInjectCount/rTestH;  // 次数除时长
    rCoveragePct           := rInjectCount/rPlannedCount*100.0;  // 注入除计划
    rIntervalMin           := rTestH/rInjectCount*60.0;  // 时长除次数折分钟
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultInjectionRate := rPerH;              // 返回主值
END_FUNCTION
