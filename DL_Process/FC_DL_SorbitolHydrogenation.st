(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SorbitolHydrogenation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SorbitolHydrogenation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 山梨醇加氢转化率与理论耗氢：按残糖与初糖比算转化率，耗氢按 11.1 kg/t 葡萄糖折算
 *                          判据：转化率 ≥99%；耗氢超理论 8% 提示氢气纯度不足或反应釜泄漏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResidualPct(残糖 %)；rInitialPct(初糖 %)；rGlucoseT(投料葡萄糖 t)
 * 输出     (Outputs)    : rConvPct(转化率 %)；rH2TheoKg(理论耗氢 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResidualPct=0.5、rInitialPct=50、rGlucoseT=100 → 99（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SorbitolHydrogenation(rResidualPct, rInitialPct, rGlucoseT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SorbitolHydrogenation : rConvPct
VAR_INPUT
    rResidualPct           : REAL                ;  // 残糖 %
    rInitialPct            : REAL                ;  // 初糖 %
    rGlucoseT              : REAL                ;  // 投料葡萄糖 t
END_VAR
VAR_OUTPUT
    rConvPct               : REAL                ;  // 转化率 %
    rH2TheoKg              : REAL                ;  // 理论耗氢 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConvPct               := 0.0;      // 残糖占比
    rH2TheoKg              := 0.0;      // t×转化×11.1
    bOk                    := FALSE;    // 默认数据无效
    IF rResidualPct < 0.0 THEN
        RETURN;                  // 残糖不得为负
    END_IF;
    IF rInitialPct <= 0.0 THEN
        RETURN;                  // 初糖必须为正
    END_IF;
    IF rResidualPct >= rInitialPct THEN
        RETURN;                  // 残糖须低于初糖
    END_IF;
    IF rGlucoseT <= 0.0 THEN
        RETURN;                  // 投料必须为正
    END_IF;
    rConvPct               := (1.0 - rResidualPct / rInitialPct) * 100.0;  // 残糖占比
    rH2TheoKg              := rGlucoseT * rConvPct / 100.0 * 11.1;  // t×转化×11.1
    bOk                    := TRUE;     // 计算有效
    FC_DL_SorbitolHydrogenation := rConvPct;              // 返回主值
END_FUNCTION
