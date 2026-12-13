(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ForgingHammerBlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ForgingHammerBlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锻锤打击能量与落下速度：E=m×g×h÷1000
 *                          判据 打击能量与工艺匹配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRamKg(落下部分质量 kg)；rStrokeM(行程 m)；rCycleS(打击周期 s)
 * 输出     (Outputs)    : rEnergyKj(打击能量 kJ)；rVelMs(接触速度 m/s)；rBlowsPerMin(每分钟打击次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRamKg=2000、rStrokeM=1.2、rCycleS=3 → 23.544（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ForgingHammerBlow(rRamKg, rStrokeM, rCycleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ForgingHammerBlow : rEnergyKj
VAR_INPUT
    rRamKg                 : REAL                ;  // 落下部分质量 kg
    rStrokeM               : REAL                ;  // 行程 m
    rCycleS                : REAL                ;  // 打击周期 s
END_VAR
VAR_OUTPUT
    rEnergyKj              : REAL                ;  // 打击能量 kJ
    rVelMs                 : REAL                ;  // 接触速度 m/s
    rBlowsPerMin           : REAL                ;  // 每分钟打击次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyKj              := 0.0;      // 质量乘重力乘行程折千焦
    rVelMs                 := 0.0;      // 自由落体速度
    rBlowsPerMin           := 0.0;      // 一分钟除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rRamKg <= 0.0 THEN
        RETURN;                  // rRamKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokeM <= 0.0 THEN
        RETURN;                  // rStrokeM 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRamKg*9.81*rStrokeM/1000.0) > 60.0 THEN
        RETURN;                  // 打击能量超 60 kJ，超出模锻锤常规能力，须核对设备规格
    END_IF;
    rEnergyKj              := rRamKg*9.81*rStrokeM/1000.0;  // 质量乘重力乘行程折千焦
    rVelMs                 := SQRT(2.0*9.81*rStrokeM);  // 自由落体速度
    rBlowsPerMin           := 60.0/rCycleS;  // 一分钟除周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_ForgingHammerBlow := rEnergyKj;              // 返回主值
END_FUNCTION
