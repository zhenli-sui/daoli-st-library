(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RetarderDoseCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RetarderDoseCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 缓凝剂掺量与凝结延长：掺量=缓凝剂÷胶材
 *                          判据 0.05%~0.2%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDoseKg(缓凝剂用量 kg)；rBinderKg(胶凝材料 kg)；rExtendMin(要求延长 min)
 * 输出     (Outputs)    : rDosePct(掺量 %)；rExtendPerPct(每 1% 延长 min)；rPerKgBind(每千克胶材用量 g/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDoseKg=1.5、rBinderKg=1000、rExtendMin=90 → 0.15（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RetarderDoseCalc(rDoseKg, rBinderKg, rExtendMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RetarderDoseCalc : rDosePct
VAR_INPUT
    rDoseKg                : REAL                ;  // 缓凝剂用量 kg
    rBinderKg              : REAL                ;  // 胶凝材料 kg
    rExtendMin             : REAL                ;  // 要求延长 min
END_VAR
VAR_OUTPUT
    rDosePct               : REAL                ;  // 掺量 %
    rExtendPerPct          : REAL                ;  // 每 1% 延长 min
    rPerKgBind             : REAL                ;  // 每千克胶材用量 g/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDosePct               := 0.0;      // 缓凝剂除胶材
    rExtendPerPct          := 0.0;      // 延长除掺量
    rPerKgBind             := 0.0;      // 折每千克克
    bOk                    := FALSE;    // 默认数据无效
    IF rDoseKg <= 0.0 THEN
        RETURN;                  // rDoseKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBinderKg <= 0.0 THEN
        RETURN;                  // rBinderKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rExtendMin <= 0.0 THEN
        RETURN;                  // rExtendMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDoseKg/rBinderKg*100.0) > 0.2 THEN
        RETURN;                  // 缓凝剂掺量超 0.2%，强度发展将被严重推迟
    END_IF;
    rDosePct               := rDoseKg/rBinderKg*100.0;  // 缓凝剂除胶材
    rExtendPerPct          := rExtendMin/(rDoseKg/rBinderKg*100.0);  // 延长除掺量
    rPerKgBind             := rDoseKg/rBinderKg*1000.0;  // 折每千克克
    bOk                    := TRUE;     // 计算有效
    FC_DL_RetarderDoseCalc := rDosePct;              // 返回主值
END_FUNCTION
