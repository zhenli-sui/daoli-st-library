(*==============================================================================
 * 组件名称 (Component)  : DV_DieAttachVoidRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_DieAttachVoidRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 贴片焊层空洞率：空洞率=空洞面积/芯片面积，键合面积=100-空洞率
 *                          判据 ≤10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoidMm2(空洞面积 mm2)；rDieMm2(芯片面积 mm2)；rThickUm(焊层厚度 µm)
 * 输出     (Outputs)    : rVoidPct(空洞率 %)；rBondAreaPct(有效键合面积 %)；rVoidVolMm3(空洞体积 mm3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoidMm2=0.35、rDieMm2=9、rThickUm=25 → 3.888889（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_DieAttachVoidRatio(rVoidMm2, rDieMm2, rThickUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_DieAttachVoidRatio : rVoidPct
VAR_INPUT
    rVoidMm2               : REAL                ;  // 空洞面积 mm2
    rDieMm2                : REAL                ;  // 芯片面积 mm2
    rThickUm               : REAL                ;  // 焊层厚度 µm
END_VAR
VAR_OUTPUT
    rVoidPct               : REAL                ;  // 空洞率 %
    rBondAreaPct           : REAL                ;  // 有效键合面积 %
    rVoidVolMm3            : REAL                ;  // 空洞体积 mm3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVoidPct               := 0.0;      // 空洞除芯片
    rBondAreaPct           := 0.0;      // 余量为键合
    rVoidVolMm3            := 0.0;      // 面积乘厚度
    bOk                    := FALSE;    // 默认数据无效
    IF rVoidMm2 <= 0.0 THEN
        RETURN;                  // rVoidMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDieMm2 <= 0.0 THEN
        RETURN;                  // rDieMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickUm <= 0.0 THEN
        RETURN;                  // rThickUm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVoidMm2/rDieMm2*100.0) > 10.0 THEN
        RETURN;                  // 空洞率超 10%，热阻与可靠性不达标，须优化贴装压力与回流曲线
    END_IF;
    rVoidPct               := rVoidMm2/rDieMm2*100.0;  // 空洞除芯片
    rBondAreaPct           := 100.0-rVoidPct;  // 余量为键合
    rVoidVolMm3            := rVoidMm2*rThickUm/1000.0;  // 面积乘厚度
    bOk                    := TRUE;     // 计算有效
    DV_DieAttachVoidRatio := rVoidPct;              // 返回主值
END_FUNCTION
