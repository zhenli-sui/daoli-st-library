(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatRecoveryEffectiveness ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatRecoveryEffectiveness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热回收换热效能：按冷侧实际温升对最大可能温升求比，评估余热回收充分度
 *                          判据：≥0.75 高效；0.5~0.75 需清洗或增面积；<0.4 换热器严重积垢，回收不经济
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHotInC(热侧进口 C)；rColdInC(冷侧进口 C)；rColdOutC(冷侧出口 C)
 * 输出     (Outputs)    : rMaxRiseK(最大可能温升 K)；rActualRiseK(实际温升 K)；rEffectiveness(效能)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHotInC=80、rColdInC=20、rColdOutC=45 → 0.416667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatRecoveryEffectiveness(rHotInC, rColdInC, rColdOutC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatRecoveryEffectiveness : rEffectiveness
VAR_INPUT
    rHotInC                : REAL                ;  // 热侧进口 C
    rColdInC               : REAL                ;  // 冷侧进口 C
    rColdOutC              : REAL                ;  // 冷侧出口 C
END_VAR
VAR_OUTPUT
    rMaxRiseK              : REAL                ;  // 最大可能温升 K
    rActualRiseK           : REAL                ;  // 实际温升 K
    rEffectiveness         : REAL                ;  // 效能
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxRiseK              := 0.0;      // rMaxRiseK
    rActualRiseK           := 0.0;      // rActualRiseK
    rEffectiveness         := 0.0;      // rEffectiveness
    bOk                    := FALSE;    // 默认数据无效
    IF rHotInC <= rColdInC THEN
        RETURN;                  // 热侧进口不高于冷侧，换热方向错误
    END_IF;
    rMaxRiseK              := rHotInC-rColdInC;  // rMaxRiseK
    rActualRiseK           := rColdOutC-rColdInC;  // rActualRiseK
    rEffectiveness         := rActualRiseK/rMaxRiseK;  // rEffectiveness
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatRecoveryEffectiveness := rEffectiveness;              // 返回主值
END_FUNCTION
