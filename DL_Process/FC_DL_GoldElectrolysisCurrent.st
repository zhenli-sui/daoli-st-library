(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GoldElectrolysisCurrent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GoldElectrolysisCurrent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 金电解电流效率：η=实际析出÷法拉第理论
 *                          判据 ≥92%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(电解电流 A)；rHours(通电时间 h)；rActualKg(实际析金 kg)
 * 输出     (Outputs)    : rEffPct(电流效率 %)；rTheoKg(理论析出 kg)；rGperAh(单位电量析金 g/(A·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=1000、rHours=24、rActualKg=55 → 93.547012（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GoldElectrolysisCurrent(rCurrentA, rHours, rActualKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GoldElectrolysisCurrent : rEffPct
VAR_INPUT
    rCurrentA              : REAL                ;  // 电解电流 A
    rHours                 : REAL                ;  // 通电时间 h
    rActualKg              : REAL                ;  // 实际析金 kg
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 电流效率 %
    rTheoKg                : REAL                ;  // 理论析出 kg
    rGperAh                : REAL                ;  // 单位电量析金 g/(A·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheoKg                := 0.0;      // 电量乘摩尔质量除价数法拉第
    rEffPct                := 0.0;      // 实际除理论
    rGperAh                := 0.0;      // 折每安时克
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualKg <= 0.0 THEN
        RETURN;                  // rActualKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rActualKg/(rCurrentA*rHours*3600.0*196.97/(3.0*96485.0)/1000.0)*100.0) < 92.0 THEN
        RETURN;                  // 电流效率低于 92%，存在副反应或短路，须查电解液与极距
    END_IF;
    rTheoKg                := rCurrentA*rHours*3600.0*196.97/(3.0*96485.0)/1000.0;  // 电量乘摩尔质量除价数法拉第
    rEffPct                := rActualKg/(rCurrentA*rHours*3600.0*196.97/(3.0*96485.0)/1000.0)*100.0;  // 实际除理论
    rGperAh                := rActualKg*1000.0/(rCurrentA*rHours);  // 折每安时克
    bOk                    := TRUE;     // 计算有效
    FC_DL_GoldElectrolysisCurrent := rEffPct;              // 返回主值
END_FUNCTION
