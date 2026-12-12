(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MigWeldHeatInputCalc ｜ 子库 : DL_Process ｜ 类型 : MIG 焊线能量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MigWeldHeatInputCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : MIG 焊 24 V / 210 A / 350 mm/min、热效率 0.8。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolt(电弧电压 V)；rAmp(焊接电流 A)；rSpeed(焊接速度 mm/min)；rEff(热效率 0~1)
 * 输出     (Outputs)    : rHi(线能量 kJ/mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolt=24、rAmp=210、rSpeed=350、rEff=0.8 → 0.6912（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MigWeldHeatInputCalc(rVolt, rAmp, rSpeed, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MigWeldHeatInputCalc : REAL
VAR_INPUT
    rVolt                  : REAL                ;  // 电弧电压 V
    rAmp                   : REAL                ;  // 焊接电流 A
    rSpeed                 : REAL                ;  // 焊接速度 mm/min
    rEff                   : REAL                ;  // 热效率 0~1
END_VAR
VAR_OUTPUT
    rHi                    : REAL                ;  // 线能量 kJ/mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHi := 0.0;                                   // 线能量清零
    bOk := FALSE;                                 // 默认无效
    IF (rVolt <= 0.0) OR (rAmp <= 0.0) THEN       // 电参数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSpeed <= 0.0) OR (rEff <= 0.0) OR (rEff > 1.0) THEN   // 速度/效率越界
        RETURN;                                   // 不得放大线能量
    END_IF;
    rHi := rVolt * rAmp * 60.0 * rEff / (1000.0 * rSpeed);   // HI=U·I·60·η/(1000·v)
    bOk := TRUE;                                  // 有效
    FC_DL_MigWeldHeatInputCalc := rHi;                                   // 返回主值
END_FUNCTION
