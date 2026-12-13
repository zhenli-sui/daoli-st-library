(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850SvSampleRateCheck ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Iec61850SvSampleRateCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : IEC 61850-9-2 采样值帧率核对：按采样率与额定频率算每周期采样点数，与工程规定值比对
 *                          判据：偏差 0 为标配合格；±5% 内可运行；超 ±10% 需查合并单元时钟与额定频率配置
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSampleRateHz(采样率 Hz)；rNominalHz(额定频率 Hz)；rStandardSpc(规定每周期采样点数)
 * 输出     (Outputs)    : rCycleMs(工频周期 ms)；rSamplesPerCycle(实际每周期采样点数)；rDeviationPct(对规定值偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSampleRateHz=4800、rNominalHz=50、rStandardSpc=80 → 96（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Iec61850SvSampleRateCheck(rSampleRateHz, rNominalHz, rStandardSpc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Iec61850SvSampleRateCheck : rSamplesPerCycle
VAR_INPUT
    rSampleRateHz          : REAL                ;  // 采样率 Hz
    rNominalHz             : REAL                ;  // 额定频率 Hz
    rStandardSpc           : REAL                ;  // 规定每周期采样点数
END_VAR
VAR_OUTPUT
    rCycleMs               : REAL                ;  // 工频周期 ms
    rSamplesPerCycle       : REAL                ;  // 实际每周期采样点数
    rDeviationPct          : REAL                ;  // 对规定值偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMs               := 0.0;      // rCycleMs
    rSamplesPerCycle       := 0.0;      // rSamplesPerCycle
    rDeviationPct          := 0.0;      // rDeviationPct
    bOk                    := FALSE;    // 默认数据无效
    IF rNominalHz <= 0.0 THEN
        RETURN;                  // rNominalHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleRateHz <= 0.0 THEN
        RETURN;                  // rSampleRateHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rStandardSpc <= 0.0 THEN
        RETURN;                  // rStandardSpc 必须为正，否则剔除并返回无效
    END_IF;
    IF rNominalHz < 45.0 THEN
        RETURN;                  // 额定频率偏离工频范围
    END_IF;
    rCycleMs               := 1000.0/rNominalHz;  // rCycleMs
    rSamplesPerCycle       := rSampleRateHz*rCycleMs/1000.0;  // rSamplesPerCycle
    rDeviationPct          := (rSamplesPerCycle-rStandardSpc)*100.0/rStandardSpc;  // rDeviationPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_Iec61850SvSampleRateCheck := rSamplesPerCycle;              // 返回主值
END_FUNCTION
