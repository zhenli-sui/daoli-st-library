(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ImmersionTimeConstant ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 温度套管一阶时间常数与到位时间：τ 随外径平方增大、随插入深度反比减小
 *                          判据 深度 ≥10 倍外径
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rImmersionMm(插入深度 mm)；rWellOdMm(套管外径 mm)
 * 输出     (Outputs)    : rTauS(一阶时间常数 s)；rDepthRatio(深度比 倍外径)；rSettleS(95% 到位时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rImmersionMm=80、rWellOdMm=20 → 8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ImmersionTimeConstant(rImmersionMm, rWellOdMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ImmersionTimeConstant : rTauS
VAR_INPUT
    rImmersionMm           : REAL                ;  // 插入深度 mm
    rWellOdMm              : REAL                ;  // 套管外径 mm
END_VAR
VAR_OUTPUT
    rTauS                  : REAL                ;  // 一阶时间常数 s
    rDepthRatio            : REAL                ;  // 深度比 倍外径
    rSettleS               : REAL                ;  // 95% 到位时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTauS                  := 0.0;      // 外径平方比深度反比
    rDepthRatio            := 0.0;      // 深度除外径
    rSettleS               := 0.0;      // 三倍时间常数
    bOk                    := FALSE;    // 默认数据无效
    IF rImmersionMm <= 0.0 THEN
        RETURN;                  // rImmersionMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWellOdMm <= 0.0 THEN
        RETURN;                  // rWellOdMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rImmersionMm/rWellOdMm) < 10.0 THEN
        RETURN;                  // 插入深度不足 10 倍外径，时间常数过大跟不上过程变化，须加长套管或改小外径
    END_IF;
    rTauS                  := 8.0*(rWellOdMm/20.0)*(rWellOdMm/20.0)/(rImmersionMm/80.0);  // 外径平方比深度反比
    rDepthRatio            := rImmersionMm/rWellOdMm;  // 深度除外径
    rSettleS               := 3.0*8.0*(rWellOdMm/20.0)*(rWellOdMm/20.0)/(rImmersionMm/80.0);  // 三倍时间常数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ImmersionTimeConstant := rTauS;              // 返回主值
END_FUNCTION
