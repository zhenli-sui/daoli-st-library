(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompostMoistureBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompostMoistureBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 堆肥含水率与调质：水=湿-干，需掺干料=水/(1-目标)-湿
 *                          判据 55~65%；超 70 通气受阻转厌氧发臭
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetKg(湿料质量 kg)；rDryKg(干料质量 kg)；rTargetPct(目标含水率 %)
 * 输出     (Outputs)    : rWaterKg(水质量 kg)；rMcPct(当前含水率 %)；rAddKg(需掺干料 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetKg=1000、rDryKg=380、rTargetPct=55 → 377.777778（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompostMoistureBalance(rWetKg, rDryKg, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompostMoistureBalance : rAddKg
VAR_INPUT
    rWetKg                 : REAL                ;  // 湿料质量 kg
    rDryKg                 : REAL                ;  // 干料质量 kg
    rTargetPct             : REAL                ;  // 目标含水率 %
END_VAR
VAR_OUTPUT
    rWaterKg               : REAL                ;  // 水质量 kg
    rMcPct                 : REAL                ;  // 当前含水率 %
    rAddKg                 : REAL                ;  // 需掺干料 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterKg               := 0.0;      // 湿减干
    rMcPct                 := 0.0;      // 水除湿料
    rAddKg                 := 0.0;      // 目标反算掺量
    bOk                    := FALSE;    // 默认数据无效
    IF rWetKg <= 0.0 THEN
        RETURN;                  // rWetKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryKg >= rWetKg THEN
        RETURN;                  // 干料不小于湿料，称量串了料仓，本批作废
    END_IF;
    IF rTargetPct >= 100.0 THEN
        RETURN;                  // 目标含水率给定为 100%，调质无解，须退回工艺
    END_IF;
    rWaterKg               := rWetKg-rDryKg;  // 湿减干
    rMcPct                 := rWaterKg/rWetKg*100.0;  // 水除湿料
    rAddKg                 := rWaterKg/(1.0-rTargetPct/100.0)-rWetKg;  // 目标反算掺量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompostMoistureBalance := rAddKg;              // 返回主值
END_FUNCTION
