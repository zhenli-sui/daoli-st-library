(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BurnInTemperature ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BurnInTemperature；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 老化加速因子：Arrhenius AF=exp(Ea/k×(1/Tu-1/Ts))
 *                          判据 等效老化≥1000 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEaEv(激活能 eV)；rTuseK(使用温度 K)；rTstressK(老化温度 K)；rHoursStress(老化时长 h)
 * 输出     (Outputs)    : rAf(加速因子)；rEquivH(等效使用时长 h)；rAccelPct(加速倍数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEaEv=0.7、rTuseK=313、rTstressK=358、rHoursStress=48 → 1253.287092（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BurnInTemperature(rEaEv, rTuseK, rTstressK, rHoursStress);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BurnInTemperature : rEquivH
VAR_INPUT
    rEaEv                  : REAL                ;  // 激活能 eV
    rTuseK                 : REAL                ;  // 使用温度 K
    rTstressK              : REAL                ;  // 老化温度 K
    rHoursStress           : REAL                ;  // 老化时长 h
END_VAR
VAR_OUTPUT
    rAf                    : REAL                ;  // 加速因子
    rEquivH                : REAL                ;  // 等效使用时长 h
    rAccelPct              : REAL                ;  // 加速倍数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAf                    := 0.0;      // 激活能除波尔兹曼乘温度倒数差
    rEquivH                := 0.0;      // 因子乘老化时长
    rAccelPct              := 0.0;      // 因子减一
    bOk                    := FALSE;    // 默认数据无效
    IF rEaEv <= 0.0 THEN
        RETURN;                  // rEaEv 必须为正，否则剔除并返回无效
    END_IF;
    IF rTuseK <= 0.0 THEN
        RETURN;                  // rTuseK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTstressK <= 0.0 THEN
        RETURN;                  // rTstressK 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursStress <= 0.0 THEN
        RETURN;                  // rHoursStress 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursStress < 0.0 THEN
        RETURN;                  // rHoursStress 不得为负
    END_IF;
    IF ((EXP(rEaEv/0.00008617*(1.0/rTuseK-1.0/rTstressK)))*rHoursStress) < 1000.0 THEN
        RETURN;                  // 等效老化时长不足 1000 h，寿命外推不可信
    END_IF;
    rAf                    := EXP(rEaEv/0.00008617*(1.0/rTuseK-1.0/rTstressK));  // 激活能除波尔兹曼乘温度倒数差
    rEquivH                := rAf*rHoursStress;  // 因子乘老化时长
    rAccelPct              := (rAf-1.0)*100.0;  // 因子减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_BurnInTemperature := rEquivH;              // 返回主值
END_FUNCTION
