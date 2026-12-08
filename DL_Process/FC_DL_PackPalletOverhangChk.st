(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackPalletOverhangChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   托盘货载外伸量校验（含前后/左右两个方向）。
 *   货载超出托盘边缘即为外伸，一般要求单侧 ≤ 50 mm，且不得超托盘对角。
 *   外伸会显著降低堆码稳定性并导致运输中压塌边角，是仓储破损的高频原因。
 *   输出最大外伸量与超限方向，供码垛程序修正层位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4892 硬质直方体运输包装尺寸系列与托盘码放外伸惯例（≤50 mm）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 托盘 600..1400 mm；货载 0..2000 mm；限值 0..100 mm
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rPalletL           : REAL   ｜ 托盘长 mm
// [IN  ] rPalletW           : REAL   ｜ 托盘宽 mm
// [IN  ] rLoadL             : REAL   ｜ 货载长 mm
// [IN  ] rLoadW             : REAL   ｜ 货载宽 mm
// [IN  ] rLimitMm           : REAL   ｜ 允许单侧外伸 mm
// [OUT ] rOverhangL         : REAL   ｜ 长向单侧外伸 mm
// [OUT ] rOverhangW         : REAL   ｜ 宽向单侧外伸 mm
// [OUT ] rMaxOverhang       : REAL   ｜ 最大外伸 mm
// [OUT ] nDir               : INT    ｜ 0 无/1 长向/2 宽向/3 双向
// [OUT ] bPass              : BOOL   ｜ 合格
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: overhang = (load - pallet)/2，负值取 0；pass = max <= limit
// 调用示例 / usage:
//   bOk := FC_DL_PackPalletOverhangChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackPalletOverhangChk : BOOL
VAR_INPUT
    rPalletL       : REAL   ;  // 托盘长 mm
    rPalletW       : REAL   ;  // 托盘宽 mm
    rLoadL         : REAL   ;  // 货载长 mm
    rLoadW         : REAL   ;  // 货载宽 mm
    rLimitMm       : REAL   ;  // 允许单侧外伸 mm

END_VAR
VAR_OUTPUT
    rOverhangL     : REAL   ;  // 长向单侧外伸 mm
    rOverhangW     : REAL   ;  // 宽向单侧外伸 mm
    rMaxOverhang   : REAL   ;  // 最大外伸 mm
    nDir           : INT    ;  // 0 无/1 长向/2 宽向/3 双向
    bPass          : BOOL   ;  // 合格
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_HALF              : REAL   := 2.0        ;  // 单侧折算除数
    DL_MIN_PALLET        : REAL   := 600.0      ;  // 托盘尺寸下限 mm

END_VAR
    bOk := FALSE;
    bPass := FALSE;
    nDir := 0;
    rOverhangL := 0.0;
    rOverhangW := 0.0;
    rMaxOverhang := 0.0;

    IF (rPalletL < DL_MIN_PALLET) OR (rPalletW < DL_MIN_PALLET) THEN
        RETURN;
    END_IF;
    IF (rLoadL <= 0.0) OR (rLoadW <= 0.0) THEN
        RETURN;
    END_IF;
    IF (rLimitMm < 0.0) OR (rLimitMm > 100.0) THEN
        RETURN;
    END_IF;

    // 外伸量按单侧计：两侧总差除以 2；货载小于托盘时取 0（内缩不算外伸）
    rOverhangL := (rLoadL - rPalletL) / DL_HALF;
    IF rOverhangL < 0.0 THEN
        rOverhangL := 0.0;
    END_IF;
    rOverhangW := (rLoadW - rPalletW) / DL_HALF;
    IF rOverhangW < 0.0 THEN
        rOverhangW := 0.0;
    END_IF;

    // 取两个方向的较大值作为判定依据
    rMaxOverhang := rOverhangL;
    IF rOverhangW > rMaxOverhang THEN
        rMaxOverhang := rOverhangW;
    END_IF;

    // 方向标志：便于码垛程序只修正超限的那个方向
    IF (rOverhangL > rLimitMm) AND (rOverhangW > rLimitMm) THEN
        nDir := 3;
    ELSIF rOverhangL > rLimitMm THEN
        nDir := 1;
    ELSIF rOverhangW > rLimitMm THEN
        nDir := 2;
    ELSE
        nDir := 0;
    END_IF;

    IF nDir = 0 THEN
        bPass := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_PackPalletOverhangChk := bOk;
END_FUNCTION
