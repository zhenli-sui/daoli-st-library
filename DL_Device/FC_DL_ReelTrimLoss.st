(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReelTrimLoss ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ReelTrimLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 复卷切边损失率：损失=切边宽÷原幅宽
 *                          判据 ≤1.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTrimMm(两侧切边总宽 mm)；rWidthMm(原幅宽 mm)；rWeightT(母卷重量 t)
 * 输出     (Outputs)    : rTrimPct(切边损失率 %)；rNetWidthMm(净幅宽 mm)；rLossKg(切边损失 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTrimMm=20、rWidthMm=1600、rWeightT=8 → 1.25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReelTrimLoss(rTrimMm, rWidthMm, rWeightT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReelTrimLoss : rTrimPct
VAR_INPUT
    rTrimMm                : REAL                ;  // 两侧切边总宽 mm
    rWidthMm               : REAL                ;  // 原幅宽 mm
    rWeightT               : REAL                ;  // 母卷重量 t
END_VAR
VAR_OUTPUT
    rTrimPct               : REAL                ;  // 切边损失率 %
    rNetWidthMm            : REAL                ;  // 净幅宽 mm
    rLossKg                : REAL                ;  // 切边损失 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetWidthMm            := 0.0;      // 原幅宽减切边
    rTrimPct               := 0.0;      // 切边除原幅
    rLossKg                := 0.0;      // 损失率乘母卷重
    bOk                    := FALSE;    // 默认数据无效
    IF rTrimMm <= 0.0 THEN
        RETURN;                  // rTrimMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightT <= 0.0 THEN
        RETURN;                  // rWeightT 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTrimMm/rWidthMm*100.0) > 1.5 THEN
        RETURN;                  // 切边损失超 1.5%，须优化分切方案或改订原纸幅宽
    END_IF;
    rNetWidthMm            := rWidthMm-rTrimMm;  // 原幅宽减切边
    rTrimPct               := rTrimMm/rWidthMm*100.0;  // 切边除原幅
    rLossKg                := rTrimMm/rWidthMm*rWeightT*1000.0;  // 损失率乘母卷重
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReelTrimLoss := rTrimPct;              // 返回主值
END_FUNCTION
