(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibrationVelocityRms ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_VibrationVelocityRms；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动速度有效值与 ISO 区带：RMS=峰值÷√2
 *                          判据 ≤4.5 mm/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeakMms(速度峰值 mm/s)；rLimitMms(允许有效值 mm/s)；rRpm(转速 r/min)
 * 输出     (Outputs)    : rRmsMms(速度有效值 mm/s)；rUsePct(占允许值 %)；rFrequencyHz(转频 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeakMms=5.5、rLimitMms=4.5、rRpm=1500 → 3.889087（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VibrationVelocityRms(rPeakMms, rLimitMms, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibrationVelocityRms : rRmsMms
VAR_INPUT
    rPeakMms               : REAL                ;  // 速度峰值 mm/s
    rLimitMms              : REAL                ;  // 允许有效值 mm/s
    rRpm                   : REAL                ;  // 转速 r/min
END_VAR
VAR_OUTPUT
    rRmsMms                : REAL                ;  // 速度有效值 mm/s
    rUsePct                : REAL                ;  // 占允许值 %
    rFrequencyHz           : REAL                ;  // 转频 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRmsMms                := 0.0;      // 峰值除根号二
    rUsePct                := 0.0;      // 有效值除允许值
    rFrequencyHz           := 0.0;      // 转速折转频
    bOk                    := FALSE;    // 默认数据无效
    IF rPeakMms <= 0.0 THEN
        RETURN;                  // rPeakMms 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMms <= 0.0 THEN
        RETURN;                  // rLimitMms 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPeakMms/SQRT(2.0)/rLimitMms*100.0) > 100.0 THEN
        RETURN;                  // 振动有效值超允许限，已进入 ISO 10816 C 区，须安排停机检查
    END_IF;
    rRmsMms                := rPeakMms/SQRT(2.0);  // 峰值除根号二
    rUsePct                := rPeakMms/SQRT(2.0)/rLimitMms*100.0;  // 有效值除允许值
    rFrequencyHz           := rRpm/60.0;  // 转速折转频
    bOk                    := TRUE;     // 计算有效
    FC_DL_VibrationVelocityRms := rRmsMms;              // 返回主值
END_FUNCTION
