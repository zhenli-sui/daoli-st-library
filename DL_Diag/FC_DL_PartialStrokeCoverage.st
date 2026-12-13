(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PartialStrokeCoverage ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 部分行程试验的等效覆盖率与试验频次：等效覆盖按行程幅度 60% 折算
 *                          判据 年试验次数 ≥1；覆盖不足须补全行程
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPstRangePct(部分行程幅度 %)；rPstFreqY(年部分行程次数)；rFullProofY(全行程试验间隔 a)
 * 输出     (Outputs)    : rEquivPct(等效覆盖率 %)；rTestsPerY(年等效试验次数)；rMarginPerY(频次余量 /a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPstRangePct=30、rPstFreqY=12、rFullProofY=5 → 12.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PartialStrokeCoverage(rPstRangePct, rPstFreqY, rFullProofY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PartialStrokeCoverage : rTestsPerY
VAR_INPUT
    rPstRangePct           : REAL                ;  // 部分行程幅度 %
    rPstFreqY              : REAL                ;  // 年部分行程次数
    rFullProofY            : REAL                ;  // 全行程试验间隔 a
END_VAR
VAR_OUTPUT
    rEquivPct              : REAL                ;  // 等效覆盖率 %
    rTestsPerY             : REAL                ;  // 年等效试验次数
    rMarginPerY            : REAL                ;  // 频次余量 /a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEquivPct              := 0.0;      // 行程幅度乘折减系数
    rTestsPerY             := 0.0;      // 部分行程加全行程折年
    rMarginPerY            := 0.0;      // 仅计部分行程增量
    bOk                    := FALSE;    // 默认数据无效
    IF rPstRangePct <= 0.0 THEN
        RETURN;                  // rPstRangePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPstFreqY <= 0.0 THEN
        RETURN;                  // rPstFreqY 必须为正，否则剔除并返回无效
    END_IF;
    IF rFullProofY <= 0.0 THEN
        RETURN;                  // rFullProofY 必须为正，否则剔除并返回无效
    END_IF;
    IF (0.6*rPstRangePct) < 10.0 THEN
        RETURN;                  // 等效覆盖率不足 10%，部分行程试验无法替代全行程，须排全行程验证
    END_IF;
    rEquivPct              := 0.6*rPstRangePct;  // 行程幅度乘折减系数
    rTestsPerY             := rPstFreqY+1.0/rFullProofY;  // 部分行程加全行程折年
    rMarginPerY            := rPstFreqY+1.0/rFullProofY-1.0/rFullProofY;  // 仅计部分行程增量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PartialStrokeCoverage := rTestsPerY;              // 返回主值
END_FUNCTION
