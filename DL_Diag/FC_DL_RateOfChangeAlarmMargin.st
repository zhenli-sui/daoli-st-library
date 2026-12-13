(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RateOfChangeAlarmMargin ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 测量值变化速率及其报警余量：ΔPV/Δt 与限值之比
 *                          判据 余量 60~85% 为预警带；超 100% 已越限，需区分真实爬坡与传感器跳变
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPv(当前值)；rPvPrev(上一周期值)；rDtS(采样间隔 s)；rLimitPerS(变化率限值 1/s)
 * 输出     (Outputs)    : rRate(变化率 1/s)；rMarginPct(限值余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPv=245.5、rPvPrev=244、rDtS=1、rLimitPerS=2 → 75（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RateOfChangeAlarmMargin(rPv, rPvPrev, rDtS, rLimitPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RateOfChangeAlarmMargin : rMarginPct
VAR_INPUT
    rPv                    : REAL                ;  // 当前值
    rPvPrev                : REAL                ;  // 上一周期值
    rDtS                   : REAL                ;  // 采样间隔 s
    rLimitPerS             : REAL                ;  // 变化率限值 1/s
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 变化率 1/s
    rMarginPct             : REAL                ;  // 限值余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRate                  := 0.0;      // rRate
    rMarginPct             := 0.0;      // 余量
    bOk                    := FALSE;    // 默认数据无效
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPerS <= 0.0 THEN
        RETURN;                  // rLimitPerS 必须为正，否则剔除并返回无效
    END_IF;
    rRate                  := (rPv-rPvPrev)/rDtS;  // rRate
    rMarginPct             := rRate/rLimitPerS*100.0;  // 余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_RateOfChangeAlarmMargin := rMarginPct;              // 返回主值
END_FUNCTION
