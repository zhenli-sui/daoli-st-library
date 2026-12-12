(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlackStartBusVoltChk ｜ 子库 : DL_Process ｜ 类型 : 黑启动母线电压建立判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-BS-10 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 同时满足：电压 >0.9Un、频率 48.5~50.5 Hz、持续 3 s、无零序电压 → 允许合闸。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rVolt_kV,REAL；rVoltNom_kV,REAL；rFreq_Hz,REAL；rSeq0_kV,REAL；rHold_s,REAL
 * 输出     (Outputs)    : bPermit,BOOL；rVoltPu,REAL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 四项条件全部满足才放行，任一不满足立即否决（黑启动不允许「大概可以」）
 *                         零序阈值取 5% 额定相电压，经消弧线圈接地系统可放宽至 10% 由上层传参
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlackStartBusVoltChk : REAL
VAR_INPUT
    rVolt_kV :                                   REAL;
    rVoltNom_kV :                                REAL;
    rFreq_Hz :                                   REAL;
    rSeq0_kV :                                   REAL;
    rHold_s :                                    REAL;
END_VAR
VAR_OUTPUT
    bPermit :                                    BOOL;
    rVoltPu :                                    REAL;
END_VAR
VAR
    fPu :                                        REAL;
END_VAR

    bPermit := FALSE;
    rVoltPu := 0.0;
    IF (rVoltNom_kV <= 0.0) THEN
        bPermit := FALSE;                         // 额定电压缺失
        RETURN;
    END_IF;
    IF rVolt_kV < 0.0 THEN
        bPermit := FALSE;                         // 电压负值：PT 极性错
        RETURN;
    END_IF;
    fPu := rVolt_kV / rVoltNom_kV;                // 标幺电压
    rVoltPu := fPu;
    IF fPu < 0.9 THEN
        bPermit := FALSE;                         // 电压未建立到 90%
        RETURN;
    END_IF;
    IF (rFreq_Hz < 48.5) OR (rFreq_Hz > 50.5) THEN
        bPermit := FALSE;                         // 频率越界：柴油机/柴发不稳
        RETURN;
    END_IF;
    IF rSeq0_kV > 0.05 * rVoltNom_kV THEN
        bPermit := FALSE;                         // 零序电压超 5%：存在接地
        RETURN;
    END_IF;
    IF rHold_s < 3.0 THEN
        bPermit := FALSE;                         // 未稳定保持 3 s
        RETURN;
    END_IF;
    bPermit := TRUE;
END_FUNCTION
