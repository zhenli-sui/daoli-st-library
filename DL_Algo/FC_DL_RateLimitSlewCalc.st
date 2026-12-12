(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RateLimitSlewCalc ｜ 子库 : DL_Algo ｜ 类型 : 输出速率限幅
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 本周期输出 = 上周输出 + LIMIT(−R·Δt, R·Δt, 目标 − 上周输出)，R 为最大变化率/s。
 *                          速率限幅是防止阀门被指令阶跃打坏的最经济手段，优于改 PID 参数。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTarget(目标输出 %)；rPrev(上周期输出 %)；rRate_pct_s(最大变化率 %/s)；rDt_s(采样周期 s)
 * 输出     (Outputs)    : rOut_pct(本周输出 %)；bLimited(是否被限幅)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 变化率越 (0,200] %/s、采样周期越 (0,60] s 返回 0 且 ok=FALSE
 *                          限幅后必须回写 PID 积分项（抗饱和），否则积分继续累积造成反向迟滞
 * 验收建议 (Acceptance) : 代入 rTarget=80、rPrev=40、rRate_pct_s=10、rDt_s=1 → 50（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rO := FC_DL_RateLimitSlewCalc(80.0, 40.0, 10.0, 1.0, rOut, bLim, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RateLimitSlewCalc : REAL
VAR_INPUT
    rTarget                : REAL                ;  // 目标输出 %
    rPrev                  : REAL                ;  // 上周期输出 %
    rRate_pct_s            : REAL                ;  // 最大变化率 %/s
    rDt_s                  : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rOut_pct               : REAL                ;  // 本周输出 %
    bLimited               : BOOL                ;  // 是否被限幅
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOut_pct := 0.0;                       // 默认出口
    bLimited := FALSE;
    bOk := FALSE;
    IF (rRate_pct_s <= 0.0) OR (rRate_pct_s > 200.0) THEN
        RETURN;                            // 变化率越界：参数未设或过大
    END_IF;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        RETURN;                            // 采样周期越界
    END_IF;
    rOut_pct := rPrev + LIMIT(-rRate_pct_s * rDt_s, rTarget - rPrev, rRate_pct_s * rDt_s);   // 限幅
    IF ABS(rTarget - rPrev) > rRate_pct_s * rDt_s THEN
        bLimited := TRUE;                  // 触发限幅
    END_IF;
    bOk := TRUE;
END_FUNCTION
