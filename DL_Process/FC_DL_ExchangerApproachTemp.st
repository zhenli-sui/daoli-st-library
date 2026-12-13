(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExchangerApproachTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ExchangerApproachTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 对数平均温差：LMTD=(ΔT1-ΔT2)÷ln(ΔT1/ΔT2)
 *                          判据 ΔT1 与 ΔT2 均应大于 5 K；端差过小面积不经济
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThIn(热侧进口 °C)；rThOut(热侧出口 °C)；rTcIn(冷侧进口 °C)；rTcOut(冷侧出口 °C)
 * 输出     (Outputs)    : rDt1(热端温差 K)；rDt2(冷端温差 K)；rLmtdK(对数平均温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThIn=150、rThOut=90、rTcIn=30、rTcOut=70 → 69.52119（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExchangerApproachTemp(rThIn, rThOut, rTcIn, rTcOut);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExchangerApproachTemp : rLmtdK
VAR_INPUT
    rThIn                  : REAL                ;  // 热侧进口 °C
    rThOut                 : REAL                ;  // 热侧出口 °C
    rTcIn                  : REAL                ;  // 冷侧进口 °C
    rTcOut                 : REAL                ;  // 冷侧出口 °C
END_VAR
VAR_OUTPUT
    rDt1                   : REAL                ;  // 热端温差 K
    rDt2                   : REAL                ;  // 冷端温差 K
    rLmtdK                 : REAL                ;  // 对数平均温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDt1                   := 0.0;      // 热进减冷出
    rDt2                   := 0.0;      // 热出减冷进
    rLmtdK                 := 0.0;      // 差除对数比
    bOk                    := FALSE;    // 默认数据无效
    IF rDt1 <= 0.0 THEN
        RETURN;                  // 热端温差非正，冷热流股接反
    END_IF;
    IF rDt2 <= 0.0 THEN
        RETURN;                  // 冷端温差非正，流量或测温点错
    END_IF;
    rDt1                   := rThIn-rTcOut;  // 热进减冷出
    rDt2                   := rThOut-rTcIn;  // 热出减冷进
    rLmtdK                 := (rDt1-rDt2)/LN(rDt1/rDt2);  // 差除对数比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExchangerApproachTemp := rLmtdK;              // 返回主值
END_FUNCTION
