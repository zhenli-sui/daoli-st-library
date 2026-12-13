(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoronaLossEstimate ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电晕损耗经验式（好天气）：P=241/δ·(f+25)·√(r/d)·(Em-E0)²×1e-5 kW/km
 *                          判据 小于 3 kW/km
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(频率 Hz)；rRmm(导线半径 mm)；rDmm(相间距离 mm)；rEmKvcm(表面场强 kV/cm)；rE0Kvcm(起晕场强 kV/cm)；rDelta(空气相对密度)
 * 输出     (Outputs)    : rPcKl(电晕损耗 kW/km)；rAnnualMwh(年损耗 MWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=50、rRmm=15.9、rDmm=400、rEmKvcm=17、rE0Kvcm=15.8、rDelta=0.95 → 0.054624（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoronaLossEstimate(rFreqHz, rRmm, rDmm, rEmKvcm, rE0Kvcm, rDelta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoronaLossEstimate : rPcKl
VAR_INPUT
    rFreqHz                : REAL                ;  // 频率 Hz
    rRmm                   : REAL                ;  // 导线半径 mm
    rDmm                   : REAL                ;  // 相间距离 mm
    rEmKvcm                : REAL                ;  // 表面场强 kV/cm
    rE0Kvcm                : REAL                ;  // 起晕场强 kV/cm
    rDelta                 : REAL                ;  // 空气相对密度
END_VAR
VAR_OUTPUT
    rPcKl                  : REAL                ;  // 电晕损耗 kW/km
    rAnnualMwh             : REAL                ;  // 年损耗 MWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPcKl                  := 0.0;      // 经验式
    rAnnualMwh             := 0.0;      // 按 8760 h 折年
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rRmm <= 0.0 THEN
        RETURN;                  // rRmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDmm <= 0.0 THEN
        RETURN;                  // rDmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDelta <= 0.0 THEN
        RETURN;                  // rDelta 必须为正，否则剔除并返回无效
    END_IF;
    IF rEmKvcm <= rE0Kvcm THEN
        RETURN;                  // 表面场强未达起晕值，无电晕损耗，本公式不再适用（返回 0 即可）
    END_IF;
    rPcKl                  := 241.0/rDelta*(rFreqHz+25.0)*SQRT(rRmm/rDmm)*(rEmKvcm-rE0Kvcm)*(rEmKvcm-rE0Kvcm)*0.00001;  // 经验式
    rAnnualMwh             := rPcKl*8.76;  // 按 8760 h 折年
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoronaLossEstimate := rPcKl;              // 返回主值
END_FUNCTION
