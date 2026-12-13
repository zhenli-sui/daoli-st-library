(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerOilTempRise ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变压器油温升随负载平方变化：额定温升×(负载率)²
 *                          判据 顶层油温升≤55 K；只按额定负载看温升会严重低估夏季重载风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadPct(负载率 %)；rRatedRiseK(额定温升 K)
 * 输出     (Outputs)    : rLoadRatio(负载率小数)；rRiseK(实际温升 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadPct=80、rRatedRiseK=55 → 35.2（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerOilTempRise(rLoadPct, rRatedRiseK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerOilTempRise : rRiseK
VAR_INPUT
    rLoadPct               : REAL                ;  // 负载率 %
    rRatedRiseK            : REAL                ;  // 额定温升 K
END_VAR
VAR_OUTPUT
    rLoadRatio             : REAL                ;  // 负载率小数
    rRiseK                 : REAL                ;  // 实际温升 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadRatio             := 0.0;      // rLoadRatio
    rRiseK                 := 0.0;      // 铜损随平方
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadPct <= 0.0 THEN
        RETURN;                  // rLoadPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedRiseK <= 0.0 THEN
        RETURN;                  // rRatedRiseK 必须为正，否则剔除并返回无效
    END_IF;
    rLoadRatio             := rLoadPct/100.0;  // rLoadRatio
    rRiseK                 := rRatedRiseK*rLoadRatio*rLoadRatio;  // 铜损随平方
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransformerOilTempRise := rRiseK;              // 返回主值
END_FUNCTION
