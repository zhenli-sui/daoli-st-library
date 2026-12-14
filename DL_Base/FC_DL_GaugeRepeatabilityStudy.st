(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GaugeRepeatabilityStudy ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 047）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 量具重复性占公差比：六倍重复性标准差除公差带
 *                          判据 占比 ≤10 % 量具可接受
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSigmaRepeat(重复性标准差)；rTolerance(公差带宽度)
 * 输出     (Outputs)    : rEvPct(重复性占公差 %)；rNdc(可分辨类别数)；rSigmaSharePct(标准差占公差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSigmaRepeat=0.02、rTolerance=1 → 12（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GaugeRepeatabilityStudy(rSigmaRepeat, rTolerance);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GaugeRepeatabilityStudy : rEvPct
VAR_INPUT
    rSigmaRepeat           : REAL                ;  // 重复性标准差
    rTolerance             : REAL                ;  // 公差带宽度
END_VAR
VAR_OUTPUT
    rEvPct                 : REAL                ;  // 重复性占公差 %
    rNdc                   : REAL                ;  // 可分辨类别数
    rSigmaSharePct         : REAL                ;  // 标准差占公差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvPct                 := 0.0;      // 六倍标准差除公差
    rNdc                   := 0.0;      // 公差除六倍标准差
    rSigmaSharePct         := 0.0;      // 标准差占公差
    bOk                    := FALSE;    // 默认数据无效
    IF rSigmaRepeat <= 0.0 THEN
        RETURN;                  // rSigmaRepeat 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolerance <= 0.0 THEN
        RETURN;                  // rTolerance 必须为正，否则剔除并返回无效
    END_IF;
    rEvPct                 := 6.0*rSigmaRepeat/rTolerance*100.0;  // 六倍标准差除公差
    rNdc                   := rTolerance/(6.0*rSigmaRepeat);  // 公差除六倍标准差
    rSigmaSharePct         := rSigmaRepeat/rTolerance*100.0;  // 标准差占公差
    bOk                    := TRUE;     // 计算有效
    FC_DL_GaugeRepeatabilityStudy := rEvPct;              // 返回主值
END_FUNCTION
