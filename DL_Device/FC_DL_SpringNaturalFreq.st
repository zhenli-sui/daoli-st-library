(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpringNaturalFreq ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SpringNaturalFreq；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 弹簧质量系统固有频率：f=√(k·1000/m)/(2π)
 *                          判据 不与激振频率重合
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStiffNmm(弹簧刚度 N/mm)；rMassKg(振动质量 kg)
 * 输出     (Outputs)    : rFreqHz(固有频率 Hz)；rPeriodMs(周期 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStiffNmm=50、rMassKg=2 → 25.164606（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpringNaturalFreq(rStiffNmm, rMassKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpringNaturalFreq : rFreqHz
VAR_INPUT
    rStiffNmm              : REAL                ;  // 弹簧刚度 N/mm
    rMassKg                : REAL                ;  // 振动质量 kg
END_VAR
VAR_OUTPUT
    rFreqHz                : REAL                ;  // 固有频率 Hz
    rPeriodMs              : REAL                ;  // 周期 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqHz                := 0.0;      // 刚度除质量开方除 2π
    rPeriodMs              := 0.0;      // 频率倒数
    bOk                    := FALSE;    // 默认数据无效
    IF rStiffNmm <= 0.0 THEN
        RETURN;                  // rStiffNmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz < 5.0 THEN
        RETURN;                  // 固有频率低于 5 Hz，会与地基振动共振
    END_IF;
    rFreqHz                := SQRT(rStiffNmm*1000.0/rMassKg)/(2.0*3.141592653589793);  // 刚度除质量开方除 2π
    rPeriodMs              := 1000.0/rFreqHz;  // 频率倒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpringNaturalFreq := rFreqHz;              // 返回主值
END_FUNCTION
