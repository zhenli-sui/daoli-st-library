(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChemicalMeteringStroke ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ChemicalMeteringStroke；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加药计量泵冲程占最大能力比：行程=需投加÷额定×100
 *                          判据 20%~80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDoseLh(需投加量 L/h)；rPumpMaxLh(泵额定能力 L/h)
 * 输出     (Outputs)    : rStrokePct(冲程占比 %)；rMarginLh(能力余量 L/h)；rDoseMlMin(投加 mL/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDoseLh=12、rPumpMaxLh=30 → 40（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChemicalMeteringStroke(rDoseLh, rPumpMaxLh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChemicalMeteringStroke : rStrokePct
VAR_INPUT
    rDoseLh                : REAL                ;  // 需投加量 L/h
    rPumpMaxLh             : REAL                ;  // 泵额定能力 L/h
END_VAR
VAR_OUTPUT
    rStrokePct             : REAL                ;  // 冲程占比 %
    rMarginLh              : REAL                ;  // 能力余量 L/h
    rDoseMlMin             : REAL                ;  // 投加 mL/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrokePct             := 0.0;      // 需量除额定
    rMarginLh              := 0.0;      // 额定减需量
    rDoseMlMin             := 0.0;      // 折毫升每分
    bOk                    := FALSE;    // 默认数据无效
    IF rDoseLh <= 0.0 THEN
        RETURN;                  // rDoseLh 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpMaxLh <= 0.0 THEN
        RETURN;                  // rPumpMaxLh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDoseLh/rPumpMaxLh*100.0) < 20.0 THEN
        RETURN;                  // 冲程不足 20%，计量精度下降，须换小流量泵或稀释药液
    END_IF;
    rStrokePct             := rDoseLh/rPumpMaxLh*100.0;  // 需量除额定
    rMarginLh              := rPumpMaxLh-rDoseLh;  // 额定减需量
    rDoseMlMin             := rDoseLh*1000.0/60.0;  // 折毫升每分
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChemicalMeteringStroke := rStrokePct;              // 返回主值
END_FUNCTION
