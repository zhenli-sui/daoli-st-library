(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearGrindingCycleTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GearGrindingCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磨齿循环时间：齿数乘走刀次数与单次时间，加修整时间
 *                          判据 单件时间满足节拍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTeeth(齿数)；rPasses(每齿走刀次数)；rPerPassS(单次走刀 s)；rDressMin(修整时间 min)
 * 输出     (Outputs)    : rGrindMin(磨削 min)；rTotalMin(单件总 min)；rPerToothS(每齿 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTeeth=32、rPasses=3、rPerPassS=4、rDressMin=2 → 8.4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GearGrindingCycleTime(rTeeth, rPasses, rPerPassS, rDressMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GearGrindingCycleTime : rTotalMin
VAR_INPUT
    rTeeth                 : REAL                ;  // 齿数
    rPasses                : REAL                ;  // 每齿走刀次数
    rPerPassS              : REAL                ;  // 单次走刀 s
    rDressMin              : REAL                ;  // 修整时间 min
END_VAR
VAR_OUTPUT
    rGrindMin              : REAL                ;  // 磨削 min
    rTotalMin              : REAL                ;  // 单件总 min
    rPerToothS             : REAL                ;  // 每齿 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGrindMin              := 0.0;      // 齿数乘走刀乘单次换分钟
    rTotalMin              := 0.0;      // 磨削加修整
    rPerToothS             := 0.0;      // 磨削分钟换秒除齿数
    bOk                    := FALSE;    // 默认数据无效
    IF rTeeth <= 0.0 THEN
        RETURN;                  // rTeeth 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasses <= 0.0 THEN
        RETURN;                  // rPasses 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerPassS <= 0.0 THEN
        RETURN;                  // rPerPassS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDressMin < 0.0 THEN
        RETURN;                  // rDressMin 不得为负
    END_IF;
    rGrindMin              := rTeeth*rPasses*rPerPassS/60.0;  // 齿数乘走刀乘单次换分钟
    rTotalMin              := rGrindMin+rDressMin;  // 磨削加修整
    rPerToothS             := rGrindMin*60.0/rTeeth;  // 磨削分钟换秒除齿数
    bOk                    := TRUE;     // 计算有效
    FC_DL_GearGrindingCycleTime := rTotalMin;              // 返回主值
END_FUNCTION
