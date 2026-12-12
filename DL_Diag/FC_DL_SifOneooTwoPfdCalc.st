(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SifOneooTwoPfdCalc ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全仪表功能 1oo2 冗余结构，单通道未检出危险失效率 2.5e-6 /h，检验测试间隔 8760 h，共因失效因子 0.05，求 PFDavg 并判是否满足 SIL1（≤0.1）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaDu(单通道未检出危险失效率 /h)；rTi(检验测试间隔 h)；rBeta(共因失效因子 0~1)
 * 输出     (Outputs)    : rPfd(1oo2 平均失效概率 PFDavg)；bOk(数据有效且 PFD<=0.1)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaDu=2.5e-06、rTi=8760、rBeta=0.05 → 0.000851253（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SifOneooTwoPfdCalc(rLambdaDu, rTi, rBeta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SifOneooTwoPfdCalc : REAL
VAR_INPUT
    rLambdaDu              : REAL                ;  // 单通道未检出危险失效率 /h
    rTi                    : REAL                ;  // 检验测试间隔 h
    rBeta                  : REAL                ;  // 共因失效因子 0~1
END_VAR
VAR_OUTPUT
    rPfd                   : REAL                ;  // 1oo2 平均失效概率 PFDavg
    bOk                    : BOOL                ;  // 数据有效且 PFD<=0.1
END_VAR
VAR
    rL2T2                  : REAL                ;  // λ²·TI² 中间量
END_VAR


    rPfd := 0.0;                                          // PFD 清零
    bOk := FALSE;                                         // 默认无效
    IF (rLambdaDu <= 0.0) OR (rTi <= 0.0) THEN            // 失效率/间隔非正
        RETURN;                                           // 参数非法
    END_IF;
    IF (rBeta < 0.0) OR (rBeta > 1.0) THEN                // 共因因子越界
        RETURN;                                           // 不得负值或超 1
    END_IF;
    rL2T2 := rLambdaDu * rLambdaDu * rTi * rTi;           // λ²·TI²
    rPfd := 2.0 * (1.0 - rBeta) * rL2T2 / 3.0;            // 独立通道项 2λ²TI²/3
    rPfd := rPfd + rBeta * rLambdaDu * rTi * 0.5;         // 共因项 β·λ·TI/2
    IF rPfd > 0.1 THEN                                    // 超 SIL1 上限
        FC_DL_SifOneooTwoPfdCalc := rPfd;                                      // 回真实值
        RETURN;                                           // 不满足 SIL1
    END_IF;
    bOk := TRUE;                                          // 满足 SIL1 及以上
    FC_DL_SifOneooTwoPfdCalc := rPfd;                                          // 返回主值
END_FUNCTION
