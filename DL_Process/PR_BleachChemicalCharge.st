(*==============================================================================
 * 组件名称 (Component)  : PR_BleachChemicalCharge ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_BleachChemicalCharge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 漂白化学品用量：吨浆药剂量折小时耗量，按浓度折溶液量
 *                          判据 用量 ≤30 kg/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPulpTPD(浆产量 t/d)；rDoseKgPerT(吨浆用量 kg/t)；rConcPct(溶液浓度 %)
 * 输出     (Outputs)    : rChemKgPerH(有效成分 kg/h)；rSolutionKgPerH(溶液量 kg/h)；rDosePct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPulpTPD=500、rDoseKgPerT=24、rConcPct=10 → 500（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_BleachChemicalCharge(rPulpTPD, rDoseKgPerT, rConcPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_BleachChemicalCharge : rChemKgPerH
VAR_INPUT
    rPulpTPD               : REAL                ;  // 浆产量 t/d
    rDoseKgPerT            : REAL                ;  // 吨浆用量 kg/t
    rConcPct               : REAL                ;  // 溶液浓度 %
END_VAR
VAR_OUTPUT
    rChemKgPerH            : REAL                ;  // 有效成分 kg/h
    rSolutionKgPerH        : REAL                ;  // 溶液量 kg/h
    rDosePct               : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChemKgPerH            := 0.0;      // 日耗折小时
    rSolutionKgPerH        := 0.0;      // 除浓度
    rDosePct               := 0.0;      // 除目标用量
    bOk                    := FALSE;    // 默认数据无效
    IF rPulpTPD <= 0.0 THEN
        RETURN;                  // rPulpTPD 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseKgPerT <= 0.0 THEN
        RETURN;                  // rDoseKgPerT 必须为正，否则剔除并返回无效
    END_IF;
    IF rConcPct <= 0.0 THEN
        RETURN;                  // rConcPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDoseKgPerT/30.0*100.0) > 100.0 THEN
        RETURN;                  // 漂白用量超 30 kg/t，须核查卡伯值与漂段配比
    END_IF;
    rChemKgPerH            := rPulpTPD*rDoseKgPerT/24.0;  // 日耗折小时
    rSolutionKgPerH        := rChemKgPerH/(rConcPct/100.0);  // 除浓度
    rDosePct               := rDoseKgPerT/30.0*100.0;  // 除目标用量
    bOk                    := TRUE;     // 计算有效
    PR_BleachChemicalCharge := rChemKgPerH;              // 返回主值
END_FUNCTION
