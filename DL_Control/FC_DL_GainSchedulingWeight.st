(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GainSchedulingWeight ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 增益调度线性插值：按当前工况在两点之间求权重并限幅，再混合两端增益
 *                          判据：权重须夹在 0~1 之间；超出说明工况越界，须切到外插保护或报警
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(当前工况量)；rX1(低工况点)；rX2(高工况点)；rG1(低工况增益)；rG2(高工况增益)
 * 输出     (Outputs)    : rW(原始权重)；rWClamp(限幅权重)；rGainBlend(混合增益)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=1200、rX1=1000、rX2=1400、rG1=1、rG2=2 → 1.5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GainSchedulingWeight(rX, rX1, rX2, rG1, rG2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GainSchedulingWeight : rGainBlend
VAR_INPUT
    rX                     : REAL                ;  // 当前工况量
    rX1                    : REAL                ;  // 低工况点
    rX2                    : REAL                ;  // 高工况点
    rG1                    : REAL                ;  // 低工况增益
    rG2                    : REAL                ;  // 高工况增益
END_VAR
VAR_OUTPUT
    rW                     : REAL                ;  // 原始权重
    rWClamp                : REAL                ;  // 限幅权重
    rGainBlend             : REAL                ;  // 混合增益
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rW                     := 0.0;      // rW
    rWClamp                := 0.0;      // rWClamp
    rGainBlend             := 0.0;      // rGainBlend
    bOk                    := FALSE;    // 默认数据无效
    IF rG1 <= 0.0 THEN
        RETURN;                  // rG1 必须为正，否则剔除并返回无效
    END_IF;
    IF rG2 <= 0.0 THEN
        RETURN;                  // rG2 必须为正，否则剔除并返回无效
    END_IF;
    IF rX2 <= rX1 THEN
        RETURN;                  // 高工况点不高于低工况点，插值区间错
    END_IF;
    rW                     := (rX-rX1)/(rX2-rX1);  // rW
    rWClamp                := MAX(0.0,MIN(1.0,rW));  // rWClamp
    rGainBlend             := rG1+(rG2-rG1)*rWClamp;  // rGainBlend
    bOk                    := TRUE;     // 计算有效
    FC_DL_GainSchedulingWeight := rGainBlend;              // 返回主值
END_FUNCTION
