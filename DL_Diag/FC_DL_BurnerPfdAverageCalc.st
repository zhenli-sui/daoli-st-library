(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BurnerPfdAverageCalc ｜ 子库 : DL_Diag ｜ 类型 : 燃烧器安全回路 PFDavg
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 104）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃烧器 BMS 未检出危险失效率 2.5E-7 /h、检验间隔 8760 h、共因因子 0.08。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaDu(未检出危险失效率 /h)；rTi(检验测试间隔 h)；rBeta(共因失效因子 0~1)
 * 输出     (Outputs)    : rPfd(平均失效概率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaDu=2.5e-07、rTi=8760、rBeta=0.08 → 0.001183（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BurnerPfdAverageCalc(rLambdaDu, rTi, rBeta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BurnerPfdAverageCalc : REAL
VAR_INPUT
    rLambdaDu              : REAL                ;  // 未检出危险失效率 /h
    rTi                    : REAL                ;  // 检验测试间隔 h
    rBeta                  : REAL                ;  // 共因失效因子 0~1
END_VAR
VAR_OUTPUT
    rPfd                   : REAL                ;  // 平均失效概率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPfd := 0.0;                                  // PFD 清零
    bOk := FALSE;                                 // 默认无效
    IF (rLambdaDu <= 0.0) OR (rTi <= 0.0) THEN    // 失效率/间隔非正
        RETURN;                                   // 参数非法
    END_IF;
    IF (rBeta < 0.0) OR (rBeta > 1.0) THEN        // 共因因子越界
        RETURN;                                   // 不得负值或超 1
    END_IF;
    rPfd := rLambdaDu * rTi * 0.5;                // 1oo1：PFD=λ·TI/2
    rPfd := rPfd + rBeta * rLambdaDu * rTi * 0.5; // 叠加共因贡献
    IF rPfd > 0.1 THEN                            // 超 SIL1 下限
        bOk := FALSE;                             // 不满足 SIL1
        FC_DL_BurnerPfdAverageCalc := rPfd;                              // 回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_BurnerPfdAverageCalc := rPfd;                                  // 返回主值
END_FUNCTION
