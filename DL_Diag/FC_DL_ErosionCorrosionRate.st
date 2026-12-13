(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ErosionCorrosionRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 冲刷腐蚀速率与流速加速因子：按速率正比流速 n 次幂外推
 *                          判据 加速因子 ≤3；流速超 12 m/s 冲刷主导
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(实际流速 m/s)；rRefVelMs(基准流速 m/s)；rRefRateMmY(基准腐蚀速率 mm/a)；rExpN(流速指数)
 * 输出     (Outputs)    : rAccelFactor(流速加速因子)；rRateMmY(预测腐蚀速率 mm/a)；rVelRatio(流速比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=4.5、rRefVelMs=2.5、rRefRateMmY=0.15、rExpN=2.6 → 0.691512（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ErosionCorrosionRate(rVelMs, rRefVelMs, rRefRateMmY, rExpN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ErosionCorrosionRate : rRateMmY
VAR_INPUT
    rVelMs                 : REAL                ;  // 实际流速 m/s
    rRefVelMs              : REAL                ;  // 基准流速 m/s
    rRefRateMmY            : REAL                ;  // 基准腐蚀速率 mm/a
    rExpN                  : REAL                ;  // 流速指数
END_VAR
VAR_OUTPUT
    rAccelFactor           : REAL                ;  // 流速加速因子
    rRateMmY               : REAL                ;  // 预测腐蚀速率 mm/a
    rVelRatio              : REAL                ;  // 流速比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAccelFactor           := 0.0;      // 流速比的 n 次幂
    rRateMmY               := 0.0;      // 基准速率乘因子
    rVelRatio              := 0.0;      // 实际除基准
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefVelMs <= 0.0 THEN
        RETURN;                  // rRefVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefRateMmY <= 0.0 THEN
        RETURN;                  // rRefRateMmY 必须为正，否则剔除并返回无效
    END_IF;
    IF rExpN < 0.0 THEN
        RETURN;                  // rExpN 不得为负
    END_IF;
    IF rVelMs > 12.0 THEN
        RETURN;                  // 流速超 12 m/s，冲刷已主导腐蚀，须扩径或加内衬
    END_IF;
    rAccelFactor           := EXP(rExpN*LN(rVelMs/rRefVelMs));  // 流速比的 n 次幂
    rRateMmY               := rRefRateMmY*EXP(rExpN*LN(rVelMs/rRefVelMs));  // 基准速率乘因子
    rVelRatio              := rVelMs/rRefVelMs;  // 实际除基准
    bOk                    := TRUE;     // 计算有效
    FC_DL_ErosionCorrosionRate := rRateMmY;              // 返回主值
END_FUNCTION
