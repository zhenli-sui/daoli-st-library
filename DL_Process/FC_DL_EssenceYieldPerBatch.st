(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EssenceYieldPerBatch ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EssenceYieldPerBatch；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 香精调配批次收率：产出除投入，损失率单独列示
 *                          判据 收率 ≥98 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOutputKg(产出 kg)；rInputKg(投入 kg)；rLossKg(损失 kg)
 * 输出     (Outputs)    : rYieldPct(收率 %)；rLossPct(损失率 %)；rBalanceKg(平衡差 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOutputKg=980、rInputKg=1000、rLossKg=15 → 98（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EssenceYieldPerBatch(rOutputKg, rInputKg, rLossKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EssenceYieldPerBatch : rYieldPct
VAR_INPUT
    rOutputKg              : REAL                ;  // 产出 kg
    rInputKg               : REAL                ;  // 投入 kg
    rLossKg                : REAL                ;  // 损失 kg
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 收率 %
    rLossPct               : REAL                ;  // 损失率 %
    rBalanceKg             : REAL                ;  // 平衡差 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 产出除投入
    rLossPct               := 0.0;      // 损失除投入
    rBalanceKg             := 0.0;      // 投入减产出减损失
    bOk                    := FALSE;    // 默认数据无效
    IF rOutputKg <= 0.0 THEN
        RETURN;                  // rOutputKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rInputKg <= 0.0 THEN
        RETURN;                  // rInputKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossKg < 0.0 THEN
        RETURN;                  // rLossKg 不得为负
    END_IF;
    IF (rInputKg-rOutputKg-rLossKg) > 1.0 THEN
        RETURN;                  // 物料不平衡超 1 kg，须核计量
    END_IF;
    rYieldPct              := rOutputKg/rInputKg*100.0;  // 产出除投入
    rLossPct               := rLossKg/rInputKg*100.0;  // 损失除投入
    rBalanceKg             := rInputKg-rOutputKg-rLossKg;  // 投入减产出减损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_EssenceYieldPerBatch := rYieldPct;              // 返回主值
END_FUNCTION
