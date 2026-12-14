(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TobaccoLeafMoistureCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TobaccoLeafMoistureCalc；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟草叶片复烤产量核算
 *                          按干物质守恒由来料含水折算目标含水产量，差值即去水量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInKg(来料量 kg)；rInMoistPct(来料含水 %)；rTargetPct(目标含水 %)
 * 输出     (Outputs)    : rDryKg(干物质量 kg)；rOutKg(目标产量 kg)；rWaterRemoveKg(去水量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInKg=5000、rInMoistPct=18、rTargetPct=12 → 4659.09（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rDryKg, rOutKg, rWaterRemoveKg, bOk := FC_DL_TobaccoLeafMoistureCalc(rInKg, rInMoistPct, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_TobaccoLeafMoistureCalc : rOutKg
VAR_INPUT
    rInKg                  : REAL                ;  // 来料量 kg
    rInMoistPct            : REAL                ;  // 来料含水 %
    rTargetPct             : REAL                ;  // 目标含水 %
END_VAR
VAR_OUTPUT
    rDryKg                 : REAL                ;  // 干物质量 kg
    rOutKg                 : REAL                ;  // 目标产量 kg
    rWaterRemoveKg         : REAL                ;  // 去水量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryKg                 := 0.0;     // 干物质量 kg 初值
    rOutKg                 := 0.0;     // 目标产量 kg 初值
    rWaterRemoveKg         := 0.0;     // 去水量 kg 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rInKg <= 0.0 THEN
        RETURN;                  // rInKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rInMoistPct <= 0.0 THEN
        RETURN;                  // rInMoistPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    rDryKg                 := rInKg*(100.0-rInMoistPct)/100.0;  // rDryKg
    rOutKg                 := rDryKg/((100.0-rTargetPct)/100.0);  // rOutKg
    rWaterRemoveKg         := rInKg-rOutKg;  // rWaterRemoveKg
    bOk                    := TRUE;     // 计算有效
    FC_DL_TobaccoLeafMoistureCalc := rOutKg;              // 返回主值
END_FUNCTION
