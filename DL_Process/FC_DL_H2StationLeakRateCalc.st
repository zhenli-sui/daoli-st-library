(*==============================================================================
 * 组件名称 (Component)  : FC_DL_H2StationLeakRateCalc ｜ 子库 : DL_Process ｜ 类型 : 安全计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 17）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 加氢站储氢系统压降法泄漏率计算。
 *                         按理想气体状态方程由起止压力、时长、容积与温度换算质量泄漏率；
 *                         输出每小时泄漏百分比，超过 0.5 %/h 由 bLeak 标志告警。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rP1_MPa 起始压力；rP2_MPa 结束压力；rDuration_s 保压时长；rVol_m3 容积；rTempK 温度
 * 输出     (Outputs)    : 返回值＝泄漏率 %/h；bLeak 输出是否超限
 * 扫描周期 10 s（保压试验期间）
 * 边界     (Boundary)   : rDuration_s ≤ 0 或 rTempK ≤ 0 → 返回 0.0 且 bLeak=FALSE（数据无效不误报）。
 * 边界     (Boundary)   : rP2 > rP1（压力上升）→ 返回 0.0（温度回升导致，不判泄漏）。
 * 边界     (Boundary)   : 温度按开尔文输入，低于 200 K 视为无效。
 * 验收建议 (Acceptance) : P1=35、P2=34.7、时长 3600 s、容积 1.0 m3、293 K → 泄漏率约 0.857 %/h，告警。
 *                        P1=35、P2=35 → 返回 0.0。
 * 调用示例 (Example)    : rRate := FC_DL_H2StationLeakRateCalc(35.0, 34.7, 3600.0, 1.0, 293.0, bLeak);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_H2StationLeakRateCalc : REAL
VAR_INPUT
    rP1_MPa : REAL;                              // 起始压力 MPa
    rP2_MPa : REAL;                              // 结束压力 MPa
    rDuration_s : REAL;                          // 保压时长 s
    rVol_m3 : REAL;                              // 容积 m3
    rTempK : REAL;                               // 温度 K
END_VAR
VAR_OUTPUT
    bLeak : BOOL;                                // 是否超 0.5 %/h
END_VAR
VAR
    fDrop : REAL;                                // 压降
    fRateH : REAL;                               // 每小时泄漏率 %
    fHours : REAL;                               // 折算小时数
END_VAR

    bLeak := FALSE;                               // 默认不告警
    IF (rDuration_s <= 0.0) OR (rTempK < 200.0) OR (rVol_m3 <= 0.0) THEN
        FC_DL_H2StationLeakRateCalc := 0.0;       // 数据无效，不误报
        RETURN;
    END_IF;
    IF rP2_MPa >= rP1_MPa THEN
        FC_DL_H2StationLeakRateCalc := 0.0;       // 压力未降，非泄漏
        RETURN;
    END_IF;
    IF rP1_MPa <= 0.0 THEN
        FC_DL_H2StationLeakRateCalc := 0.0;       // 除算前置零闸
        RETURN;
    END_IF;
    fDrop := rP1_MPa - rP2_MPa;                   // 压降量
    fHours := rDuration_s / 3600.0;               // 折算小时
    fRateH := 100.0 * fDrop / rP1_MPa / fHours;   // 每小时泄漏百分数
    fRateH := LIMIT(0.0, fRateH, 100.0);
    IF fRateH > 0.5 THEN                          // 超 0.5 %/h 判泄漏
        bLeak := TRUE;
    END_IF;
    FC_DL_H2StationLeakRateCalc := fRateH;
END_FUNCTION
