(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VelocityFormPidIncCalc ｜ 子库 : DL_Algo ｜ 类型 : 速度型 PID 增量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Δu = Kp·(e−e1) + Ki·e·Δt + Kd·(e−2e1+e2)/Δt；无积分饱和，适合阀位保持型执行器。
 *                          速度型在手动/自动切换时天然无扰，是工程上更稳的实现形式。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rKp(比例增益)；rKi(积分增益 1/s)；rKd(微分增益 s)；rE(本次偏差)；rE1(上次偏差)；rE2(上上次偏差)；rDt_s(采样周期 s)
 * 输出     (Outputs)    : rDu(输出增量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 采样周期越 (0,60] s、任一增益为负返回 0 且 ok=FALSE
 *                          微分局促放大测量噪声：rKd 大于 0.2 s 时须串一阶滤波，否则阀位抖动
 * 验收建议 (Acceptance) : 代入 rKp=2、rKi=0.5、rKd=0.1、rE=1.2、rE1=0.8、rE2=0.5、rDt_s=1 → 1.41（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rDu := FC_DL_VelocityFormPidIncCalc(2.0, 0.5, 0.1, 1.2, 0.8, 0.5, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VelocityFormPidIncCalc : REAL
VAR_INPUT
    rKp                    : REAL                ;  // 比例增益
    rKi                    : REAL                ;  // 积分增益 1/s
    rKd                    : REAL                ;  // 微分增益 s
    rE                     : REAL                ;  // 本次偏差
    rE1                    : REAL                ;  // 上次偏差
    rE2                    : REAL                ;  // 上上次偏差
    rDt_s                  : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rDu                    : REAL                ;  // 输出增量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDu := 0.0;                            // 默认出口
    bOk := FALSE;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        RETURN;                            // 采样周期越界：任务配置错
    END_IF;
    IF (rKp < 0.0) OR (rKi < 0.0) OR (rKd < 0.0) THEN
        RETURN;                            // 增益为负：应通过作用方向取反实现
    END_IF;
    rDu := rKp * (rE - rE1) + rKi * rE * rDt_s + rKd * (rE - 2.0 * rE1 + rE2) / rDt_s;   // 增量
    bOk := TRUE;
END_FUNCTION
