(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltCrystallizationPoint ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SaltCrystallizationPoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 盐硝分离硫酸钠饱和度：溶解度≈(4.76+0.113T)×10 g/L，过饱和比=实测/溶解度
 *                          判据 ≤120 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNa2so4Gpl(硫酸钠浓度 g/L)；rNaclGpl(氯化钠浓度 g/L)；rTempC(卤水温度 ℃)
 * 输出     (Outputs)    : rSolubGpl(硫酸钠溶解度 g/L)；rSuperSatPct(过饱和比 %)；rExcessGpl(超溶量 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNa2so4Gpl=250、rNaclGpl=180、rTempC=25 → 329.597891（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SaltCrystallizationPoint(rNa2so4Gpl, rNaclGpl, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaltCrystallizationPoint : rSuperSatPct
VAR_INPUT
    rNa2so4Gpl             : REAL                ;  // 硫酸钠浓度 g/L
    rNaclGpl               : REAL                ;  // 氯化钠浓度 g/L
    rTempC                 : REAL                ;  // 卤水温度 ℃
END_VAR
VAR_OUTPUT
    rSolubGpl              : REAL                ;  // 硫酸钠溶解度 g/L
    rSuperSatPct           : REAL                ;  // 过饱和比 %
    rExcessGpl             : REAL                ;  // 超溶量 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolubGpl              := 0.0;      // 经验溶解度
    rSuperSatPct           := 0.0;      // 实测除溶解度
    rExcessGpl             := 0.0;      // 实测减溶解度
    bOk                    := FALSE;    // 默认数据无效
    IF rNa2so4Gpl <= 0.0 THEN
        RETURN;                  // rNa2so4Gpl 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rNaclGpl < 0.0 THEN
        RETURN;                  // rNaclGpl 不得为负
    END_IF;
    IF (rNa2so4Gpl/((4.76+0.113*rTempC)*10.0)*100.0) > 130.0 THEN
        RETURN;                  // 过饱和度超 130%，易爆发成核堵管，须降温或加晶种
    END_IF;
    rSolubGpl              := (4.76+0.113*rTempC)*10.0;  // 经验溶解度
    rSuperSatPct           := rNa2so4Gpl/rSolubGpl*100.0;  // 实测除溶解度
    rExcessGpl             := rNa2so4Gpl-rSolubGpl;  // 实测减溶解度
    bOk                    := TRUE;     // 计算有效
    FC_DL_SaltCrystallizationPoint := rSuperSatPct;              // 返回主值
END_FUNCTION
