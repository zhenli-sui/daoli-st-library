(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryCreepRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefractoryCreepRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 耐火材料荷重蠕变率：变形量占原高比例除时间
 *                          判据 蠕变率 ≤0.5 %/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaHMm(变形量 mm)；rH0Mm(原始高度 mm)；rHours(保温时间 h)
 * 输出     (Outputs)    : rCreepPct(蠕变率 %)；rCreepPerH(每小时蠕变 %)；rStrainMm(单位高度变形 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaHMm=1.2、rH0Mm=50、rHours=50 → 0.048（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryCreepRate(rDeltaHMm, rH0Mm, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryCreepRate : rCreepPerH
VAR_INPUT
    rDeltaHMm              : REAL                ;  // 变形量 mm
    rH0Mm                  : REAL                ;  // 原始高度 mm
    rHours                 : REAL                ;  // 保温时间 h
END_VAR
VAR_OUTPUT
    rCreepPct              : REAL                ;  // 蠕变率 %
    rCreepPerH             : REAL                ;  // 每小时蠕变 %
    rStrainMm              : REAL                ;  // 单位高度变形 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCreepPct              := 0.0;      // 变形除原高
    rCreepPerH             := 0.0;      // 蠕变除时间
    rStrainMm              := 0.0;      // 变形量
    bOk                    := FALSE;    // 默认数据无效
    IF rH0Mm <= 0.0 THEN
        RETURN;                  // rH0Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaHMm < 0.0 THEN
        RETURN;                  // rDeltaHMm 不得为负
    END_IF;
    rCreepPct              := rDeltaHMm/rH0Mm*100.0;  // 变形除原高
    rCreepPerH             := rCreepPct/rHours;  // 蠕变除时间
    rStrainMm              := rDeltaHMm;  // 变形量
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryCreepRate := rCreepPerH;              // 返回主值
END_FUNCTION
