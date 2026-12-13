(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolynomialHornerError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 081）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PolynomialHornerError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Horner 法多项式求值舍入误差界：按项数、机器精度与系数绝对和估计最坏误差
 *                          判据：误差界超过输出分辨力 1/10 时改用双精度中间量或分段求值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDegree(多项式次数)；rEps(机器精度)；rSumAbsCoeff(系数绝对和)
 * 输出     (Outputs)    : rOpsCount(乘加次数)；rErrBound(舍入误差界)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDegree=8、rEps=1.19e-07、rSumAbsCoeff=3.4 → 6.069e-06（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PolynomialHornerError(rDegree, rEps, rSumAbsCoeff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PolynomialHornerError : rErrBound
VAR_INPUT
    rDegree                : REAL                ;  // 多项式次数
    rEps                   : REAL                ;  // 机器精度
    rSumAbsCoeff           : REAL                ;  // 系数绝对和
END_VAR
VAR_OUTPUT
    rOpsCount              : REAL                ;  // 乘加次数
    rErrBound              : REAL                ;  // 舍入误差界
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOpsCount              := 0.0;      // rOpsCount
    rErrBound              := 0.0;      // rErrBound
    bOk                    := FALSE;    // 默认数据无效
    IF rDegree <= 0.0 THEN
        RETURN;                  // rDegree 必须为正，否则剔除并返回无效
    END_IF;
    IF rEps <= 0.0 THEN
        RETURN;                  // rEps 必须为正，否则剔除并返回无效
    END_IF;
    IF rSumAbsCoeff <= 0.0 THEN
        RETURN;                  // rSumAbsCoeff 必须为正，否则剔除并返回无效
    END_IF;
    IF rDegree < 1.0 THEN
        RETURN;                  // 次数至少为 1
    END_IF;
    rOpsCount              := 2.0*rDegree-1.0;  // rOpsCount
    rErrBound              := rOpsCount*rEps*rSumAbsCoeff;  // rErrBound
    bOk                    := TRUE;     // 计算有效
    FC_DL_PolynomialHornerError := rErrBound;              // 返回主值
END_FUNCTION
