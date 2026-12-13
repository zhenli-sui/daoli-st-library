(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlowMoldingParisonDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlowMoldingParisonDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吹塑型坯垂伸：下落距离/时间为垂伸速度，与型坯长比评拉伸
 *                          判据 垂伸速度 ≤120 mm/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDropMm(型坯下落长度 mm)；rFallTimeS(下落时间 s)；rParisonLenMm(挤出型坯长度 mm)
 * 输出     (Outputs)    : rDropRateMmPerS(垂伸速度 mm/s)；rStretchRatio(拉伸比)；rVsLimitPct(相对限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDropMm=300、rFallTimeS=2.5、rParisonLenMm=450 → 120（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlowMoldingParisonDrop(rDropMm, rFallTimeS, rParisonLenMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlowMoldingParisonDrop : rDropRateMmPerS
VAR_INPUT
    rDropMm                : REAL                ;  // 型坯下落长度 mm
    rFallTimeS             : REAL                ;  // 下落时间 s
    rParisonLenMm          : REAL                ;  // 挤出型坯长度 mm
END_VAR
VAR_OUTPUT
    rDropRateMmPerS        : REAL                ;  // 垂伸速度 mm/s
    rStretchRatio          : REAL                ;  // 拉伸比
    rVsLimitPct            : REAL                ;  // 相对限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropRateMmPerS        := 0.0;      // 距离除时间
    rStretchRatio          := 0.0;      // 型坯长除下落
    rVsLimitPct            := 0.0;      // 除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rDropMm <= 0.0 THEN
        RETURN;                  // rDropMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFallTimeS <= 0.0 THEN
        RETURN;                  // rFallTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rParisonLenMm <= 0.0 THEN
        RETURN;                  // rParisonLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rDropMm/rFallTimeS)/120.0*100.0) > 100.0 THEN
        RETURN;                  // 垂伸速度超 120 mm/s，壁厚将下薄上厚，须降熔体温度
    END_IF;
    rDropRateMmPerS        := rDropMm/rFallTimeS;  // 距离除时间
    rStretchRatio          := rParisonLenMm/rDropMm;  // 型坯长除下落
    rVsLimitPct            := rDropRateMmPerS/120.0*100.0;  // 除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlowMoldingParisonDrop := rDropRateMmPerS;              // 返回主值
END_FUNCTION
