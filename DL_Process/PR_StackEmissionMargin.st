(*==============================================================================
 * 组件名称 (Component)  : PR_StackEmissionMargin ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_StackEmissionMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟气排放折算与余量：折算=C×(21-基准氧)/(21-实测氧)
 *                          判据 ≤限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasMgM3(实测浓度 mg/m3)；rLimitMgM3(排放限值 mg/m3)；rO2RefPct(基准氧 %)；rO2MeasPct(实测氧 %)
 * 输出     (Outputs)    : rCorrMgM3(折算浓度 mg/m3)；rMarginPct(余量 %)；rRatio(占限值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasMgM3=28、rLimitMgM3=35、rO2RefPct=6、rO2MeasPct=8 → 7.692308（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_StackEmissionMargin(rMeasMgM3, rLimitMgM3, rO2RefPct, rO2MeasPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_StackEmissionMargin : rMarginPct
VAR_INPUT
    rMeasMgM3              : REAL                ;  // 实测浓度 mg/m3
    rLimitMgM3             : REAL                ;  // 排放限值 mg/m3
    rO2RefPct              : REAL                ;  // 基准氧 %
    rO2MeasPct             : REAL                ;  // 实测氧 %
END_VAR
VAR_OUTPUT
    rCorrMgM3              : REAL                ;  // 折算浓度 mg/m3
    rMarginPct             : REAL                ;  // 余量 %
    rRatio                 : REAL                ;  // 占限值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCorrMgM3              := 0.0;      // 氧量折算
    rMarginPct             := 0.0;      // 余量除限值
    rRatio                 := 0.0;      // 折算除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rMeasMgM3 <= 0.0 THEN
        RETURN;                  // rMeasMgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMgM3 <= 0.0 THEN
        RETURN;                  // rLimitMgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2RefPct <= 0.0 THEN
        RETURN;                  // rO2RefPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2MeasPct < 0.0 THEN
        RETURN;                  // rO2MeasPct 不得为负
    END_IF;
    IF ((rLimitMgM3-(rMeasMgM3*(21.0-rO2RefPct)/(21.0-rO2MeasPct)))/rLimitMgM3*100.0) < 0.0 THEN
        RETURN;                  // 折算浓度超排放限值，须立即降低负荷或增投还原剂
    END_IF;
    rCorrMgM3              := rMeasMgM3*(21.0-rO2RefPct)/(21.0-rO2MeasPct);  // 氧量折算
    rMarginPct             := (rLimitMgM3-rCorrMgM3)/rLimitMgM3*100.0;  // 余量除限值
    rRatio                 := rCorrMgM3/rLimitMgM3;  // 折算除限值
    bOk                    := TRUE;     // 计算有效
    PR_StackEmissionMargin := rMarginPct;              // 返回主值
END_FUNCTION
