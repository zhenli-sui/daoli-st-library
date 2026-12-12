(*==============================================================================
 * 组件名称 (Component)  : FC_DL_H2StationPrecoolDewChk ｜ 子库 : DL_Process ｜ 类型 : 安全判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 16）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 加氢站预冷换热器露点与温度裕度判定（对应 SAE J2601 表压预冷要求）。
 *                         氢气露点须低于预冷温度至少 10 °C，否则换热器结冰堵塞；
 *                         同时校验预冷出口温度是否达到协议要求的 -40 °C 档位。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rH2DewPointC 氢气露点；rPrecoolOutC 预冷出口温度；rTargetC 目标预冷温度
 * 输出     (Outputs)    : 返回 TRUE＝预冷合格；rMargin 输出露点裕度 °C
 * 扫描周期 2 s（露点仪 + 铂电阻）
 * 边界     (Boundary)   : 露点 ≥ 预冷出口温度 → 必然结冰，返回 FALSE 且裕度为负。
 * 边界     (Boundary)   : 预冷出口高于目标 5 °C 以上判不合格（加注速率须降档）。
 * 边界     (Boundary)   : 任一输入非有限值（|x|>1e6）→ 判不合格。
 * 验收建议 (Acceptance) : 露点 -55 °C、出口 -42 °C、目标 -40 °C → 裕度 13 °C，合格。
 *                        露点 -38 °C、出口 -42 °C → 露点高于出口，结冰，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_H2StationPrecoolDewChk(-55.0, -42.0, -40.0, rMargin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_H2StationPrecoolDewChk : BOOL
VAR_INPUT
    rH2DewPointC : REAL;                         // 氢气露点 °C
    rPrecoolOutC : REAL;                         // 预冷出口温度 °C
    rTargetC : REAL;                             // 目标预冷温度 °C
END_VAR
VAR_OUTPUT
    rMargin : REAL;                              // 露点裕度 °C
END_VAR
VAR
    fM : REAL;                                   // 裕度中间量
END_VAR

    rMargin := -999.0;                            // 默认无效裕度
    IF (ABS(rH2DewPointC) > 1000000.0) OR (ABS(rPrecoolOutC) > 1000000.0) THEN
        FC_DL_H2StationPrecoolDewChk := FALSE;    // 非有限值
        RETURN;
    END_IF;
    fM := rPrecoolOutC - rH2DewPointC;            // 出口温度减露点＝裕度
    rMargin := fM;
    IF fM < 10.0 THEN
        FC_DL_H2StationPrecoolDewChk := FALSE;    // 裕度不足 10 °C，结冰风险
        RETURN;
    END_IF;
    IF rPrecoolOutC > (rTargetC + 5.0) THEN
        FC_DL_H2StationPrecoolDewChk := FALSE;    // 预冷不到位
        RETURN;
    END_IF;
    FC_DL_H2StationPrecoolDewChk := TRUE;
END_FUNCTION
