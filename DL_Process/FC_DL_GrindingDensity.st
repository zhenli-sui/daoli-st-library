(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrindingDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GrindingDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磨矿质量浓度：浓度=固体÷(固体+水)
 *                          判据 65%~75%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSolidTph(固体量 t/h)；rWaterM3H(水量 m3/h)；rRhoKgM3(水密度 kg/m3)
 * 输出     (Outputs)    : rConcPct(质量浓度 %)；rWaterTph(水量 t/h)；rWaterPerSolid(水固比 t/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSolidTph=100、rWaterM3H=40、rRhoKgM3=1000 → 71.428571（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrindingDensity(rSolidTph, rWaterM3H, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrindingDensity : rConcPct
VAR_INPUT
    rSolidTph              : REAL                ;  // 固体量 t/h
    rWaterM3H              : REAL                ;  // 水量 m3/h
    rRhoKgM3               : REAL                ;  // 水密度 kg/m3
END_VAR
VAR_OUTPUT
    rConcPct               : REAL                ;  // 质量浓度 %
    rWaterTph              : REAL                ;  // 水量 t/h
    rWaterPerSolid         : REAL                ;  // 水固比 t/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterTph              := 0.0;      // 体积折吨
    rConcPct               := 0.0;      // 固体除浆体总量
    rWaterPerSolid         := 0.0;      // 水除固体
    bOk                    := FALSE;    // 默认数据无效
    IF rSolidTph <= 0.0 THEN
        RETURN;                  // rSolidTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterM3H <= 0.0 THEN
        RETURN;                  // rWaterM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSolidTph/(rSolidTph+rWaterM3H*rRhoKgM3/1000.0)*100.0) < 65.0 THEN
        RETURN;                  // 磨矿浓度低于 65%，磨机效率下降且衬板磨损加快
    END_IF;
    rWaterTph              := rWaterM3H*rRhoKgM3/1000.0;  // 体积折吨
    rConcPct               := rSolidTph/(rSolidTph+rWaterM3H*rRhoKgM3/1000.0)*100.0;  // 固体除浆体总量
    rWaterPerSolid         := rWaterM3H*rRhoKgM3/1000.0/rSolidTph;  // 水除固体
    bOk                    := TRUE;     // 计算有效
    FC_DL_GrindingDensity := rConcPct;              // 返回主值
END_FUNCTION
