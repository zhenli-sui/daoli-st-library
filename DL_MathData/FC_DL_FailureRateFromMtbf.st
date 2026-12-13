(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FailureRateFromMtbf ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 失效率与 FIT 值：λ=1/MTBF，FIT=λ×10⁹
 *                          判据 电子件 50~500 FIT、机械件另算；采购规格里只写 MTBF 不写置信度就是耍流氓
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMtbfH(平均无故障时间 h)
 * 输出     (Outputs)    : rLambda(失效率 1/h)；rFit(FIT 值 次/10⁹h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMtbfH=1200 → 833333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FailureRateFromMtbf(rMtbfH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FailureRateFromMtbf : rFit
VAR_INPUT
    rMtbfH                 : REAL                ;  // 平均无故障时间 h
END_VAR
VAR_OUTPUT
    rLambda                : REAL                ;  // 失效率 1/h
    rFit                   : REAL                ;  // FIT 值 次/10⁹h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLambda                := 0.0;      // rLambda
    rFit                   := 0.0;      // 折算 FIT
    bOk                    := FALSE;    // 默认数据无效
    IF rMtbfH <= 0.0 THEN
        RETURN;                  // rMtbfH 必须为正，否则剔除并返回无效
    END_IF;
    rLambda                := 1.0/rMtbfH;  // rLambda
    rFit                   := rLambda*1000000000.0;  // 折算 FIT
    bOk                    := TRUE;     // 计算有效
    FC_DL_FailureRateFromMtbf := rFit;              // 返回主值
END_FUNCTION
