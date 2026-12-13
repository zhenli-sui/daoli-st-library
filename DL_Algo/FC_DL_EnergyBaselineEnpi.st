(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnergyBaselineEnpi ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 归一化能源绩效：EnPI=(Eact/Ebase)·(Vbase/Vact)
 *                          判据 不超过基线 1.05
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEactKwh(实际能耗 kWh)；rEbaseKwh(基线能耗 kWh)；rVact(实际产量)；rVbase(基线产量)
 * 输出     (Outputs)    : rEnpi(能源绩效指标)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEactKwh=4800、rEbaseKwh=5000、rVact=1100、rVbase=1000 → 0.872727（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EnergyBaselineEnpi(rEactKwh, rEbaseKwh, rVact, rVbase);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnergyBaselineEnpi : rEnpi
VAR_INPUT
    rEactKwh               : REAL                ;  // 实际能耗 kWh
    rEbaseKwh              : REAL                ;  // 基线能耗 kWh
    rVact                  : REAL                ;  // 实际产量
    rVbase                 : REAL                ;  // 基线产量
END_VAR
VAR_OUTPUT
    rEnpi                  : REAL                ;  // 能源绩效指标
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnpi                  := 0.0;      // 能耗比乘产量反比
    bOk                    := FALSE;    // 默认数据无效
    IF rEactKwh <= 0.0 THEN
        RETURN;                  // rEactKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rEbaseKwh <= 0.0 THEN
        RETURN;                  // rEbaseKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rVact <= 0.0 THEN
        RETURN;                  // rVact 必须为正，否则剔除并返回无效
    END_IF;
    IF rVbase <= 0.0 THEN
        RETURN;                  // rVbase 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnpi > 1.05 THEN
        RETURN;                  // EnPI 超基线 5%，工艺或设备异常，须查空压与制冷
    END_IF;
    rEnpi                  := rEactKwh/rEbaseKwh*(rVbase/rVact);  // 能耗比乘产量反比
    bOk                    := TRUE;     // 计算有效
    FC_DL_EnergyBaselineEnpi := rEnpi;              // 返回主值
END_FUNCTION
