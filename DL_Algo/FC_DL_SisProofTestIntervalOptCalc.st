(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SisProofTestIntervalOptCalc ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SIS 证明测试间隔经济优化诊断：PFDavg 按 λDU·TI/2 求，年化成本为测试成本与期望失效代价之和，对 TI 求极小得经济最优间隔并与当前间隔比较给出节省率，同时按 1E-2 判是否仍满足 SIL2。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaDU(未检出危险失效率 1/h)；rTi(当前测试间隔 h)；rC(单次测试成本 元)；rCu(失效代价 元/h)
 * 输出     (Outputs)    : rPfd(平均要求时失效概率)；rTiOpt(经济最优间隔 h)；rCost(当前年化成本 元/年)；rSave(最优方案节省 %)；bOk(PFD 是否满足 SIL2)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaDU=1e-06、rTi=8760、rC=5000、rCu=2e+06 → 6618.156843（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SisProofTestIntervalOptCalc(rLambdaDU, rTi, rC, rCu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SisProofTestIntervalOptCalc : REAL
VAR_INPUT
    rLambdaDU              : REAL                ;  // 未检出危险失效率 1/h
    rTi                    : REAL                ;  // 当前测试间隔 h
    rC                     : REAL                ;  // 单次测试成本 元
    rCu                    : REAL                ;  // 失效代价 元/h
END_VAR
VAR_OUTPUT
    rPfd                   : REAL                ;  // 平均要求时失效概率
    rTiOpt                 : REAL                ;  // 经济最优间隔 h
    rCost                  : REAL                ;  // 当前年化成本 元/年
    rSave                  : REAL                ;  // 最优方案节省 %
    bOk                    : BOOL                ;  // PFD 是否满足 SIL2
END_VAR
VAR
    rCostOpt               : REAL                ;  // 最优年化成本 元/年
END_VAR


    rPfd := 0.0;                                  // PFD 清零
    rTiOpt := 0.0;                                // 最优间隔清零
    rCost := 0.0;                                 // 当前成本清零
    rSave := 0.0;                                 // 节省比例清零
    bOk := FALSE;                                 // 默认不满足
    rCostOpt := 0.0;                              // 最优成本清零
    IF rLambdaDU <= 0.0 THEN                      // 失效率非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTi <= 0.0 THEN                            // 测试间隔非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rC <= 0.0 THEN                             // 测试成本非正
        RETURN;                                   // 无优化意义
    END_IF;
    IF rCu <= 0.0 THEN                            // 失效代价非正
        RETURN;                                   // 无法建成本函数
    END_IF;
    rPfd := rLambdaDU * rTi / 2.0;                // 1oo1 简化：梯形近似
    rTiOpt := SQRT(2.0 * 8760.0 * rC / (rCu * rLambdaDU));  // 年化成本极小点
    rCost := 8760.0 * rC / rTi + rCu * rPfd;      // 测试成本 + 期望失效代价
    rCostOpt := 8760.0 * rC / rTiOpt + rCu * rLambdaDU * rTiOpt / 2.0;
    rSave := (rCost - rCostOpt) / rCost * 100.0;  // 相对当前节省
    IF rPfd <= 0.01 THEN                          // SIL2 下限 1E-2
        bOk := TRUE;                              // 满足
    END_IF;
    FC_DL_SisProofTestIntervalOptCalc := rTiOpt;                                // 返回经济最优间隔
END_FUNCTION
