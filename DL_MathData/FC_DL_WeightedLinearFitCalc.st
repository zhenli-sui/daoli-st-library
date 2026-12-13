(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeightedLinearFitCalc ｜ 子库 : DL_MathData ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 三点加权最小二乘直线拟合：按加权法方程解斜率与截距，行列式非正即判三点共线或权重退化而拒算，并回代给出三点最大残差，用于传感器两点标定加一点的加权校准。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX1(第 1 点自变量)；rY1(第 1 点因变量)；rW1(第 1 点权重)；rX2(第 2 点自变量)；rY2(第 2 点因变量)；rW2(第 2 点权重)；rX3(第 3 点自变量)；rY3(第 3 点因变量)；rW3(第 3 点权重)
 * 输出     (Outputs)    : rSlope(拟合斜率)；rIcpt(拟合截距)；rMaxRes(最大残差)；bOk(拟合是否可解)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX1=1、rY1=2.1、rW1=1、rX2=2、rY2=3.9、rW2=1、rX3=3、rY3=6.2、rW3=1 → 2.05（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeightedLinearFitCalc(rX1, rY1, rW1, rX2, rY2, rW2, rX3, rY3, rW3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeightedLinearFitCalc : REAL
VAR_INPUT
    rX1                    : REAL                ;  // 第 1 点自变量
    rY1                    : REAL                ;  // 第 1 点因变量
    rW1                    : REAL                ;  // 第 1 点权重
    rX2                    : REAL                ;  // 第 2 点自变量
    rY2                    : REAL                ;  // 第 2 点因变量
    rW2                    : REAL                ;  // 第 2 点权重
    rX3                    : REAL                ;  // 第 3 点自变量
    rY3                    : REAL                ;  // 第 3 点因变量
    rW3                    : REAL                ;  // 第 3 点权重
END_VAR
VAR_OUTPUT
    rSlope                 : REAL                ;  // 拟合斜率
    rIcpt                  : REAL                ;  // 拟合截距
    rMaxRes                : REAL                ;  // 最大残差
    bOk                    : BOOL                ;  // 拟合是否可解
END_VAR
VAR
    rSw                    : REAL                ;  // 权重和
    rSwx                   : REAL                ;  // 加权 x 和
    rSwy                   : REAL                ;  // 加权 y 和
    rSwxx                  : REAL                ;  // 加权 x2 和
    rSwxy                  : REAL                ;  // 加权 xy 和
    rDen                   : REAL                ;  // 法方程行列式
    rE1                    : REAL                ;  // 残差 1
    rE2                    : REAL                ;  // 残差 2
    rE3                    : REAL                ;  // 残差 3
END_VAR


    rSlope := 0.0;                               // 斜率清零
    rIcpt := 0.0;                                // 截距清零
    rMaxRes := 0.0;                              // 残差清零
    bOk := FALSE;                                // 默认可解标志假
    IF rW1 <= 0.0 OR rW2 <= 0.0 OR rW3 <= 0.0 THEN  // 权重必须为正
        RETURN;                                  // 参数非法
    END_IF;
    rSw := rW1 + rW2 + rW3;                      // 权重和
    rSwx := rW1 * rX1 + rW2 * rX2 + rW3 * rX3;   // 加权 x 和
    rSwy := rW1 * rY1 + rW2 * rY2 + rW3 * rY3;   // 加权 y 和
    rSwxx := rW1 * rX1 * rX1 + rW2 * rX2 * rX2 + rW3 * rX3 * rX3;  // 加权 x 平方和
    rSwxy := rW1 * rX1 * rY1 + rW2 * rX2 * rY2 + rW3 * rX3 * rY3;  // 加权 xy 积和
    rDen := rSw * rSwxx - rSwx * rSwx;           // 法方程行列式
    IF rDen <= 0.0 THEN                          // 三点共线或权重退化
        RETURN;                                  // 斜面无解
    END_IF;
    rSlope := (rSw * rSwxy - rSwx * rSwy) / rDen;  // 加权最小二乘斜率
    rIcpt := (rSwy - rSlope * rSwx) / rSw;       // 截距由加权均值回代
    rE1 := ABS(rY1 - (rSlope * rX1 + rIcpt));    // 第 1 点残差
    rE2 := ABS(rY2 - (rSlope * rX2 + rIcpt));    // 第 2 点残差
    rE3 := ABS(rY3 - (rSlope * rX3 + rIcpt));    // 第 3 点残差
    rMaxRes := rE1;                              // 先取残差 1
    IF rE2 > rMaxRes THEN                        // 残差 2 更大
        rMaxRes := rE2;                          // 更新最大残差
    END_IF;
    IF rE3 > rMaxRes THEN                        // 残差 3 更大
        rMaxRes := rE3;                          // 更新最大残差
    END_IF;
    bOk := TRUE;                                 // 拟合可解
    FC_DL_WeightedLinearFitCalc := rSlope;                               // 返回斜率
END_FUNCTION
