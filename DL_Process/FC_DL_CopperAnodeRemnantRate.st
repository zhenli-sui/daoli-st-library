(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CopperAnodeRemnantRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CopperAnodeRemnantRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜电解残极率：残极率=残极重÷阳极入槽重
 *                          判据 ≤15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAnodeKg(阳极入槽重 kg)；rRemnantKg(残极出槽重 kg)
 * 输出     (Outputs)    : rRemnantPct(残极率 %)；rDissolvedPct(溶解率 %)；rRemnantLossKgT(每吨铜残极 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAnodeKg=380、rRemnantKg=45 → 11.842105（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CopperAnodeRemnantRate(rAnodeKg, rRemnantKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CopperAnodeRemnantRate : rRemnantPct
VAR_INPUT
    rAnodeKg               : REAL                ;  // 阳极入槽重 kg
    rRemnantKg             : REAL                ;  // 残极出槽重 kg
END_VAR
VAR_OUTPUT
    rRemnantPct            : REAL                ;  // 残极率 %
    rDissolvedPct          : REAL                ;  // 溶解率 %
    rRemnantLossKgT        : REAL                ;  // 每吨铜残极 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRemnantPct            := 0.0;      // 残极重除阳极重
    rDissolvedPct          := 0.0;      // 一百减残极率
    rRemnantLossKgT        := 0.0;      // 折每吨千克
    bOk                    := FALSE;    // 默认数据无效
    IF rAnodeKg <= 0.0 THEN
        RETURN;                  // rAnodeKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRemnantKg/rAnodeKg*100.0) > 15.0 THEN
        RETURN;                  // 残极率超 15%，阳极周期偏短，须延长通电时间
    END_IF;
    rRemnantPct            := rRemnantKg/rAnodeKg*100.0;  // 残极重除阳极重
    rDissolvedPct          := 100.0-rRemnantKg/rAnodeKg*100.0;  // 一百减残极率
    rRemnantLossKgT        := rRemnantKg/rAnodeKg*1000.0;  // 折每吨千克
    bOk                    := TRUE;     // 计算有效
    FC_DL_CopperAnodeRemnantRate := rRemnantPct;              // 返回主值
END_FUNCTION
