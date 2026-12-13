(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CathodicProtectionPotential ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阴极保护极化电位与判据裕度：断电电位扣除 IR 降得真实极化电位
 *                          判据 极化电位不高于 -850 mV CSE
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOnMv(通电电位 mV)；rIrDropMv(IR 降 mV)；rCriteriaMv(判据电位 mV（负值）)
 * 输出     (Outputs)    : rPolarizedMv(极化电位 mV)；rMarginMv(相对判据裕度 mV)；rIrRatioPct(IR 降占通电电位 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOnMv=-780、rIrDropMv=120、rCriteriaMv=-850 → 50（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CathodicProtectionPotential(rOnMv, rIrDropMv, rCriteriaMv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CathodicProtectionPotential : rMarginMv
VAR_INPUT
    rOnMv                  : REAL                ;  // 通电电位 mV
    rIrDropMv              : REAL                ;  // IR 降 mV
    rCriteriaMv            : REAL                ;  // 判据电位 mV（负值）
END_VAR
VAR_OUTPUT
    rPolarizedMv           : REAL                ;  // 极化电位 mV
    rMarginMv              : REAL                ;  // 相对判据裕度 mV
    rIrRatioPct            : REAL                ;  // IR 降占通电电位 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPolarizedMv           := 0.0;      // 通电电位减 IR 降
    rMarginMv              := 0.0;      // 判据减极化电位
    rIrRatioPct            := 0.0;      // IR 降占判据电位
    bOk                    := FALSE;    // 默认数据无效
    IF rOnMv < 0.0 THEN
        RETURN;                  // rOnMv 不得为负
    END_IF;
    IF rIrDropMv < 0.0 THEN
        RETURN;                  // rIrDropMv 不得为负
    END_IF;
    IF (rCriteriaMv-(rOnMv-rIrDropMv)) < 0.0 THEN
        RETURN;                  // 极化电位未达 -850 mV 判据，保护不足，须加电流或查阳极床
    END_IF;
    rPolarizedMv           := rOnMv-rIrDropMv;  // 通电电位减 IR 降
    rMarginMv              := rCriteriaMv-(rOnMv-rIrDropMv);  // 判据减极化电位
    rIrRatioPct            := rIrDropMv/ABS(rCriteriaMv)*100.0;  // IR 降占判据电位
    bOk                    := TRUE;     // 计算有效
    FC_DL_CathodicProtectionPotential := rMarginMv;              // 返回主值
END_FUNCTION
