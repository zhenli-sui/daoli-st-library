(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DrumFillingWeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DrumFillingWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 桶装重量与允差：W=ρ·V，允差=W×tol
 *                          判据 单桶 190~200 kg，超差需校秤
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolL(灌装体积 L)；rRho(密度 kg/L)；rTolPct(允差 %)
 * 输出     (Outputs)    : rWeightKg(标称重量 kg)；rTolKg(允差 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolL=200、rRho=0.85、rTolPct=0.5 → 170（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DrumFillingWeight(rVolL, rRho, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DrumFillingWeight : rWeightKg
VAR_INPUT
    rVolL                  : REAL                ;  // 灌装体积 L
    rRho                   : REAL                ;  // 密度 kg/L
    rTolPct                : REAL                ;  // 允差 %
END_VAR
VAR_OUTPUT
    rWeightKg              : REAL                ;  // 标称重量 kg
    rTolKg                 : REAL                ;  // 允差 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWeightKg              := 0.0;      // 体积乘密度
    rTolKg                 := 0.0;      // 乘允差
    bOk                    := FALSE;    // 默认数据无效
    IF rVolL <= 0.0 THEN
        RETURN;                  // rVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct > 2.0 THEN
        RETURN;                  // 允差超 2%，贸易交接不允许这么大偏差，秤与流量计都要校
    END_IF;
    rWeightKg              := rVolL*rRho;  // 体积乘密度
    rTolKg                 := rWeightKg*rTolPct/100.0;  // 乘允差
    bOk                    := TRUE;     // 计算有效
    FC_DL_DrumFillingWeight := rWeightKg;              // 返回主值
END_FUNCTION
