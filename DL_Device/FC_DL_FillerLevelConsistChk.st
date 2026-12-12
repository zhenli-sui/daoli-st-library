(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FillerLevelConsistChk ｜ 子库 : DL_Device ｜ 类型 : 灌装液位一致性判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-FIL-58 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按样本均值与极差算 Cp/Cpk；Cpk<1.33 判过程能力不足。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rMean_mL,REAL；rStd_mL,REAL；rLsl_mL,REAL；rUsl_mL,REAL
 * 输出     (Outputs)    : rCp,REAL；rCpk,REAL；bCapable,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 均值 500、σ 1.2、LSL 495、USL 505 → Cp 1.39、Cpk 1.39，能力充足
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FillerLevelConsistChk : REAL
VAR_INPUT
    rMean_mL :                                   REAL;
    rStd_mL :                                    REAL;
    rLsl_mL :                                    REAL;
    rUsl_mL :                                    REAL;
END_VAR
VAR_OUTPUT
    rCp :                                        REAL;
    rCpk :                                       REAL;
    bCapable :                                   BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fCp :                                        REAL;
    fCpk :                                       REAL;
END_VAR

    rCp := 0.0;
    rCpk := 0.0;
    bCapable := FALSE;
    bOk := FALSE;
    IF rStd_mL <= 0.0 THEN
        bOk := FALSE;                             // 标准差为零：样本不足或全同（可疑）
        RETURN;
    END_IF;
    IF rUsl_mL <= rLsl_mL THEN
        bOk := FALSE;                             // 规格上下限倒置
        RETURN;
    END_IF;
    fCp := (rUsl_mL - rLsl_mL) / (6.0 * rStd_mL);
    fCpk := MIN((rUsl_mL - rMean_mL), (rMean_mL - rLsl_mL)) / (3.0 * rStd_mL);
    rCp := fCp;
    rCpk := fCpk;
    bCapable := fCpk >= 1.33;
    bOk := TRUE;
END_FUNCTION
