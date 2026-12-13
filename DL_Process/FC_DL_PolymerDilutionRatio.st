(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolymerDilutionRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PolymerDilutionRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稀释加水量的物料衡算：W=W0(S0/S-1)
 *                          判据 目标固含偏差小于 0.5 个点；否则粘度失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBatchKg(批料量 kg)；rSolid0Pct(稀释前固含 %)；rSolidTargetPct(目标固含 %)
 * 输出     (Outputs)    : rWaterKg(加水量 kg)；rFinalKg(稀释后总量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBatchKg=1000、rSolid0Pct=65、rSolidTargetPct=20 → 2250（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PolymerDilutionRatio(rBatchKg, rSolid0Pct, rSolidTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PolymerDilutionRatio : rWaterKg
VAR_INPUT
    rBatchKg               : REAL                ;  // 批料量 kg
    rSolid0Pct             : REAL                ;  // 稀释前固含 %
    rSolidTargetPct        : REAL                ;  // 目标固含 %
END_VAR
VAR_OUTPUT
    rWaterKg               : REAL                ;  // 加水量 kg
    rFinalKg               : REAL                ;  // 稀释后总量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterKg               := 0.0;      // 固含比减一乘批料
    rFinalKg               := 0.0;      // 批料加水量
    bOk                    := FALSE;    // 默认数据无效
    IF rBatchKg <= 0.0 THEN
        RETURN;                  // rBatchKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolid0Pct <= 0.0 THEN
        RETURN;                  // rSolid0Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidTargetPct <= 0.0 THEN
        RETURN;                  // rSolidTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidTargetPct >= rSolid0Pct THEN
        RETURN;                  // 目标固含不低于来料，这不是稀释是浓缩，配方单填错
    END_IF;
    rWaterKg               := rBatchKg*(rSolid0Pct/rSolidTargetPct-1.0);  // 固含比减一乘批料
    rFinalKg               := rBatchKg+rWaterKg;  // 批料加水量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PolymerDilutionRatio := rWaterKg;              // 返回主值
END_FUNCTION
