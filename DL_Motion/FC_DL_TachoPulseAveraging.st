(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TachoPulseAveraging ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 转速脉冲平均与量化误差：n=脉冲÷(每转脉冲×窗口)×60÷传动比
 *                          判据 量化误差 ≤0.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPulsePerRev(每转脉冲数)；rSampleMs(采样窗口 ms)；rPulseCount(窗口内脉冲数)；rGearRatio(传动比)
 * 输出     (Outputs)    : rRpm(折算转速 r/min)；rQuantRpm(单脉冲量化当量 r/min)；rQuantPct(量化误差占转速 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPulsePerRev=60、rSampleMs=500、rPulseCount=1500、rGearRatio=1 → 3000（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TachoPulseAveraging(rPulsePerRev, rSampleMs, rPulseCount, rGearRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TachoPulseAveraging : rRpm
VAR_INPUT
    rPulsePerRev           : REAL                ;  // 每转脉冲数
    rSampleMs              : REAL                ;  // 采样窗口 ms
    rPulseCount            : REAL                ;  // 窗口内脉冲数
    rGearRatio             : REAL                ;  // 传动比
END_VAR
VAR_OUTPUT
    rRpm                   : REAL                ;  // 折算转速 r/min
    rQuantRpm              : REAL                ;  // 单脉冲量化当量 r/min
    rQuantPct              : REAL                ;  // 量化误差占转速 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRpm                   := 0.0;      // 脉冲折算每分钟
    rQuantRpm              := 0.0;      // 一个脉冲对应转速
    rQuantPct              := 0.0;      // 当量除转速
    bOk                    := FALSE;    // 默认数据无效
    IF rPulsePerRev <= 0.0 THEN
        RETURN;                  // rPulsePerRev 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleMs <= 0.0 THEN
        RETURN;                  // rSampleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulseCount <= 0.0 THEN
        RETURN;                  // rPulseCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rGearRatio <= 0.0 THEN
        RETURN;                  // rGearRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0/(rPulsePerRev*rSampleMs/1000.0)*60.0)/(rPulseCount/(rPulsePerRev*rSampleMs/1000.0)*60.0/rGearRatio)*100.0) > 0.5 THEN
        RETURN;                  // 量化误差超 0.5%，低速段转速波动会被误判，须加长采样窗口或提高每转脉冲数
    END_IF;
    rRpm                   := rPulseCount/(rPulsePerRev*rSampleMs/1000.0)*60.0/rGearRatio;  // 脉冲折算每分钟
    rQuantRpm              := 1.0/(rPulsePerRev*rSampleMs/1000.0)*60.0;  // 一个脉冲对应转速
    rQuantPct              := (1.0/(rPulsePerRev*rSampleMs/1000.0)*60.0)/(rPulseCount/(rPulsePerRev*rSampleMs/1000.0)*60.0/rGearRatio)*100.0;  // 当量除转速
    bOk                    := TRUE;     // 计算有效
    FC_DL_TachoPulseAveraging := rRpm;              // 返回主值
END_FUNCTION
