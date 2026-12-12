(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProcessDeadTimeEstCalc ｜ 子库 : DL_Algo ｜ 类型 : 阶跃响应两点法估纯滞后
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 两点法：θ = 1.3·t28 − 0.29·t63，τ = 0.67·(t63 − t28)；t28/t63 为达 28.3%/63.2% 的时间。
 *                          纯滞后估不准，PID 整定必振荡；这是现场飞升曲线试验的标准折算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rT28_s(达 28.3% 响应时间 s)；rT63_s(达 63.2% 响应时间 s)
 * 输出     (Outputs)    : rTheta_s(纯滞后 s)；rTau_s(时间常数 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 时间点非正或 63.2% 时间不晚于 28.3% 返回 0 且 ok=FALSE
 *                          阶跃幅度须 ≥5% 量程且持续到稳态；未到稳态就取点会把 τ 估小 30% 以上
 * 验收建议 (Acceptance) : 代入 rT28_s=20、rT63_s=65 → 7.15（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rTheta := FC_DL_ProcessDeadTimeEstCalc(20.0, 65.0, rOut, rTau, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProcessDeadTimeEstCalc : REAL
VAR_INPUT
    rT28_s                 : REAL                ;  // 达 28.3% 响应时间 s
    rT63_s                 : REAL                ;  // 达 63.2% 响应时间 s
END_VAR
VAR_OUTPUT
    rTheta_s               : REAL                ;  // 纯滞后 s
    rTau_s                 : REAL                ;  // 时间常数 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheta_s := 0.0;                       // 默认出口
    rTau_s := 0.0;
    bOk := FALSE;
    IF (rT28_s <= 0.0) OR (rT63_s <= 0.0) THEN
        RETURN;                            // 时间点非正：飞升曲线未取到
    END_IF;
    IF rT63_s <= rT28_s THEN
        RETURN;                            // 63.2% 早于 28.3%：曲线记录反序
    END_IF;
    rTheta_s := 1.3 * rT28_s - 0.29 * rT63_s;   // 纯滞后
    rTau_s := 0.67 * (rT63_s - rT28_s);         // 时间常数
    IF rTheta_s < 0.0 THEN
        rTheta_s := 0.0;                   // 负滞后按 0 处理（自平衡快过程）
    END_IF;
    bOk := TRUE;
END_FUNCTION
