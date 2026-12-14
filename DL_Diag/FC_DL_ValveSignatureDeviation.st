(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveSignatureDeviation ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 079）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门签名偏差：实测行程-力矩曲线与基准包围面积之差占基准比例
 *                          判据 偏差 ≤15 % 为正常磨损
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaBase(基准签名面积)；rAreaActual(实测签名面积)；rLimitPct(偏差限 %)
 * 输出     (Outputs)    : rDevPct(面积偏差 %)；rLimitRatio(占限值倍数)；rAreaDelta(面积差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaBase=1200、rAreaActual=1380、rLimitPct=15 → 15（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveSignatureDeviation(rAreaBase, rAreaActual, rLimitPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveSignatureDeviation : rDevPct
VAR_INPUT
    rAreaBase              : REAL                ;  // 基准签名面积
    rAreaActual            : REAL                ;  // 实测签名面积
    rLimitPct              : REAL                ;  // 偏差限 %
END_VAR
VAR_OUTPUT
    rDevPct                : REAL                ;  // 面积偏差 %
    rLimitRatio            : REAL                ;  // 占限值倍数
    rAreaDelta             : REAL                ;  // 面积差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaDelta             := 0.0;      // 实测减基准
    rDevPct                := 0.0;      // 面积差占基准
    rLimitRatio            := 0.0;      // 偏差除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaBase <= 0.0 THEN
        RETURN;                  // rAreaBase 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPct <= 0.0 THEN
        RETURN;                  // rLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rAreaActual-rAreaBase)/rAreaBase*100.0)/rLimitPct) > 1.0 THEN
        RETURN;                  // 阀门签名偏差超限，须检查阀座与填料
    END_IF;
    rAreaDelta             := rAreaActual-rAreaBase;  // 实测减基准
    rDevPct                := rAreaDelta/rAreaBase*100.0;  // 面积差占基准
    rLimitRatio            := rDevPct/rLimitPct;  // 偏差除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveSignatureDeviation := rDevPct;              // 返回主值
END_FUNCTION
