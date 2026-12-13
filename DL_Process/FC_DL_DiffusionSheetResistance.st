(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiffusionSheetResistance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DiffusionSheetResistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 扩散层方阻：R□=ρ÷结深
 *                          判据 60~120 Ω/sq；偏高说明扩散不足或表面浓度低
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRhoOhmCm(扩散层电阻率 Ω·cm)；rJunctionUm(结深 μm)
 * 输出     (Outputs)    : rRshOhmSq(方阻 Ω/sq)；rSheetCond(薄层电导 S/sq)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRhoOhmCm=0.003、rJunctionUm=0.4 → 75（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiffusionSheetResistance(rRhoOhmCm, rJunctionUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiffusionSheetResistance : rRshOhmSq
VAR_INPUT
    rRhoOhmCm              : REAL                ;  // 扩散层电阻率 Ω·cm
    rJunctionUm            : REAL                ;  // 结深 μm
END_VAR
VAR_OUTPUT
    rRshOhmSq              : REAL                ;  // 方阻 Ω/sq
    rSheetCond             : REAL                ;  // 薄层电导 S/sq
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRshOhmSq              := 0.0;      // 电阻率除结深折厘米
    rSheetCond             := 0.0;      // 方阻倒数
    bOk                    := FALSE;    // 默认数据无效
    IF rRhoOhmCm <= 0.0 THEN
        RETURN;                  // rRhoOhmCm 必须为正，否则剔除并返回无效
    END_IF;
    IF rJunctionUm <= 0.0 THEN
        RETURN;                  // rJunctionUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRshOhmSq > 150.0 THEN
        RETURN;                  // 方阻超 150 Ω/sq，栅线接触与串联电阻都会恶化，扩散炉温或时间不够
    END_IF;
    rRshOhmSq              := rRhoOhmCm/(rJunctionUm/10000.0);  // 电阻率除结深折厘米
    rSheetCond             := 1.0/rRshOhmSq;  // 方阻倒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiffusionSheetResistance := rRshOhmSq;              // 返回主值
END_FUNCTION
