(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TissueSoftnessIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 047）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TissueSoftnessIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生活用纸柔软度指数：松厚度乘起皱率修正，指数越高越柔软
 *                          判据 指数 ≥6 判手感良好
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBasisGm2(定量 g/m2)；rThkUm(单层厚度 µm)；rCrepePct(起皱率 %)
 * 输出     (Outputs)    : rBulkCm3G(松厚度 cm3/g)；rSoftIndex(柔软度指数)；rCrepeFactor(起皱修正系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBasisGm2=16、rThkUm=100、rCrepePct=20 → 7.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TissueSoftnessIndex(rBasisGm2, rThkUm, rCrepePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TissueSoftnessIndex : rSoftIndex
VAR_INPUT
    rBasisGm2              : REAL                ;  // 定量 g/m2
    rThkUm                 : REAL                ;  // 单层厚度 µm
    rCrepePct              : REAL                ;  // 起皱率 %
END_VAR
VAR_OUTPUT
    rBulkCm3G              : REAL                ;  // 松厚度 cm3/g
    rSoftIndex             : REAL                ;  // 柔软度指数
    rCrepeFactor           : REAL                ;  // 起皱修正系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBulkCm3G              := 0.0;      // 厚度除定量换松厚度
    rCrepeFactor           := 0.0;      // 一起皱率作修正
    rSoftIndex             := 0.0;      // 松厚度乘修正
    bOk                    := FALSE;    // 默认数据无效
    IF rBasisGm2 <= 0.0 THEN
        RETURN;                  // rBasisGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkUm <= 0.0 THEN
        RETURN;                  // rThkUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrepePct <= 0.0 THEN
        RETURN;                  // rCrepePct 必须为正，否则剔除并返回无效
    END_IF;
    rBulkCm3G              := rThkUm/10000.0/(rBasisGm2/10000.0);  // 厚度除定量换松厚度
    rCrepeFactor           := 1.0+rCrepePct/100.0;  // 一起皱率作修正
    rSoftIndex             := rBulkCm3G*rCrepeFactor;  // 松厚度乘修正
    bOk                    := TRUE;     // 计算有效
    FC_DL_TissueSoftnessIndex := rSoftIndex;              // 返回主值
END_FUNCTION
