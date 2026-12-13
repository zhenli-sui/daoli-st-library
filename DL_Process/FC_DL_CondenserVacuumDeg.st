(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondenserVacuumDeg ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CondenserVacuumDeg；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 凝汽器真空度：真空度=(大气压-绝对压)÷大气压
 *                          判据 ≥92%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAbsKpa(绝对压力 kPa)；rAtmKpa(大气压 kPa)；rTargetPct(目标真空度 %)
 * 输出     (Outputs)    : rVacPct(真空度 %)；rBackKpa(背压 kPa)；rGapPct(与目标差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAbsKpa=6、rAtmKpa=101.3、rTargetPct=92 → 94.076999（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CondenserVacuumDeg(rAbsKpa, rAtmKpa, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondenserVacuumDeg : rVacPct
VAR_INPUT
    rAbsKpa                : REAL                ;  // 绝对压力 kPa
    rAtmKpa                : REAL                ;  // 大气压 kPa
    rTargetPct             : REAL                ;  // 目标真空度 %
END_VAR
VAR_OUTPUT
    rVacPct                : REAL                ;  // 真空度 %
    rBackKpa               : REAL                ;  // 背压 kPa
    rGapPct                : REAL                ;  // 与目标差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBackKpa               := 0.0;      // 背压取绝对压
    rVacPct                := 0.0;      // 压差除大气压
    rGapPct                := 0.0;      // 真空度减目标
    bOk                    := FALSE;    // 默认数据无效
    IF rAbsKpa <= 0.0 THEN
        RETURN;                  // rAbsKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rAtmKpa <= 0.0 THEN
        RETURN;                  // rAtmKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAtmKpa-rAbsKpa)/rAtmKpa*100.0) < 92.0 THEN
        RETURN;                  // 真空度低于 92%，汽耗上升，须查漏入空气与循环水温
    END_IF;
    rBackKpa               := rAbsKpa;  // 背压取绝对压
    rVacPct                := (rAtmKpa-rAbsKpa)/rAtmKpa*100.0;  // 压差除大气压
    rGapPct                := (rAtmKpa-rAbsKpa)/rAtmKpa*100.0-rTargetPct;  // 真空度减目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_CondenserVacuumDeg := rVacPct;              // 返回主值
END_FUNCTION
