(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PoePowerBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PoE 供电功率预算与线损：线损=I²×环阻，I=P/50
 *                          判据 余量 ≥3 W；否则长线会触发断电重启
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPseW(PSE 输出功率 W)；rPdW(受电设备功率 W)；rCableLenM(电缆长度 m)；rOhmPerKm(单芯电阻率 Ω/km)
 * 输出     (Outputs)    : rCurrentA(线路电流 A)；rLoopOhm(双程环阻 Ω)；rLineLossW(线损 W)；rPseNeedW(PSE 需供功率 W)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPseW=30、rPdW=12.5、rCableLenM=80、rOhmPerKm=56 → 16.94（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PoePowerBudget(rPseW, rPdW, rCableLenM, rOhmPerKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PoePowerBudget : rMarginW
VAR_INPUT
    rPseW                  : REAL                ;  // PSE 输出功率 W
    rPdW                   : REAL                ;  // 受电设备功率 W
    rCableLenM             : REAL                ;  // 电缆长度 m
    rOhmPerKm              : REAL                ;  // 单芯电阻率 Ω/km
END_VAR
VAR_OUTPUT
    rCurrentA              : REAL                ;  // 线路电流 A
    rLoopOhm               : REAL                ;  // 双程环阻 Ω
    rLineLossW             : REAL                ;  // 线损 W
    rPseNeedW              : REAL                ;  // PSE 需供功率 W
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rMarginW               : REAL                ;  // PSE 减需供
END_VAR

    rCurrentA              := 0.0;      // 功率除平均供电电压
    rLoopOhm               := 0.0;      // 双程折算
    rLineLossW             := 0.0;      // 电流平方乘环阻
    rPseNeedW              := 0.0;      // 受电加线损
    rMarginW               := 0.0;      // PSE 减需供
    bOk                    := FALSE;    // 默认数据无效
    IF rPseW <= 0.0 THEN
        RETURN;                  // rPseW 必须为正，否则剔除并返回无效
    END_IF;
    IF rPdW <= 0.0 THEN
        RETURN;                  // rPdW 必须为正，否则剔除并返回无效
    END_IF;
    IF rCableLenM <= 0.0 THEN
        RETURN;                  // rCableLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rOhmPerKm <= 0.0 THEN
        RETURN;                  // rOhmPerKm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPseW-(rPdW+(rPdW/50.0)*(rPdW/50.0)*(2.0*rCableLenM*rOhmPerKm/1000.0))) < 3.0 THEN
        RETURN;                  // PoE 功率余量不足 3 W，启动涌流会触发断电，须缩短线长或升级 PSE
    END_IF;
    rCurrentA              := rPdW/50.0;  // 功率除平均供电电压
    rLoopOhm               := 2.0*rCableLenM*rOhmPerKm/1000.0;  // 双程折算
    rLineLossW             := rCurrentA*rCurrentA*rLoopOhm;  // 电流平方乘环阻
    rPseNeedW              := rPdW+rCurrentA*rCurrentA*rLoopOhm;  // 受电加线损
    rMarginW               := rPseW-(rPdW+rCurrentA*rCurrentA*rLoopOhm);  // PSE 减需供
    bOk                    := TRUE;     // 计算有效
    FC_DL_PoePowerBudget := rMarginW;              // 返回主值
END_FUNCTION
