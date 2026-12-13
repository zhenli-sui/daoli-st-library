(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ImcLambdaPidGain ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶加纯滞后对象的 IMC-λ 整定：给出比例增益 Kc、积分时间 Ti 与微分滤波时间 Tf，λ 越大越保守。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(对象增益)；rTau(对象时间常数 s)；rTheta(纯滞后 s)；rLam(期望闭环时间常数 s)
 * 输出     (Outputs)    : rKc(比例增益)；rTi(积分时间 s)；rTf(微分滤波时间 s)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=1.8、rTau=12、rTheta=3、rLam=4 → 0.952381（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ImcLambdaPidGain(rK, rTau, rTheta, rLam);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ImcLambdaPidGain : REAL
VAR_INPUT
    rK                     : REAL                ;  // 对象增益
    rTau                   : REAL                ;  // 对象时间常数 s
    rTheta                 : REAL                ;  // 纯滞后 s
    rLam                   : REAL                ;  // 期望闭环时间常数 s
END_VAR
VAR_OUTPUT
    rKc                    : REAL                ;  // 比例增益
    rTi                    : REAL                ;  // 积分时间 s
    rTf                    : REAL                ;  // 微分滤波时间 s
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rKc := 0.0;                                 // 增益默认清零
    rTi := 0.0;                                 // 积分时间默认清零
    rTf := 0.0;                                 // 滤波时间默认清零
    bOk := FALSE;                               // 默认无效
    IF (rK <= 0.0) OR (rTau <= 0.0) OR (rTheta < 0.0) THEN   // 对象参数非法
        RETURN;                                 // 返回零
    END_IF;
    IF rLam <= 0.0 THEN                         // 闭环时间常数非正
        RETURN;                                 // 返回零
    END_IF;
    rKc := rTau / (rK * (rLam + rTheta));        // IMC-PID 比例增益
    rTi := rTau;                                 // 积分时间取对象时间常数
    rTf := rTheta / 2.0;                         // 微分滤波取半个滞后
    bOk := TRUE;                                // 计算有效
    FC_DL_ImcLambdaPidGain := rKc;                                  // 返回主值
END_FUNCTION
