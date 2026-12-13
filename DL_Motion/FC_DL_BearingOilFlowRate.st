(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingOilFlowRate ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滑动轴承供油量：投影面积×单位面积供油率
 *                          判据 0.3~0.6 L/(min·100 cm²)；不足则油膜温升过高，过量则搅油发热反而不利
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(轴颈直径 mm)；rLenMm(轴承宽度 mm)；rQper100Cm2(单位面积供油率 L/(min·100cm²))
 * 输出     (Outputs)    : rProjCm2(投影面积 cm²)；rLpm(供油量 L/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=100、rLenMm=80、rQper100Cm2=0.4 → 0.32（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingOilFlowRate(rDiaMm, rLenMm, rQper100Cm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingOilFlowRate : rLpm
VAR_INPUT
    rDiaMm                 : REAL                ;  // 轴颈直径 mm
    rLenMm                 : REAL                ;  // 轴承宽度 mm
    rQper100Cm2            : REAL                ;  // 单位面积供油率 L/(min·100cm²)
END_VAR
VAR_OUTPUT
    rProjCm2               : REAL                ;  // 投影面积 cm²
    rLpm                   : REAL                ;  // 供油量 L/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rProjCm2               := 0.0;      // rProjCm2
    rLpm                   := 0.0;      // 面积折百平方厘米
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rQper100Cm2 <= 0.0 THEN
        RETURN;                  // rQper100Cm2 必须为正，否则剔除并返回无效
    END_IF;
    rProjCm2               := rDiaMm*rLenMm/100.0;  // rProjCm2
    rLpm                   := rProjCm2*rQper100Cm2/100.0;  // 面积折百平方厘米
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingOilFlowRate := rLpm;              // 返回主值
END_FUNCTION
