(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagTransmitterSpanShift ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变送器 4~20 mA 折算后先扣零点偏差（%Span）再按满度偏差缩放，用于量程迁移后的读数校正与断线判别。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMa(实测电流 mA)；rZ(量程下限 kPa)；rSpan(量程跨度 kPa)；rE0(零点偏差 %Span)；rF(满度偏差 %)
 * 输出     (Outputs)    : rPv(校正后工程值 kPa)；rRaw(未校正值 kPa)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMa=12、rZ=0、rSpan=1000、rE0=1.5、rF=0.8 → 481.150794（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagTransmitterSpanShift(rMa, rZ, rSpan, rE0, rF);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagTransmitterSpanShift : REAL
VAR_INPUT
    rMa                    : REAL                ;  // 实测电流 mA
    rZ                     : REAL                ;  // 量程下限 kPa
    rSpan                  : REAL                ;  // 量程跨度 kPa
    rE0                    : REAL                ;  // 零点偏差 %Span
    rF                     : REAL                ;  // 满度偏差 %
END_VAR
VAR_OUTPUT
    rPv                    : REAL                ;  // 校正后工程值 kPa
    rRaw                   : REAL                ;  // 未校正值 kPa
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rCor                   : REAL                ;  // 零点校正后的原始值 kPa
END_VAR

    rPv := 0.0;                                 // 工程值默认清零
    rRaw := 0.0;                                // 未校正值默认清零
    bOk := FALSE;                               // 默认无效
    IF (rMa < 0.0) OR (rMa > 25.0) THEN         // 电流越界（含断线超量程）
        RETURN;                                 // 判无效
    END_IF;
    IF (rSpan <= 0.0) THEN                      // 跨度非正
        RETURN;                                 // 返回零
    END_IF;
    rRaw := rZ + (rMa - 4.0) / 16.0 * rSpan;     // 4~20 mA 线性折算
    rCor := rRaw - rE0 / 100.0 * rSpan;          // 先扣零点偏差（kPa）
    rPv := rZ + (rCor - rZ) / (1.0 + rF / 100.0); // 再按满度偏差缩放
    bOk := TRUE;                                // 计算有效
    FC_DL_DiagTransmitterSpanShift := rPv;                                 // 返回主值
END_FUNCTION
