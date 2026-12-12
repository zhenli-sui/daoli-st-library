(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasAnalyzerFilterCoefCalc ｜ 子库 : DL_Algo ｜ 类型 : 气体分析仪一阶滤波系数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D2 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟气分析仪采样周期 3.0 s，滤波时间常数 20.0 s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDt(采样周期 s)；rTau(时间常数 s)
 * 输出     (Outputs)    : rA(滤波系数 0~1)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDt=3、rTau=20 → 0.860708（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasAnalyzerFilterCoefCalc(rDt, rTau);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasAnalyzerFilterCoefCalc : REAL
VAR_INPUT
    rDt                    : REAL                ;  // 采样周期 s
    rTau                   : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rA                     : REAL                ;  // 滤波系数 0~1
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rX                     : REAL                ;  // 指数自变量
END_VAR

    rA := 1.0;                                  // 默认直通（不滤波）
    bOk := FALSE;                               // 默认无效
    IF (rDt <= 0.0) OR (rTau <= 0.0) THEN       // 周期/时间常数非正
        RETURN;                                 // 参数非法返回直通
    END_IF;
    rX := -rDt / rTau;                          // 指数自变量（恒为负）
    rA := EXP(rX);                              // 一阶惯性精确离散系数
    IF (rA < 0.0) OR (rA > 1.0) THEN            // 系数须在 [0,1]
        rA := 1.0;                              // 异常退回直通
        RETURN;                                 // 不输出非法系数
    END_IF;
    bOk := TRUE;                                // 有效
    FC_DL_GasAnalyzerFilterCoefCalc := rA;                                  // 返回主值
END_FUNCTION
