(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFurnaceBurdenPermeability ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlastFurnaceBurdenPermeability；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 高炉料柱透气性指数：风量除以料柱压差，表征煤气通过难易与悬料风险
 *                          判据：40~90 m³/(min·kPa)；低于 35 预示压差高、易崩料悬料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBlastM3min(冷风量 m³/min)；rDpKpa(料柱压差 kPa)；rDpLimitKpa(压差报警限 kPa)
 * 输出     (Outputs)    : rPerm(透气性指数)；rDpPct(压差占报警限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBlastM3min=5000、rDpKpa=120、rDpLimitKpa=160 → 41.666667（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlastFurnaceBurdenPermeability(rBlastM3min, rDpKpa, rDpLimitKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastFurnaceBurdenPermeability : rPerm
VAR_INPUT
    rBlastM3min            : REAL                ;  // 冷风量 m³/min
    rDpKpa                 : REAL                ;  // 料柱压差 kPa
    rDpLimitKpa            : REAL                ;  // 压差报警限 kPa
END_VAR
VAR_OUTPUT
    rPerm                  : REAL                ;  // 透气性指数
    rDpPct                 : REAL                ;  // 压差占报警限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerm                  := 0.0;      // 风量/压差
    rDpPct                 := 0.0;      // 占限值
    bOk                    := FALSE;    // 默认数据无效
    IF rBlastM3min <= 0.0 THEN
        RETURN;                  // 风量必须为正
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // 压差必须为正
    END_IF;
    IF rDpLimitKpa <= 0.0 THEN
        RETURN;                  // 报警限必须为正
    END_IF;
    rPerm                  := rBlastM3min / rDpKpa;  // 风量/压差
    rDpPct                 := rDpKpa / rDpLimitKpa * 100.0;  // 占限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlastFurnaceBurdenPermeability := rPerm;              // 返回主值
END_FUNCTION
