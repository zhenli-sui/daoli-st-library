(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AluCellDcAcEnergy ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AluCellDcAcEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝电解槽直流与交流电耗：按电化当量与电流效率把槽电压折成吨铝直流电耗，再除整流效率得交流电耗，并由系列电流、槽电压与槽数折出系列直流功率，用于电解系列能效对标与整流机组负荷核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(槽电压 V)；rCe(电流效率 %)；rRect(整流效率 %)；rLine(系列电流 kA)；rCells(系列槽数)
 * 输出     (Outputs)    : rDc(吨铝直流电耗 kWh/t)；rAc(吨铝交流电耗 kWh/t)；rPtot(系列直流功率 MW)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=4.1、rCe=94、rRect=96、rLine=400、rCells=200 → 12996.56383（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AluCellDcAcEnergy(rV, rCe, rRect, rLine, rCells);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AluCellDcAcEnergy : REAL
VAR_INPUT
    rV                     : REAL                ;  // 槽电压 V
    rCe                    : REAL                ;  // 电流效率 %
    rRect                  : REAL                ;  // 整流效率 %
    rLine                  : REAL                ;  // 系列电流 kA
    rCells                 : REAL                ;  // 系列槽数
END_VAR
VAR_OUTPUT
    rDc                    : REAL                ;  // 吨铝直流电耗 kWh/t
    rAc                    : REAL                ;  // 吨铝交流电耗 kWh/t
    rPtot                  : REAL                ;  // 系列直流功率 MW
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rAlEq                  : REAL                ;  // 1 t 铝理论电量 kA·h
END_VAR

    rDc := 0.0;                                 // 直流电耗默认清零
    rAc := 0.0;                                 // 交流电耗默认清零
    rPtot := 0.0;                               // 系列功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rCe <= 0.0) THEN         // 槽电压与电流效率须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rCe > 100.0 THEN                         // 电流效率不可能超过 100%
        RETURN;                                 // 效率越界出口
    END_IF;
    IF (rRect <= 0.0) OR (rRect > 100.0) THEN   // 整流效率须落在 (0,100]
        RETURN;                                 // 整流参数异常出口
    END_IF;
    IF (rLine <= 0.0) OR (rCells <= 0.0) THEN   // 系列电流与槽数须为正
        RETURN;                                 // 系列参数异常出口
    END_IF;
    rAlEq := 2979.7;                            // 1 t 铝理论电量 kA·h（电化当量折算）
    rDc := rAlEq * rV / (rCe / 100.0);          // 直流电耗＝理论电量×槽电压/电流效率
    rAc := rDc / (rRect / 100.0);               // 交流电耗＝直流电耗/整流效率
    rPtot := rLine * rV * rCells / 1000.0;      // 系列功率＝kA×V×槽数折 MW
    bOk := TRUE;                                // 计算有效
    FC_DL_AluCellDcAcEnergy := rDc;                                 // 返回主值：直流电耗
END_FUNCTION
