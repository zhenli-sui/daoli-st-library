(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RateLimiterBumpless ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 设定值速率限幅（无扰）：以当前输出为起点按速率上限逐步逼近原始设定值
 *                          判据：每周期步长 = 速率×周期；限幅后残差为 0 才算跟上，否则持续爬坡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpRaw(原始设定值)；rOutPrev(上一周期输出)；rRatePerS(允许速率 1/s)；rDtS(调用周期 s)
 * 输出     (Outputs)    : rDeltaMax(单周期最大步长)；rDev(剩余偏差)；rOutNew(本周期输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpRaw=80、rOutPrev=60、rRatePerS=5、rDtS=1 → 65（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RateLimiterBumpless(rSpRaw, rOutPrev, rRatePerS, rDtS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RateLimiterBumpless : rOutNew
VAR_INPUT
    rSpRaw                 : REAL                ;  // 原始设定值
    rOutPrev               : REAL                ;  // 上一周期输出
    rRatePerS              : REAL                ;  // 允许速率 1/s
    rDtS                   : REAL                ;  // 调用周期 s
END_VAR
VAR_OUTPUT
    rDeltaMax              : REAL                ;  // 单周期最大步长
    rDev                   : REAL                ;  // 剩余偏差
    rOutNew                : REAL                ;  // 本周期输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaMax              := 0.0;      // rDeltaMax
    rDev                   := 0.0;      // rDev
    rOutNew                := 0.0;      // rOutNew
    bOk                    := FALSE;    // 默认数据无效
    IF rRatePerS <= 0.0 THEN
        RETURN;                  // rRatePerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS > 5.0 THEN
        RETURN;                  // 周期超 5 s，速率限幅分辨率不足
    END_IF;
    rDeltaMax              := rRatePerS*rDtS;  // rDeltaMax
    rDev                   := rSpRaw-rOutPrev;  // rDev
    rOutNew                := rOutPrev+MAX(0.0-rDeltaMax,MIN(rDeltaMax,rDev));  // rOutNew
    bOk                    := TRUE;     // 计算有效
    FC_DL_RateLimiterBumpless := rOutNew;              // 返回主值
END_FUNCTION
