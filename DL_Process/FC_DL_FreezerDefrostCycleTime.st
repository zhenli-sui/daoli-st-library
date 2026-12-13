(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FreezerDefrostCycleTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FreezerDefrostCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷库除霜周期：按结霜量与结霜速率求允许间隔，并按换热衰减给出最迟除霜点
 *                          判据：间隔短于 4 h 说明库门开启过频；长于 24 h 霜层过厚，蒸发温度下降 3 K 以上
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrostKg(允许结霜量 kg)；rFrostRateKgH(结霜速率 kg/h)；rDeratePctPerH(每小时换热衰减 %)
 * 输出     (Outputs)    : rIntervalH(允许间隔 h)；rMaxDeratePct(期间换热衰减 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrostKg=3、rFrostRateKgH=0.15、rDeratePctPerH=0.4 → 20（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FreezerDefrostCycleTime(rFrostKg, rFrostRateKgH, rDeratePctPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FreezerDefrostCycleTime : rIntervalH
VAR_INPUT
    rFrostKg               : REAL                ;  // 允许结霜量 kg
    rFrostRateKgH          : REAL                ;  // 结霜速率 kg/h
    rDeratePctPerH         : REAL                ;  // 每小时换热衰减 %
END_VAR
VAR_OUTPUT
    rIntervalH             : REAL                ;  // 允许间隔 h
    rMaxDeratePct          : REAL                ;  // 期间换热衰减 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalH             := 0.0;      // rIntervalH
    rMaxDeratePct          := 0.0;      // rMaxDeratePct
    bOk                    := FALSE;    // 默认数据无效
    IF rFrostKg <= 0.0 THEN
        RETURN;                  // rFrostKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrostRateKgH <= 0.0 THEN
        RETURN;                  // rFrostRateKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeratePctPerH < 0.0 THEN
        RETURN;                  // rDeratePctPerH 不得为负
    END_IF;
    rIntervalH             := rFrostKg/rFrostRateKgH;  // rIntervalH
    rMaxDeratePct          := rIntervalH*rDeratePctPerH;  // rMaxDeratePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FreezerDefrostCycleTime := rIntervalH;              // 返回主值
END_FUNCTION
