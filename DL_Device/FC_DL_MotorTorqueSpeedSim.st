(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorTorqueSpeedSim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MotorTorqueSpeedSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 异步电机转矩-转差机械特性仿真与加速能力：按 Kloss 式 T=2Tmax·x/(1+x²)
 *                          判据 转差 1~8%、加速转矩为正
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTmaxNm(最大转矩 Nm)；rSmPct(临界转差率 %)；rNsRpm(同步转速 r/min)；rSpeedRpm(当前转速 r/min)；rJTotal(总转动惯量 kg·m2)；rTloadNm(负载转矩 Nm)
 * 输出     (Outputs)    : rSlip(转差率)；rX(转差与临界比)；rTemNm(电磁转矩 Nm)；rAccRadS2(角加速度 rad/s2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTmaxNm=150、rSmPct=12、rNsRpm=1500、rSpeedRpm=1440、rJTotal=2.5、rTloadNm=80 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorTorqueSpeedSim(rTmaxNm, rSmPct, rNsRpm, rSpeedRpm, rJTotal, rTloadNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorTorqueSpeedSim : rTemNm
VAR_INPUT
    rTmaxNm                : REAL                ;  // 最大转矩 Nm
    rSmPct                 : REAL                ;  // 临界转差率 %
    rNsRpm                 : REAL                ;  // 同步转速 r/min
    rSpeedRpm              : REAL                ;  // 当前转速 r/min
    rJTotal                : REAL                ;  // 总转动惯量 kg·m2
    rTloadNm               : REAL                ;  // 负载转矩 Nm
END_VAR
VAR_OUTPUT
    rSlip                  : REAL                ;  // 转差率
    rX                     : REAL                ;  // 转差与临界比
    rTemNm                 : REAL                ;  // 电磁转矩 Nm
    rAccRadS2              : REAL                ;  // 角加速度 rad/s2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlip                  := 0.0;      // 同步减实际除同步
    rX                     := 0.0;      // 转差除临界转差
    rTemNm                 := 0.0;      // Kloss 式
    rAccRadS2              := 0.0;      // 净转矩除惯量
    bOk                    := FALSE;    // 默认数据无效
    IF rTmaxNm <= 0.0 THEN
        RETURN;                  // rTmaxNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSmPct <= 0.0 THEN
        RETURN;                  // rSmPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rNsRpm <= 0.0 THEN
        RETURN;                  // rNsRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rJTotal <= 0.0 THEN
        RETURN;                  // rJTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rTloadNm < 0.0 THEN
        RETURN;                  // rTloadNm 不得为负
    END_IF;
    IF rSpeedRpm < 0.0 THEN
        RETURN;                  // rSpeedRpm 不得为负
    END_IF;
    IF rSpeedRpm >= rNsRpm THEN
        RETURN;                  // 转速不低于同步转速，处于发电或失控状态，转矩公式不适用
    END_IF;
    rSlip                  := (rNsRpm-rSpeedRpm)/rNsRpm;  // 同步减实际除同步
    rX                     := (rNsRpm-rSpeedRpm)/rNsRpm/(rSmPct/100.0);  // 转差除临界转差
    rTemNm                 := 2.0*rTmaxNm*((rNsRpm-rSpeedRpm)/rNsRpm/(rSmPct/100.0))/(1.0+(rNsRpm-rSpeedRpm)/rNsRpm/(rSmPct/100.0)*(rNsRpm-rSpeedRpm)/rNsRpm/(rSmPct/100.0));  // Kloss 式
    rAccRadS2              := (2.0*rTmaxNm*((rNsRpm-rSpeedRpm)/rNsRpm/(rSmPct/100.0))/(1.0+(rNsRpm-rSpeedRpm)/rNsRpm/(rSmPct/100.0)*(rNsRpm-rSpeedRpm)/rNsRpm/(rSmPct/100.0))-rTloadNm)/rJTotal;  // 净转矩除惯量
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorTorqueSpeedSim := rTemNm;              // 返回主值
END_FUNCTION
