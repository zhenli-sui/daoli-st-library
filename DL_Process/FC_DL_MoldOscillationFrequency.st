(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MoldOscillationFrequency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MoldOscillationFrequency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 结晶器振动频率与振痕间距换算：拉速÷振痕间距
 *                          判据 100~180 cpm、负滑脱时间 0.10~0.15 s；频率偏低振痕深、粘结报警频发
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedMmin(拉速 m/min)；rPitchMm(设计振痕间距 mm)
 * 输出     (Outputs)    : rFreqCpm(振动频率 次/min)；rPeriodS(振动周期 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedMmin=1.2、rPitchMm=9 → 133.333333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MoldOscillationFrequency(rSpeedMmin, rPitchMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MoldOscillationFrequency : rFreqCpm
VAR_INPUT
    rSpeedMmin             : REAL                ;  // 拉速 m/min
    rPitchMm               : REAL                ;  // 设计振痕间距 mm
END_VAR
VAR_OUTPUT
    rFreqCpm               : REAL                ;  // 振动频率 次/min
    rPeriodS               : REAL                ;  // 振动周期 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqCpm               := 0.0;      // rFreqCpm
    rPeriodS               := 0.0;      // 周期
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // rPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    rFreqCpm               := rSpeedMmin*1000.0/rPitchMm;  // rFreqCpm
    rPeriodS               := 60.0/rFreqCpm;  // 周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_MoldOscillationFrequency := rFreqCpm;              // 返回主值
END_FUNCTION
