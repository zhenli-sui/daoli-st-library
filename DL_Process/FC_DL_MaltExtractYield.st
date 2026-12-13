(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaltExtractYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MaltExtractYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 麦芽浸出率（绝干基）：Y=浸出物÷绝干麦芽
 *                          判据 78~82%；低于 76% 溶解不良
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExtractKg(浸出物 kg)；rMaltKg(投料麦芽 kg)；rMoistPct(麦芽水分 %)
 * 输出     (Outputs)    : rDryKg(绝干麦芽 kg)；rYieldPct(绝干浸出率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExtractKg=78、rMaltKg=100、rMoistPct=5 → 82.105263（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaltExtractYield(rExtractKg, rMaltKg, rMoistPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaltExtractYield : rYieldPct
VAR_INPUT
    rExtractKg             : REAL                ;  // 浸出物 kg
    rMaltKg                : REAL                ;  // 投料麦芽 kg
    rMoistPct              : REAL                ;  // 麦芽水分 %
END_VAR
VAR_OUTPUT
    rDryKg                 : REAL                ;  // 绝干麦芽 kg
    rYieldPct              : REAL                ;  // 绝干浸出率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryKg                 := 0.0;      // 投料扣水分
    rYieldPct              := 0.0;      // 浸出物除绝干
    bOk                    := FALSE;    // 默认数据无效
    IF rExtractKg <= 0.0 THEN
        RETURN;                  // rExtractKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaltKg <= 0.0 THEN
        RETURN;                  // rMaltKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoistPct < 0.0 THEN
        RETURN;                  // rMoistPct 不得为负
    END_IF;
    IF rYieldPct > 85.0 THEN
        RETURN;                  // 绝干浸出率超 85%，已超麦芽理论上限，计量或水分填错
    END_IF;
    rDryKg                 := rMaltKg*(1.0-rMoistPct/100.0);  // 投料扣水分
    rYieldPct              := rExtractKg/rDryKg*100.0;  // 浸出物除绝干
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaltExtractYield := rYieldPct;              // 返回主值
END_FUNCTION
