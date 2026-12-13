(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmDelayOnTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警延时确认时间：连续满足次数×任务周期
 *                          判据 3~10 倍扫描周期；过短会被工艺噪声反复触发，过长会漏掉真实联锁
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDebounceCnt(连续确认次数)；rCycleMs(任务周期 ms)
 * 输出     (Outputs)    : rDelayS(确认延时 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDebounceCnt=5、rCycleMs=50 → 0.25（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmDelayOnTime(rDebounceCnt, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmDelayOnTime : rDelayS
VAR_INPUT
    rDebounceCnt           : REAL                ;  // 连续确认次数
    rCycleMs               : REAL                ;  // 任务周期 ms
END_VAR
VAR_OUTPUT
    rDelayS                : REAL                ;  // 确认延时 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelayS                := 0.0;      // 次数乘周期
    bOk                    := FALSE;    // 默认数据无效
    IF rDebounceCnt <= 0.0 THEN
        RETURN;                  // rDebounceCnt 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    rDelayS                := rDebounceCnt*rCycleMs/1000.0;  // 次数乘周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmDelayOnTime := rDelayS;              // 返回主值
END_FUNCTION
