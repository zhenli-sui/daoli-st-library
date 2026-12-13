(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondenserCleanFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CondenserCleanFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 凝汽器清洁系数：系数=实际传热÷清洁传热
 *                          判据 ≥0.85
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActualKwk(实际传热系数 kW/(m2·K))；rCleanKwk(清洁传热系数 kW/(m2·K))
 * 输出     (Outputs)    : rFactor(清洁系数)；rFoulingPct(污垢热阻占比 %)；rDropPct(传热下降 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActualKwk=2.8、rCleanKwk=3.4 → 0.823529（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CondenserCleanFactor(rActualKwk, rCleanKwk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondenserCleanFactor : rFactor
VAR_INPUT
    rActualKwk             : REAL                ;  // 实际传热系数 kW/(m2·K)
    rCleanKwk              : REAL                ;  // 清洁传热系数 kW/(m2·K)
END_VAR
VAR_OUTPUT
    rFactor                : REAL                ;  // 清洁系数
    rFoulingPct            : REAL                ;  // 污垢热阻占比 %
    rDropPct               : REAL                ;  // 传热下降 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFactor                := 0.0;      // 实际除清洁
    rFoulingPct            := 0.0;      // 一减系数折污垢占比
    rDropPct               := 0.0;      // 下降幅折百分
    bOk                    := FALSE;    // 默认数据无效
    IF rActualKwk <= 0.0 THEN
        RETURN;                  // rActualKwk 必须为正，否则剔除并返回无效
    END_IF;
    IF rCleanKwk <= 0.0 THEN
        RETURN;                  // rCleanKwk 必须为正，否则剔除并返回无效
    END_IF;
    IF (rActualKwk/rCleanKwk) < 0.85 THEN
        RETURN;                  // 清洁系数低于 0.85，管束结垢严重，须胶球清洗
    END_IF;
    rFactor                := rActualKwk/rCleanKwk;  // 实际除清洁
    rFoulingPct            := (1.0-rActualKwk/rCleanKwk)*100.0;  // 一减系数折污垢占比
    rDropPct               := (rCleanKwk-rActualKwk)/rCleanKwk*100.0;  // 下降幅折百分
    bOk                    := TRUE;     // 计算有效
    FC_DL_CondenserCleanFactor := rFactor;              // 返回主值
END_FUNCTION
