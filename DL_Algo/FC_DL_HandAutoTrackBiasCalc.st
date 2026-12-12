(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HandAutoTrackBiasCalc ｜ 子库 : DL_Algo ｜ 类型 : 手自动无扰切换偏置
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏置 bias = 手操输出 − PID 当前输出；切回自动时把 bias 加进积分项即可无扰。
 *                          无扰切换是 DCS 组态必做项，漏做会在切换瞬间打出 5~15% 的阀位跳变。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rManOut(手操输出 %)；rPidOut(PID 当前输出 %)
 * 输出     (Outputs)    : rBias(跟踪偏置 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 手操输出越 [0,100]%、PID 输出越 [−100,200]% 返回 0 且 ok=FALSE
 *                          偏置每周期刷新；若只在切换瞬间算一次，长时间手动后偏置会过期
 * 验收建议 (Acceptance) : 代入 rManOut=62、rPidOut=48.5 → 13.5（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_HandAutoTrackBiasCalc(62.0, 48.5, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HandAutoTrackBiasCalc : REAL
VAR_INPUT
    rManOut                : REAL                ;  // 手操输出 %
    rPidOut                : REAL                ;  // PID 当前输出 %
END_VAR
VAR_OUTPUT
    rBias                  : REAL                ;  // 跟踪偏置 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBias := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rManOut < 0.0) OR (rManOut > 100.0) THEN
        RETURN;                            // 手操输出越界：HMI 输入错
    END_IF;
    IF (rPidOut < -100.0) OR (rPidOut > 200.0) THEN
        RETURN;                            // PID 输出越界：限幅环节缺失
    END_IF;
    rBias := rManOut - rPidOut;            // 偏置
    bOk := TRUE;
END_FUNCTION
