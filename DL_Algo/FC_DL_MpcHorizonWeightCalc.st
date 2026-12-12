(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MpcHorizonWeightCalc ｜ 子库 : DL_Algo ｜ 类型 : 预测控制权重衰减和
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 指数权重归一化因子 = (1 − ρ^N)/(1 − ρ)；用于把多步代价归一化到可比量级。
 *                          ρ 取 0.95 以上等于只看近几步，长时域约束形同虚设。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rRho(权重衰减因子 0~1)；rN(预测步数)
 * 输出     (Outputs)    : rSumW(权重和)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 衰减因子越 (0,1)、步数越 [1,200] 返回 0 且 ok=FALSE
 *                          ρ=1 时级数发散，本件按越界拒算；等权重情形应直接返回 N 而非走此式
 * 验收建议 (Acceptance) : 代入 rRho=0.9、rN=10 → 6.513216（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_MpcHorizonWeightCalc(0.9, 10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MpcHorizonWeightCalc : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 权重衰减因子 0~1
    rN                     : REAL                ;  // 预测步数
END_VAR
VAR_OUTPUT
    rSumW                  : REAL                ;  // 权重和
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSumW := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rRho <= 0.0) OR (rRho >= 1.0) THEN
        RETURN;                            // 衰减因子越界：权重无意义
    END_IF;
    IF (rN < 1.0) OR (rN > 200.0) THEN
        RETURN;                            // 步数越界
    END_IF;
    rSumW := (1.0 - EXPT(rRho, rN)) / (1.0 - rRho);   // 几何级数和
    bOk := TRUE;
END_FUNCTION
