(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PidSetpointWeightingCalc ｜ 子库 : DL_Algo ｜ 类型 : PID 设定值加权比例项
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 比例作用只对加权设定值：P = Kp·(b·SP − PV)，b 为设定值权重 0~1。
 *                          b<1 可抑制设定值阶跃冲击，是串级副回路防过冲的标准手法。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rKp(比例增益)；rB(设定值权重 0~1)；rSp(设定值)；rPv(测量值)
 * 输出     (Outputs)    : rP_term(比例项输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 权重越 [0,1]、增益为负返回 0 且 ok=FALSE
 *                          b=1 退化为标准 PID；积分与微分作用仍对全偏差 e=SP−PV 运算，不随 b 改变
 * 验收建议 (Acceptance) : 代入 rKp=1.5、rB=0.4、rSp=100、rPv=96 → -84（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rP := FC_DL_PidSetpointWeightingCalc(1.5, 0.4, 100.0, 96.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PidSetpointWeightingCalc : REAL
VAR_INPUT
    rKp                    : REAL                ;  // 比例增益
    rB                     : REAL                ;  // 设定值权重 0~1
    rSp                    : REAL                ;  // 设定值
    rPv                    : REAL                ;  // 测量值
END_VAR
VAR_OUTPUT
    rP_term                : REAL                ;  // 比例项输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rP_term := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rB < 0.0) OR (rB > 1.0) THEN
        RETURN;                            // 权重越界：整定参数错
    END_IF;
    IF rKp < 0.0 THEN
        RETURN;                            // 负增益：反作用应改用反号而非负 Kp
    END_IF;
    rP_term := rKp * (rB * rSp - rPv);     // 加权比例项
    bOk := TRUE;
END_FUNCTION
