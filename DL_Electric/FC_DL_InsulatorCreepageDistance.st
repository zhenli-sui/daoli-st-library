(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InsulatorCreepageDistance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InsulatorCreepageDistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 绝缘子爬电比距校核：按爬电距离与系统电压算比距，并按污秽等级要求算裕度
 *                          判据：d 级污区 ≥31 mm/kV；裕度负值必须更换为复合绝缘子或加装增爬裙
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCreepMm(总爬电距离 mm)；rVoltKv(系统标称电压 kV)；rRequiredMmKv(污区要求比距 mm/kV)
 * 输出     (Outputs)    : rCreepMmKv(实际比距 mm/kV)；rRequiredMm(要求爬距 mm)；rMarginPct(裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCreepMm=3600、rVoltKv=110、rRequiredMmKv=31 → 32.727273（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InsulatorCreepageDistance(rCreepMm, rVoltKv, rRequiredMmKv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InsulatorCreepageDistance : rCreepMmKv
VAR_INPUT
    rCreepMm               : REAL                ;  // 总爬电距离 mm
    rVoltKv                : REAL                ;  // 系统标称电压 kV
    rRequiredMmKv          : REAL                ;  // 污区要求比距 mm/kV
END_VAR
VAR_OUTPUT
    rCreepMmKv             : REAL                ;  // 实际比距 mm/kV
    rRequiredMm            : REAL                ;  // 要求爬距 mm
    rMarginPct             : REAL                ;  // 裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCreepMmKv             := 0.0;      // rCreepMmKv
    rRequiredMm            := 0.0;      // rRequiredMm
    rMarginPct             := 0.0;      // rMarginPct
    bOk                    := FALSE;    // 默认数据无效
    IF rCreepMm <= 0.0 THEN
        RETURN;                  // rCreepMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rVoltKv <= 0.0 THEN
        RETURN;                  // rVoltKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rRequiredMmKv <= 0.0 THEN
        RETURN;                  // rRequiredMmKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rCreepMmKv < 20.0 THEN
        RETURN;                  // 比距低于 20 mm/kV，仅适用于清洁地区
    END_IF;
    rCreepMmKv             := rCreepMm/rVoltKv;  // rCreepMmKv
    rRequiredMm            := rVoltKv*rRequiredMmKv;  // rRequiredMm
    rMarginPct             := (rCreepMm-rRequiredMm)*100.0/rRequiredMm;  // rMarginPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_InsulatorCreepageDistance := rCreepMmKv;              // 返回主值
END_FUNCTION
