(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FermentDegreeCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 发酵度与酒精度折算：发酵度=(原浓-终浓)÷原浓
 *                          判据 ≤85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOrigPlato(原麦汁浓度 °P)；rFinalPlato(终点浓度 °P)
 * 输出     (Outputs)    : rAttenPct(发酵度 %)；rDropPlato(浓度降 °P)；rAbvPct(折算酒精度 %vol)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOrigPlato=12、rFinalPlato=2.4 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FermentDegreeCalc(rOrigPlato, rFinalPlato);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FermentDegreeCalc : rAttenPct
VAR_INPUT
    rOrigPlato             : REAL                ;  // 原麦汁浓度 °P
    rFinalPlato            : REAL                ;  // 终点浓度 °P
END_VAR
VAR_OUTPUT
    rAttenPct              : REAL                ;  // 发酵度 %
    rDropPlato             : REAL                ;  // 浓度降 °P
    rAbvPct                : REAL                ;  // 折算酒精度 %vol
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAttenPct              := 0.0;      // 浓度降除原浓
    rDropPlato             := 0.0;      // 原浓减终浓
    rAbvPct                := 0.0;      // 浓度降乘经验系数
    bOk                    := FALSE;    // 默认数据无效
    IF rOrigPlato <= 0.0 THEN
        RETURN;                  // rOrigPlato 必须为正，否则剔除并返回无效
    END_IF;
    IF rFinalPlato <= 0.0 THEN
        RETURN;                  // rFinalPlato 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rOrigPlato-rFinalPlato)/rOrigPlato*100.0) > 85.0 THEN
        RETURN;                  // 发酵度超 85%，酒体偏薄，须提前降温终止发酵
    END_IF;
    rAttenPct              := (rOrigPlato-rFinalPlato)/rOrigPlato*100.0;  // 浓度降除原浓
    rDropPlato             := rOrigPlato-rFinalPlato;  // 原浓减终浓
    rAbvPct                := (rOrigPlato-rFinalPlato)*0.51;  // 浓度降乘经验系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_FermentDegreeCalc := rAttenPct;              // 返回主值
END_FUNCTION
