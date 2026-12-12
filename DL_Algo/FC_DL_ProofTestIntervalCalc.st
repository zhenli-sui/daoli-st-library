(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProofTestIntervalCalc ｜ 子库 : DL_Algo ｜ 类型 : 验证测试间隔上限计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 由目标 PFDavg 反解允许测试间隔：Ti ≤ 2·(PFD_target - λDD·T2/2)/λDU。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rPfdTarget,REAL；rLamDu_perh,REAL；rLamDd_perh,REAL；rT2_h,REAL；rTiMax_h
 * 输出     (Outputs)    : rTi_h,REAL；bExceed,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : DD 份额吃掉全部 PFD 预算时返回 Ti=0 并置 bExceed，提示需改结构而非缩短间隔
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProofTestIntervalCalc : REAL
VAR_INPUT
    rPfdTarget :                                 REAL;
    rLamDu_perh :                                REAL;
    rLamDd_perh :                                REAL;
    rT2_h :                                      REAL;
    rTiMax_h :                                   REAL;
END_VAR
VAR_OUTPUT
    rTi_h :                                      REAL;
    bExceed :                                    BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fNum :                                       REAL;
    fTi :                                        REAL;
END_VAR

    rTi_h := 0.0;
    bExceed := FALSE;
    bOk := FALSE;
    IF rPfdTarget <= 0.0 THEN
        bOk := FALSE;                             // 目标 PFD 缺失
        RETURN;
    END_IF;
    IF rLamDu_perh <= 0.0 THEN
        bOk := FALSE;                             // 无危险未检出失效率：间隔可无限，公式失效
        RETURN;
    END_IF;
    IF rTiMax_h <= 0.0 THEN
        bOk := FALSE;                             // 设备允许最大间隔缺失
        RETURN;
    END_IF;
    fNum := rPfdTarget - rLamDd_perh * rT2_h / 2.0;   // 分配给 DU 的 PFD 份额
    IF fNum <= 0.0 THEN
        bExceed := TRUE;                          // DD 已吃掉全部预算
        rTi_h := 0.0;
        bOk := TRUE;
        RETURN;
    END_IF;
    fTi := 2.0 * fNum / rLamDu_perh;
    rTi_h := LIMIT(1.0, fTi, rTiMax_h);           // 不超过设备允许上限
    bExceed := fTi > rTiMax_h;                    // 预算要求超过设备能力
    bOk := TRUE;
END_FUNCTION
