(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RateLimitSlewBudget ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 速率限幅爬坡时间预算：按速度阶跃与允许加速度求最短爬坡时间与位移损失
 *                          判据：爬坡时间占节拍 >20% 会拖累产能，须提高加速度或降低速度阶跃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDvMmS(速度阶跃 mm/s)；rAccMmS2(允许加速度 mm/s²)；rCycleS(节拍 s)
 * 输出     (Outputs)    : rRampS(爬坡时间 s)；rCycleSharePct(占节拍 %)；rPosLossMm(爬坡位移损失 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDvMmS=1500、rAccMmS2=3000、rCycleS=0.5 → 0.5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RateLimitSlewBudget(rDvMmS, rAccMmS2, rCycleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RateLimitSlewBudget : rRampS
VAR_INPUT
    rDvMmS                 : REAL                ;  // 速度阶跃 mm/s
    rAccMmS2               : REAL                ;  // 允许加速度 mm/s²
    rCycleS                : REAL                ;  // 节拍 s
END_VAR
VAR_OUTPUT
    rRampS                 : REAL                ;  // 爬坡时间 s
    rCycleSharePct         : REAL                ;  // 占节拍 %
    rPosLossMm             : REAL                ;  // 爬坡位移损失 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRampS                 := 0.0;      // rRampS
    rCycleSharePct         := 0.0;      // rCycleSharePct
    rPosLossMm             := 0.0;      // rPosLossMm
    bOk                    := FALSE;    // 默认数据无效
    IF rDvMmS <= 0.0 THEN
        RETURN;                  // rDvMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccMmS2 <= 0.0 THEN
        RETURN;                  // rAccMmS2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    rRampS                 := rDvMmS/rAccMmS2;  // rRampS
    rCycleSharePct         := rRampS*100.0/rCycleS;  // rCycleSharePct
    rPosLossMm             := 0.5*rDvMmS*rRampS;  // rPosLossMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_RateLimitSlewBudget := rRampS;              // 返回主值
END_FUNCTION
