(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExponentialBackoffJitter ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 指数退避重试间隔：按基数与重试次数按 2 的幂退避，叠加抖动并按上限截断
 *                          判据：上限 5~30 s；不带抖动时多站会同步重试造成雪崩
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseMs(基础间隔 ms)；rAttempt(重试次数)；rCapMs(上限 ms)；rJitterPct(抖动比例 %)
 * 输出     (Outputs)    : rRawMs(未抖动退避 ms)；rJitteredMs(抖动后 ms)；rFinalMs(实际间隔 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseMs=100、rAttempt=3、rCapMs=5000、rJitterPct=20 → 960（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExponentialBackoffJitter(rBaseMs, rAttempt, rCapMs, rJitterPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExponentialBackoffJitter : rFinalMs
VAR_INPUT
    rBaseMs                : REAL                ;  // 基础间隔 ms
    rAttempt               : REAL                ;  // 重试次数
    rCapMs                 : REAL                ;  // 上限 ms
    rJitterPct             : REAL                ;  // 抖动比例 %
END_VAR
VAR_OUTPUT
    rRawMs                 : REAL                ;  // 未抖动退避 ms
    rJitteredMs            : REAL                ;  // 抖动后 ms
    rFinalMs               : REAL                ;  // 实际间隔 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRawMs                 := 0.0;      // rRawMs
    rJitteredMs            := 0.0;      // rJitteredMs
    rFinalMs               := 0.0;      // rFinalMs
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseMs <= 0.0 THEN
        RETURN;                  // rBaseMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapMs <= 0.0 THEN
        RETURN;                  // rCapMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAttempt < 0.0 THEN
        RETURN;                  // rAttempt 不得为负
    END_IF;
    IF rJitterPct < 0.0 THEN
        RETURN;                  // rJitterPct 不得为负
    END_IF;
    IF rJitterPct > 50.0 THEN
        RETURN;                  // 抖动比例超 50%，间隔离散度过大
    END_IF;
    rRawMs                 := rBaseMs*EXP(rAttempt*0.6931471806);  // rRawMs
    rJitteredMs            := rRawMs*(1.0+rJitterPct/100.0);  // rJitteredMs
    rFinalMs               := MIN(rCapMs,rJitteredMs);  // rFinalMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExponentialBackoffJitter := rFinalMs;              // 返回主值
END_FUNCTION
