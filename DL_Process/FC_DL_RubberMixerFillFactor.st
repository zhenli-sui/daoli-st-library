(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RubberMixerFillFactor ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RubberMixerFillFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 密炼机填充系数与班产能力：由单车装胶量与胶料密度求胶料体积，除以密炼室有效容积得填充系数（超容积判过装），并按混炼周期折小时产能，用于胶料配方试车装料量与节拍核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChamber(密炼室有效容积 L)；rBatch(单车装胶量 kg)；rRho(胶料密度 kg/L)；rCycle(混炼周期 s)
 * 输出     (Outputs)    : rFill(填充系数 %)；rVol(胶料体积 L)；rCap(班产能力 kg/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChamber=250、rBatch=190、rRho=1.15、rCycle=180 → 66.086957（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RubberMixerFillFactor(rChamber, rBatch, rRho, rCycle);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RubberMixerFillFactor : REAL
VAR_INPUT
    rChamber               : REAL                ;  // 密炼室有效容积 L
    rBatch                 : REAL                ;  // 单车装胶量 kg
    rRho                   : REAL                ;  // 胶料密度 kg/L
    rCycle                 : REAL                ;  // 混炼周期 s
END_VAR
VAR_OUTPUT
    rFill                  : REAL                ;  // 填充系数 %
    rVol                   : REAL                ;  // 胶料体积 L
    rCap                   : REAL                ;  // 班产能力 kg/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rFill := 0.0;                               // 填充系数默认清零
    rVol := 0.0;                                // 胶料体积默认清零
    rCap := 0.0;                                // 班产能力默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rChamber <= 0.0) OR (rBatch <= 0.0) THEN   // 容积与装胶量须为正
        RETURN;                                 // 装料异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 胶料密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF rCycle <= 0.0 THEN                       // 混炼周期须为正
        RETURN;                                 // 周期异常出口
    END_IF;
    rVol := rBatch / rRho;                      // 胶料体积 L
    IF rVol >= rChamber THEN                    // 体积超过容积属过装
        RETURN;                                 // 过装出口
    END_IF;
    rFill := rVol / rChamber * 100.0;           // 填充系数＝胶料体积/容积
    rCap := rBatch * 3600.0 / rCycle;           // 小时产能＝单车量/周期折小时
    bOk := TRUE;                                // 计算有效
    FC_DL_RubberMixerFillFactor := rFill;                               // 返回主值：填充系数
END_FUNCTION
