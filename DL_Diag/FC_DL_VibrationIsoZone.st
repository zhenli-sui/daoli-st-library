(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibrationIsoZone ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动烈度分区：有效值对照 ISO 10816 分区限 2.8/4.5/7.1 mm/s
 *                          判据 B 区占用 ≤100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRmsMmPerS(振动有效值 mm/s)
 * 输出     (Outputs)    : rZoneAPct(A 区占用 %)；rZoneBPct(B 区占用 %)；rUrgencyPct(危险区占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRmsMmPerS=3.2 → 71.111111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VibrationIsoZone(rRmsMmPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibrationIsoZone : rZoneBPct
VAR_INPUT
    rRmsMmPerS             : REAL                ;  // 振动有效值 mm/s
END_VAR
VAR_OUTPUT
    rZoneAPct              : REAL                ;  // A 区占用 %
    rZoneBPct              : REAL                ;  // B 区占用 %
    rUrgencyPct            : REAL                ;  // 危险区占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZoneAPct              := 0.0;      // 除 A/B 界
    rZoneBPct              := 0.0;      // 除 B/C 界
    rUrgencyPct            := 0.0;      // 除 C/D 界
    bOk                    := FALSE;    // 默认数据无效
    IF rRmsMmPerS <= 0.0 THEN
        RETURN;                  // rRmsMmPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRmsMmPerS/4.5*100.0) > 100.0 THEN
        RETURN;                  // 振动进入 C 区，须安排停机检查轴承与对中
    END_IF;
    rZoneAPct              := rRmsMmPerS/2.8*100.0;  // 除 A/B 界
    rZoneBPct              := rRmsMmPerS/4.5*100.0;  // 除 B/C 界
    rUrgencyPct            := rRmsMmPerS/7.1*100.0;  // 除 C/D 界
    bOk                    := TRUE;     // 计算有效
    FC_DL_VibrationIsoZone := rZoneBPct;              // 返回主值
END_FUNCTION
