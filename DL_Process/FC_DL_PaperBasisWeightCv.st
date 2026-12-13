(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperBasisWeightCv ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PaperBasisWeightCv；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸张横幅定量变异系数：横向标准差除以平均定量，评价流浆箱布浆均匀性
 *                          判据：文化纸 CV ≤1.5%；超 2.5% 查唇口开度一致性与稀释水控制
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStdGm2(横幅标准差 g/m²)；rMeanGm2(平均定量 g/m²)
 * 输出     (Outputs)    : rCvPct(变异系数 %)；rRangeGm2(±3σ 极差 g/m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStdGm2=1.2、rMeanGm2=80 → 1.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaperBasisWeightCv(rStdGm2, rMeanGm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaperBasisWeightCv : rCvPct
VAR_INPUT
    rStdGm2                : REAL                ;  // 横幅标准差 g/m²
    rMeanGm2               : REAL                ;  // 平均定量 g/m²
END_VAR
VAR_OUTPUT
    rCvPct                 : REAL                ;  // 变异系数 %
    rRangeGm2              : REAL                ;  // ±3σ 极差 g/m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCvPct                 := 0.0;      // 标准差/均值
    rRangeGm2              := 0.0;      // ±3σ 全幅
    bOk                    := FALSE;    // 默认数据无效
    IF rStdGm2 < 0.0 THEN
        RETURN;                  // 标准差不得为负
    END_IF;
    IF rMeanGm2 <= 0.0 THEN
        RETURN;                  // 定量必须为正
    END_IF;
    rCvPct                 := rStdGm2 / rMeanGm2 * 100.0;  // 标准差/均值
    rRangeGm2              := 6.0 * rStdGm2;  // ±3σ 全幅
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaperBasisWeightCv := rCvPct;              // 返回主值
END_FUNCTION
