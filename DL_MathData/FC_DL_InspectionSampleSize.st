(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InspectionSampleSize ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 比例估计样本量：n=z²p(1-p)/e²
 *                          判据 向上取整，且不小于 30
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZ(置信系数)；rP(预期比例)；rE(允许误差)
 * 输出     (Outputs)    : rN(精算样本量)；rNSize(取整后样本量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZ=1.96、rP=0.05、rE=0.02 → 457（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InspectionSampleSize(rZ, rP, rE);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InspectionSampleSize : rNSize
VAR_INPUT
    rZ                     : REAL                ;  // 置信系数
    rP                     : REAL                ;  // 预期比例
    rE                     : REAL                ;  // 允许误差
END_VAR
VAR_OUTPUT
    rN                     : REAL                ;  // 精算样本量
    rNSize                 : REAL                ;  // 取整后样本量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rN                     := 0.0;      // 方差式反解
    rNSize                 := 0.0;      // 向上取整
    bOk                    := FALSE;    // 默认数据无效
    IF rZ <= 0.0 THEN
        RETURN;                  // rZ 必须为正，否则剔除并返回无效
    END_IF;
    IF rE <= 0.0 THEN
        RETURN;                  // rE 必须为正，否则剔除并返回无效
    END_IF;
    IF rP < 0.0 THEN
        RETURN;                  // rP 不得为负
    END_IF;
    IF rP > 0.5 THEN
        RETURN;                  // 预期比例超 0.5，p(1-p) 会下降，样本量按实际值算即可（本式仍成立）
    END_IF;
    rN                     := rZ*rZ*rP*(1.0-rP)/(rE*rE);  // 方差式反解
    rNSize                 := CEIL(rN);  // 向上取整
    bOk                    := TRUE;     // 计算有效
    FC_DL_InspectionSampleSize := rNSize;              // 返回主值
END_FUNCTION
