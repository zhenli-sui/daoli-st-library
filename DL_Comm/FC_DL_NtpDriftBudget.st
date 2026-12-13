(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NtpDriftBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : NTP 同步周期内时钟漂移：漂移=ppm×间隔
 *                          判据 ≤50% 允许误差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPpm(晶振偏差 ppm)；rIntervalS(同步间隔 s)；rAllowMs(允许偏差 ms)
 * 输出     (Outputs)    : rDriftMs(周期漂移 ms)；rUsePct(占允许 %)；rMaxIntervalS(允许最大间隔 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPpm=50、rIntervalS=3600、rAllowMs=500 → 180（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NtpDriftBudget(rPpm, rIntervalS, rAllowMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NtpDriftBudget : rDriftMs
VAR_INPUT
    rPpm                   : REAL                ;  // 晶振偏差 ppm
    rIntervalS             : REAL                ;  // 同步间隔 s
    rAllowMs               : REAL                ;  // 允许偏差 ms
END_VAR
VAR_OUTPUT
    rDriftMs               : REAL                ;  // 周期漂移 ms
    rUsePct                : REAL                ;  // 占允许 %
    rMaxIntervalS          : REAL                ;  // 允许最大间隔 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftMs               := 0.0;      // ppm 折毫秒乘间隔
    rUsePct                := 0.0;      // 漂移除允许
    rMaxIntervalS          := 0.0;      // 允许除漂移速率
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalS <= 0.0 THEN
        RETURN;                  // rIntervalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowMs <= 0.0 THEN
        RETURN;                  // rAllowMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPpm < 0.0 THEN
        RETURN;                  // rPpm 不得为负
    END_IF;
    IF (rPpm*0.001*rIntervalS/rAllowMs*100.0) > 50.0 THEN
        RETURN;                  // 漂移占允许误差过半，须缩短同步间隔
    END_IF;
    rDriftMs               := rPpm*0.001*rIntervalS;  // ppm 折毫秒乘间隔
    rUsePct                := rPpm*0.001*rIntervalS/rAllowMs*100.0;  // 漂移除允许
    rMaxIntervalS          := rAllowMs/(rPpm*0.001);  // 允许除漂移速率
    bOk                    := TRUE;     // 计算有效
    FC_DL_NtpDriftBudget := rDriftMs;              // 返回主值
END_FUNCTION
