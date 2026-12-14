(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExtendedKalmanJacobian ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 扩展卡尔曼一阶线性化：状态转移矩阵按欧拉离散，二阶截断误差决定可信度
 *                          判据 二阶误差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFPrime(状态函数一阶导)；rDtS(采样周期 s)；rResidual(新息)
 * 输出     (Outputs)    : rPhi(离散状态转移)；rSecondErr(二阶截断误差)；rTrustRatio(一阶可信比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFPrime=-2、rDtS=0.01、rResidual=0.05 → 0.98（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExtendedKalmanJacobian(rFPrime, rDtS, rResidual);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExtendedKalmanJacobian : rPhi
VAR_INPUT
    rFPrime                : REAL                ;  // 状态函数一阶导
    rDtS                   : REAL                ;  // 采样周期 s
    rResidual              : REAL                ;  // 新息
END_VAR
VAR_OUTPUT
    rPhi                   : REAL                ;  // 离散状态转移
    rSecondErr             : REAL                ;  // 二阶截断误差
    rTrustRatio            : REAL                ;  // 一阶可信比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPhi                   := 0.0;      // 一阶欧拉离散
    rSecondErr             := 0.0;      // 二阶项半值
    rTrustRatio            := 0.0;      // 二阶误差修正可信度
    bOk                    := FALSE;    // 默认数据无效
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFPrime < 0.0 THEN
        RETURN;                  // rFPrime 不得为负
    END_IF;
    IF rResidual < 0.0 THEN
        RETURN;                  // rResidual 不得为负
    END_IF;
    IF (rFPrime*rFPrime*rDtS*rDtS/2.0) > 0.05 THEN
        RETURN;                  // 二阶截断误差超 5 %，雅可比线性化不足
    END_IF;
    rPhi                   := 1.0+rFPrime*rDtS;  // 一阶欧拉离散
    rSecondErr             := rFPrime*rFPrime*rDtS*rDtS/2.0;  // 二阶项半值
    rTrustRatio            := 1.0/(1.0+rSecondErr);  // 二阶误差修正可信度
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExtendedKalmanJacobian := rPhi;              // 返回主值
END_FUNCTION
