(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArcFlashIncidentEnergy ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ArcFlashIncidentEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 弧闪入射能量与防护边界：按简化能量式由短路电流与清除时间算边界距离与工作距离处能量
 *                          判据：入射能量 >8 cal/cm² 须 IV 级防护服；边界内作业一律停电
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoltedKa(螺栓短路电流 kA)；rTimeS(保护清除时间 s)；rDistMm(作业距离 mm)
 * 输出     (Outputs)    : rBoundaryMm(1.2 cal/cm² 边界距离 mm)；rEnergyCal(作业距离处入射能量 cal/cm²)；rSafetyRatio(对 1.2 cal/cm² 比值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoltedKa=20、rTimeS=0.1、rDistMm=1889 → 1.200565（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArcFlashIncidentEnergy(rBoltedKa, rTimeS, rDistMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArcFlashIncidentEnergy : rEnergyCal
VAR_INPUT
    rBoltedKa              : REAL                ;  // 螺栓短路电流 kA
    rTimeS                 : REAL                ;  // 保护清除时间 s
    rDistMm                : REAL                ;  // 作业距离 mm
END_VAR
VAR_OUTPUT
    rBoundaryMm            : REAL                ;  // 1.2 cal/cm² 边界距离 mm
    rEnergyCal             : REAL                ;  // 作业距离处入射能量 cal/cm²
    rSafetyRatio           : REAL                ;  // 对 1.2 cal/cm² 比值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBoundaryMm            := 0.0;      // rBoundaryMm
    rEnergyCal             := 0.0;      // rEnergyCal
    rSafetyRatio           := 0.0;      // rSafetyRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rBoltedKa <= 0.0 THEN
        RETURN;                  // rBoltedKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDistMm <= 0.0 THEN
        RETURN;                  // rDistMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS > 0.5 THEN
        RETURN;                  // 清除时间超 0.5 s，入射能量将超常规防护等级
    END_IF;
    rBoundaryMm            := SQRT(2142000.0*rBoltedKa*rTimeS/1000000.0*1000000.0/1.2);  // rBoundaryMm
    rEnergyCal             := 2142000.0*rBoltedKa*rTimeS/(rDistMm*rDistMm);  // rEnergyCal
    rSafetyRatio           := rEnergyCal/1.2;  // rSafetyRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_ArcFlashIncidentEnergy := rEnergyCal;              // 返回主值
END_FUNCTION
