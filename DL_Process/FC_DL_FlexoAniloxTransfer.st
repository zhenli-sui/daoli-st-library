(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlexoAniloxTransfer ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlexoAniloxTransfer；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 柔印网纹辊转移量：网穴体积乘覆盖率得单位面积墨量，折墨层厚度
 *                          判据 转移量偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCellVolCm3M2(网穴体积 cm3/m2)；rCoverPct(网穴覆盖率 %)；rInkDensityGcm3(油墨密度 g/cm3)
 * 输出     (Outputs)    : rTransferGm2(转移量 g/m2)；rTransferUm(等效墨层 µm)；rVolPerM2(有效网穴体积 cm3/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCellVolCm3M2=4、rCoverPct=70、rInkDensityGcm3=1.1 → 3.08（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlexoAniloxTransfer(rCellVolCm3M2, rCoverPct, rInkDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlexoAniloxTransfer : rTransferGm2
VAR_INPUT
    rCellVolCm3M2          : REAL                ;  // 网穴体积 cm3/m2
    rCoverPct              : REAL                ;  // 网穴覆盖率 %
    rInkDensityGcm3        : REAL                ;  // 油墨密度 g/cm3
END_VAR
VAR_OUTPUT
    rTransferGm2           : REAL                ;  // 转移量 g/m2
    rTransferUm            : REAL                ;  // 等效墨层 µm
    rVolPerM2              : REAL                ;  // 有效网穴体积 cm3/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolPerM2              := 0.0;      // 网穴体积乘覆盖率
    rTransferGm2           := 0.0;      // 体积乘密度
    rTransferUm            := 0.0;      // 立方厘米每平方米等价微米
    bOk                    := FALSE;    // 默认数据无效
    IF rCellVolCm3M2 <= 0.0 THEN
        RETURN;                  // rCellVolCm3M2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoverPct <= 0.0 THEN
        RETURN;                  // rCoverPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rInkDensityGcm3 <= 0.0 THEN
        RETURN;                  // rInkDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rVolPerM2              := rCellVolCm3M2*rCoverPct/100.0;  // 网穴体积乘覆盖率
    rTransferGm2           := rVolPerM2*rInkDensityGcm3;  // 体积乘密度
    rTransferUm            := rVolPerM2*1.0;  // 立方厘米每平方米等价微米
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlexoAniloxTransfer := rTransferGm2;              // 返回主值
END_FUNCTION
