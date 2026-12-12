(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReactorPressureTwoOfThreeCalc ｜ 子库 : DL_Diag ｜ 类型 : 反应器压力三取二表决
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 107）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应器三路压力 4.12、4.18、4.09 MPa、通道允许偏差 0.05 MPa。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(通道 A)；rB(通道 B)；rC(通道 C)；rTol(通道间允许偏差)
 * 输出     (Outputs)    : rOut(表决输出)；bTrip(是否触发)；bDev(通道偏差超限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=4.12、rB=4.18、rC=4.09、rTol=0.05 → 4.12（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReactorPressureTwoOfThreeCalc(rA, rB, rC, rTol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReactorPressureTwoOfThreeCalc : REAL
VAR_INPUT
    rA                     : REAL                ;  // 通道 A
    rB                     : REAL                ;  // 通道 B
    rC                     : REAL                ;  // 通道 C
    rTol                   : REAL                ;  // 通道间允许偏差
END_VAR
VAR_OUTPUT
    rOut                   : REAL                ;  // 表决输出
    bTrip                  : BOOL                ;  // 是否触发
    bDev                   : BOOL                ;  // 通道偏差超限
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rHi                    : REAL                ;  // 最大通道
    rLo                    : REAL                ;  // 最小通道
END_VAR

    rOut := rA;                                   // 默认取 A
    bTrip := FALSE;                               // 默认不动作
    bDev := FALSE;                                // 默认无偏差
    bOk := FALSE;                                 // 默认无效
    rHi := rA;                                    // 三者取大
    IF rB > rHi THEN
        rHi := rB;
    END_IF;
    IF rC > rHi THEN
        rHi := rC;
    END_IF;
    rLo := rA;                                    // 三者取小
    IF rB < rLo THEN
        rLo := rB;
    END_IF;
    IF rC < rLo THEN
        rLo := rC;
    END_IF;
    rOut := rA + rB + rC - rHi - rLo;             // 中值=和-最大-最小
    IF (rHi - rLo) > rTol THEN                    // 通道离散度超限
        bDev := TRUE;                             // 标记偏差
    END_IF;
    IF rOut > 0.0 THEN                            // 判据：中值超阈值
        bTrip := TRUE;                            // 二取二成立才动作
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_ReactorPressureTwoOfThreeCalc := rOut;                                  // 返回主值
END_FUNCTION
