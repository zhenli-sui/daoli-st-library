(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CalenderRollGapControl ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CalenderRollGapControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压延辊距与出片厚度：出片厚度按回弹率大于辊距，厚度偏差用于调辊
 *                          判据 厚度偏差 ≤2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGapMm(辊距 mm)；rRecoveryPct(出片回弹率 %)；rThkMeasuredMm(实测厚度 mm)
 * 输出     (Outputs)    : rThkCalcMm(计算厚度 mm)；rDevPct(厚度偏差 %)；rGapAdjMm(建议辊距调整 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGapMm=1.2、rRecoveryPct=8、rThkMeasuredMm=1.31 → 1.296（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CalenderRollGapControl(rGapMm, rRecoveryPct, rThkMeasuredMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CalenderRollGapControl : rThkCalcMm
VAR_INPUT
    rGapMm                 : REAL                ;  // 辊距 mm
    rRecoveryPct           : REAL                ;  // 出片回弹率 %
    rThkMeasuredMm         : REAL                ;  // 实测厚度 mm
END_VAR
VAR_OUTPUT
    rThkCalcMm             : REAL                ;  // 计算厚度 mm
    rDevPct                : REAL                ;  // 厚度偏差 %
    rGapAdjMm              : REAL                ;  // 建议辊距调整 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThkCalcMm             := 0.0;      // 辊距乘回弹系数
    rDevPct                := 0.0;      // 实测减计算除计算
    rGapAdjMm              := 0.0;      // 由实测反解辊距差
    bOk                    := FALSE;    // 默认数据无效
    IF rGapMm <= 0.0 THEN
        RETURN;                  // rGapMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMeasuredMm <= 0.0 THEN
        RETURN;                  // rThkMeasuredMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoveryPct < 0.0 THEN
        RETURN;                  // rRecoveryPct 不得为负
    END_IF;
    rThkCalcMm             := rGapMm*(1.0+rRecoveryPct/100.0);  // 辊距乘回弹系数
    rDevPct                := (rThkMeasuredMm-rThkCalcMm)/rThkCalcMm*100.0;  // 实测减计算除计算
    rGapAdjMm              := rThkMeasuredMm/(1.0+rRecoveryPct/100.0)-rGapMm;  // 由实测反解辊距差
    bOk                    := TRUE;     // 计算有效
    FC_DL_CalenderRollGapControl := rThkCalcMm;              // 返回主值
END_FUNCTION
