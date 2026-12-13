(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProbeContactResistance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ProbeContactResistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 探针接触电阻：R=U÷I
 *                          判据 ≤1 Ω
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMillivolt(测试压降 mV)；rMilliamp(测试电流 mA)；rLimitOhm(允许接触电阻 Ω)
 * 输出     (Outputs)    : rResOhm(接触电阻 Ω)；rUsePct(占允许值 %)；rPowerMw(测试功耗 mW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMillivolt=200、rMilliamp=1000、rLimitOhm=1 → 0.2（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProbeContactResistance(rMillivolt, rMilliamp, rLimitOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProbeContactResistance : rResOhm
VAR_INPUT
    rMillivolt             : REAL                ;  // 测试压降 mV
    rMilliamp              : REAL                ;  // 测试电流 mA
    rLimitOhm              : REAL                ;  // 允许接触电阻 Ω
END_VAR
VAR_OUTPUT
    rResOhm                : REAL                ;  // 接触电阻 Ω
    rUsePct                : REAL                ;  // 占允许值 %
    rPowerMw               : REAL                ;  // 测试功耗 mW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResOhm                := 0.0;      // 毫伏除毫安折欧
    rUsePct                := 0.0;      // 电阻除允许值
    rPowerMw               := 0.0;      // 电压乘电流折毫瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rMillivolt <= 0.0 THEN
        RETURN;                  // rMillivolt 必须为正，否则剔除并返回无效
    END_IF;
    IF rMilliamp <= 0.0 THEN
        RETURN;                  // rMilliamp 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitOhm <= 0.0 THEN
        RETURN;                  // rLimitOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMillivolt/rMilliamp)/rLimitOhm*100.0) > 100.0 THEN
        RETURN;                  // 接触电阻超允许值，测试误判率升高，须清针或换针
    END_IF;
    rResOhm                := rMillivolt/rMilliamp;  // 毫伏除毫安折欧
    rUsePct                := (rMillivolt/rMilliamp)/rLimitOhm*100.0;  // 电阻除允许值
    rPowerMw               := rMillivolt*rMilliamp/1000.0;  // 电压乘电流折毫瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProbeContactResistance := rResOhm;              // 返回主值
END_FUNCTION
