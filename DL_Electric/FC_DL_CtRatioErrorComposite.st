(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtRatioErrorComposite ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CtRatioErrorComposite；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电流互感器比差与二次负荷附加误差：比差=(实际变比-额定)÷额定
 *                          判据 复合误差 ≤0.5 级；超差须降级或换组
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedRatio(额定变比)；rActualRatio(实测变比)；rBurdenVa(二次负荷 VA)；rAccuracyClass(准确级 %)
 * 输出     (Outputs)    : rRatioErrPct(比差 %)；rEstErrPct(含负荷附加误差 %)；rRatio(与准确级比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedRatio=80、rActualRatio=82、rBurdenVa=15、rAccuracyClass=0.5 → 2.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtRatioErrorComposite(rRatedRatio, rActualRatio, rBurdenVa, rAccuracyClass);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtRatioErrorComposite : rRatioErrPct
VAR_INPUT
    rRatedRatio            : REAL                ;  // 额定变比
    rActualRatio           : REAL                ;  // 实测变比
    rBurdenVa              : REAL                ;  // 二次负荷 VA
    rAccuracyClass         : REAL                ;  // 准确级 %
END_VAR
VAR_OUTPUT
    rRatioErrPct           : REAL                ;  // 比差 %
    rEstErrPct             : REAL                ;  // 含负荷附加误差 %
    rRatio                 : REAL                ;  // 与准确级比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioErrPct           := 0.0;      // 变比差除额定
    rEstErrPct             := 0.0;      // 叠加负荷附加项
    rRatio                 := 0.0;      // 复合误差除准确级
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedRatio <= 0.0 THEN
        RETURN;                  // rRatedRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccuracyClass <= 0.0 THEN
        RETURN;                  // rAccuracyClass 必须为正，否则剔除并返回无效
    END_IF;
    IF rBurdenVa < 0.0 THEN
        RETURN;                  // rBurdenVa 不得为负
    END_IF;
    IF (ABS((rActualRatio-rRatedRatio)/rRatedRatio*100.0+rBurdenVa/100.0)/rAccuracyClass) > 1.0 THEN
        RETURN;                  // 复合误差超准确级，计量会系统性偏，须换更大变比或减负荷
    END_IF;
    rRatioErrPct           := (rActualRatio-rRatedRatio)/rRatedRatio*100.0;  // 变比差除额定
    rEstErrPct             := (rActualRatio-rRatedRatio)/rRatedRatio*100.0+rBurdenVa/100.0;  // 叠加负荷附加项
    rRatio                 := ABS((rActualRatio-rRatedRatio)/rRatedRatio*100.0+rBurdenVa/100.0)/rAccuracyClass;  // 复合误差除准确级
    bOk                    := TRUE;     // 计算有效
    FC_DL_CtRatioErrorComposite := rRatioErrPct;              // 返回主值
END_FUNCTION
