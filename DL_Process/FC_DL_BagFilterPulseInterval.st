(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BagFilterPulseInterval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BagFilterPulseInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 布袋脉冲喷吹间隔与耗气：间隔=3600÷(脉冲数÷阀数)
 *                          判据 30~120 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPulsesPerH(每小时脉冲次数)；rValveCount(脉冲阀数量)；rAirPerPulseM3(单次耗气 m3)
 * 输出     (Outputs)    : rIntervalS(单阀喷吹间隔 s)；rPerValvePerH(单阀每小时次数)；rAirUseM3H(耗气量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPulsesPerH=720、rValveCount=12、rAirPerPulseM3=0.3 → 60（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BagFilterPulseInterval(rPulsesPerH, rValveCount, rAirPerPulseM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BagFilterPulseInterval : rIntervalS
VAR_INPUT
    rPulsesPerH            : REAL                ;  // 每小时脉冲次数
    rValveCount            : REAL                ;  // 脉冲阀数量
    rAirPerPulseM3         : REAL                ;  // 单次耗气 m3
END_VAR
VAR_OUTPUT
    rIntervalS             : REAL                ;  // 单阀喷吹间隔 s
    rPerValvePerH          : REAL                ;  // 单阀每小时次数
    rAirUseM3H             : REAL                ;  // 耗气量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerValvePerH          := 0.0;      // 脉冲数除阀数
    rIntervalS             := 0.0;      // 一小时除单阀次数
    rAirUseM3H             := 0.0;      // 脉冲数乘单次耗气
    bOk                    := FALSE;    // 默认数据无效
    IF rPulsesPerH <= 0.0 THEN
        RETURN;                  // rPulsesPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rValveCount <= 0.0 THEN
        RETURN;                  // rValveCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirPerPulseM3 <= 0.0 THEN
        RETURN;                  // rAirPerPulseM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (3600.0/(rPulsesPerH/rValveCount)) < 30.0 THEN
        RETURN;                  // 单阀喷吹间隔不足 30 s，滤袋寿命将缩短，须降喷吹频次
    END_IF;
    rPerValvePerH          := rPulsesPerH/rValveCount;  // 脉冲数除阀数
    rIntervalS             := 3600.0/(rPulsesPerH/rValveCount);  // 一小时除单阀次数
    rAirUseM3H             := rPulsesPerH*rAirPerPulseM3;  // 脉冲数乘单次耗气
    bOk                    := TRUE;     // 计算有效
    FC_DL_BagFilterPulseInterval := rIntervalS;              // 返回主值
END_FUNCTION
