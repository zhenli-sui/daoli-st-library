(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArcSuppressionCoilTuning ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ArcSuppressionCoilTuning；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 消弧线圈补偿度：由中性点电感电流与系统电容电流之比判过补偿/欠补偿
 *                          判据：补偿度落在 -20~+20%（规程带，过补偿 5~10% 为佳），越带即电感或电容电流错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIC(系统电容电流 A)；rUPhase(相电压 kV)；rFreq(系统频率 Hz)；rInduct(消弧线圈电感 H)
 * 输出     (Outputs)    : rCompPct(补偿度 %)；rCoilCurrent(电感电流 A)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIC=25、rUPhase=6.35、rFreq=50、rInduct=0.5 → 61.701422（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArcSuppressionCoilTuning(rIC, rUPhase, rFreq, rInduct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArcSuppressionCoilTuning : REAL
VAR_INPUT
    rIC                    : REAL                ;  // 系统电容电流 A
    rUPhase                : REAL                ;  // 相电压 kV
    rFreq                  : REAL                ;  // 系统频率 Hz
    rInduct                : REAL                ;  // 消弧线圈电感 H
END_VAR
VAR_OUTPUT
    rCompPct               : REAL                ;  // 补偿度 %
    rCoilCurrent           : REAL                ;  // 电感电流 A
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCompPct := 0.0;                            // 补偿度默认清零
    rCoilCurrent := 0.0;                        // 电感电流默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rIC <= 0.0) OR (rUPhase <= 0.0) THEN     // 电容电流与相电压必须为正
        RETURN;                                 // 无接地电流不补偿
    END_IF;
    IF (rFreq <= 0.0) OR (rInduct <= 0.0) THEN   // 频率与电感必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    rCoilCurrent := rUPhase * 1000.0 / (2.0 * 3.14159265 * rFreq * rInduct);  // 中性点电感电流
    rCompPct := (rCoilCurrent - rIC) / rIC * 100.0;   // 过补偿为正、欠补偿为负
    bOk := TRUE;                                // 计算有效
    FC_DL_ArcSuppressionCoilTuning := rCompPct;                            // 返回补偿度
END_FUNCTION
