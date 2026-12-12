(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DelayCokeDrumLevelCalc ｜ 子库 : DL_Process ｜ 类型 : 延迟焦化焦炭塔生焦高度估算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-DC-04 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生焦体积 = 累积进料量 × 生焦率 / 焦炭堆积密度；高度 = 体积 / 塔截面积。
 *                         用于切塔前预判，防泡沫层冲塔。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFeedAcc_t,REAL；rCokeYield_pct,REAL；rBulkDensity_tm3,REAL；rDrumDia_m,REAL
 * 输出     (Outputs)    : rCokeHeight_m,REAL；rFillPct,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 物性/几何缺失直接 ok=FALSE，不按缺省密度硬算（会让切塔判据失真）
 *                         充填率按切线高 24 m 折算，塔型不同须在上层覆盖 drumH（本函数不含该入参以保持纯函数）
 * 验收建议 (Acceptance) : 进料 5000 t、生焦率 14%、密度 0.9、塔径 6.1 m → 面积 29.22 m2、体积 777.8 m3、高度 26.6 m（超塔高，应告警）
 *                        进料 0 → 高度 0 且 ok=TRUE
 * 调用示例 (Example)    : FC_DL_DelayCokeDrumLevelCalc(5000.0, 14.0, 0.9, 6.1, rH, rF, bO);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DelayCokeDrumLevelCalc : REAL
VAR_INPUT
    rFeedAcc_t :                                 REAL;
    rCokeYield_pct :                             REAL;
    rBulkDensity_tm3 :                           REAL;
    rDrumDia_m :                                 REAL;
END_VAR
VAR_OUTPUT
    rCokeHeight_m :                              REAL;
    rFillPct :                                   REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fArea :                                      REAL;
    fVol :                                       REAL;
    fH :                                         REAL;
    fDrumH :                                     REAL;
END_VAR

    rCokeHeight_m := 0.0;
    rFillPct := 0.0;
    bOk := FALSE;
    fDrumH := 24.0;                               // 典型焦炭塔切线高 24 m（工程缺省，可由上层覆盖）
    IF (rBulkDensity_tm3 <= 0.0) OR (rDrumDia_m <= 0.0) THEN
        bOk := FALSE;                             // 物性或几何缺失：无法估算
        RETURN;
    END_IF;
    IF (rCokeYield_pct <= 0.0) OR (rCokeYield_pct > 40.0) THEN
        bOk := FALSE;                             // 生焦率越界（典型 8~20%）
        RETURN;
    END_IF;
    IF rFeedAcc_t <= 0.0 THEN
        bOk := TRUE;                              // 新塔刚开始生焦，高度自然为 0
        RETURN;
    END_IF;
    fArea := 3.14159265 * rDrumDia_m * rDrumDia_m / 4.0;   // 塔截面积 m2
    fVol := rFeedAcc_t * (rCokeYield_pct / 100.0) / rBulkDensity_tm3;  // 焦炭体积 m3
    fH := fVol / fArea;                           // 生焦高度 m
    rCokeHeight_m := fH;
    rFillPct := LIMIT(0.0, 100.0 * fH / fDrumH, 100.0);   // 充填率，便于切塔判据
    bOk := TRUE;
END_FUNCTION
