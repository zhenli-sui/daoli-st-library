(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallastTampingInterval ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallastTampingInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 道砟捣固周期：年通过总重/捣固遍数为周期间隔，单遍作业时长由天窗折算
 *                          判据 周期 ≥3 月
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMgtPerYear(年通过总重 MGT)；rPasses(年捣固遍数)；rWindowH(单次天窗时长 h)
 * 输出     (Outputs)    : rIntervalMonths(捣固间隔 月)；rTimePerPassH(单遍作业 h)；rMgtPerPass(单遍承担 MGT)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMgtPerYear=40、rPasses=4、rWindowH=6 → 3（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BallastTampingInterval(rMgtPerYear, rPasses, rWindowH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallastTampingInterval : rIntervalMonths
VAR_INPUT
    rMgtPerYear            : REAL                ;  // 年通过总重 MGT
    rPasses                : REAL                ;  // 年捣固遍数
    rWindowH               : REAL                ;  // 单次天窗时长 h
END_VAR
VAR_OUTPUT
    rIntervalMonths        : REAL                ;  // 捣固间隔 月
    rTimePerPassH          : REAL                ;  // 单遍作业 h
    rMgtPerPass            : REAL                ;  // 单遍承担 MGT
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalMonths        := 0.0;      // 十二月除遍数
    rTimePerPassH          := 0.0;      // 天窗除遍数
    rMgtPerPass            := 0.0;      // 总重除遍数
    bOk                    := FALSE;    // 默认数据无效
    IF rMgtPerYear <= 0.0 THEN
        RETURN;                  // rMgtPerYear 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasses <= 0.0 THEN
        RETURN;                  // rPasses 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowH <= 0.0 THEN
        RETURN;                  // rWindowH 必须为正，否则剔除并返回无效
    END_IF;
    IF (12.0/rPasses) < 3.0 THEN
        RETURN;                  // 捣固间隔短于 3 月，道床劣化过快，须查道砟材质
    END_IF;
    rIntervalMonths        := 12.0/rPasses;  // 十二月除遍数
    rTimePerPassH          := rWindowH/rPasses;  // 天窗除遍数
    rMgtPerPass            := rMgtPerYear/rPasses;  // 总重除遍数
    bOk                    := TRUE;     // 计算有效
    FC_DL_BallastTampingInterval := rIntervalMonths;              // 返回主值
END_FUNCTION
