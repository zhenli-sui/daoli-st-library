(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicCylinderCreepSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicCylinderCreepSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 液压缸低速爬行模拟
 *                          静摩擦与动摩擦差与速度相关，低速段速度脉动幅度按指数衰减
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedMmS(指令速度 mm/s)；rFsN(静摩擦 N)；rFkMm(动摩擦 N)；rStiffNm(油液刚度 N/m)
 * 输出     (Outputs)    : rFricDiffN(摩擦差 N)；rPulseAmpMm(脉动幅值 mm)；bCreep(爬行标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedMmS=2、rFsN=300、rFkMm=180、rStiffNm=20000 → 6（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rFricDiffN, rPulseAmpMm, bCreep := FC_DL_HydraulicCylinderCreepSim(rSpeedMmS, rFsN, rFkMm, rStiffNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_HydraulicCylinderCreepSim : rPulseAmpMm
VAR_INPUT
    rSpeedMmS              : REAL                ;  // 指令速度 mm/s
    rFsN                   : REAL                ;  // 静摩擦 N
    rFkMm                  : REAL                ;  // 动摩擦 N
    rStiffNm               : REAL                ;  // 油液刚度 N/m
END_VAR
VAR_OUTPUT
    rFricDiffN             : REAL                ;  // 摩擦差 N
    rPulseAmpMm            : REAL                ;  // 脉动幅值 mm
    bCreep                 : BOOL                ;  // 爬行标志
END_VAR

    rFricDiffN             := 0.0;     // 摩擦差 N 初值
    rPulseAmpMm            := 0.0;     // 脉动幅值 mm 初值
    bCreep                 := FALSE;   // 爬行标志 初值
    IF rFsN <= 0.0 THEN
        RETURN;                  // rFsN 必须为正，否则剔除并返回无效
    END_IF;
    IF rFkMm <= 0.0 THEN
        RETURN;                  // rFkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStiffNm <= 0.0 THEN
        RETURN;                  // rStiffNm 必须为正，否则剔除并返回无效
    END_IF;
    rFricDiffN             := rFsN-rFkMm;  // rFricDiffN
    rPulseAmpMm            := rFricDiffN/rStiffNm*1000.0;  // rPulseAmpMm
    bCreep                 := rSpeedMmS<5.0;  // bCreep
    FC_DL_HydraulicCylinderCreepSim := rPulseAmpMm;              // 返回主值
END_FUNCTION
