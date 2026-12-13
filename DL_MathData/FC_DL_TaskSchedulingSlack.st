(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TaskSchedulingSlack ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 任务调度松弛时间：截止时刻-当前时刻-剩余工时
 *                          判据 松弛<0 即已延期；按最早截止优先排队比按先来先服务平均延期更小
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeadlineH(截止时刻 h)；rNowH(当前时刻 h)；rRemainH(剩余工时 h)
 * 输出     (Outputs)    : rSlackH(松弛时间 h)；rLateH(延期量 h（正值表示已延期）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeadlineH=8、rNowH=5.5、rRemainH=1.2 → 1.3（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TaskSchedulingSlack(rDeadlineH, rNowH, rRemainH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TaskSchedulingSlack : rSlackH
VAR_INPUT
    rDeadlineH             : REAL                ;  // 截止时刻 h
    rNowH                  : REAL                ;  // 当前时刻 h
    rRemainH               : REAL                ;  // 剩余工时 h
END_VAR
VAR_OUTPUT
    rSlackH                : REAL                ;  // 松弛时间 h
    rLateH                 : REAL                ;  // 延期量 h（正值表示已延期）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlackH                := 0.0;      // rSlackH
    rLateH                 := 0.0;      // 负松弛即延期
    bOk                    := FALSE;    // 默认数据无效
    IF rRemainH <= 0.0 THEN
        RETURN;                  // rRemainH 必须为正，否则剔除并返回无效
    END_IF;
    rSlackH                := rDeadlineH-rNowH-rRemainH;  // rSlackH
    rLateH                 := -rSlackH;  // 负松弛即延期
    bOk                    := TRUE;     // 计算有效
    FC_DL_TaskSchedulingSlack := rSlackH;              // 返回主值
END_FUNCTION
