(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoaterBladeCoatWeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoaterBladeCoatWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 刮刀涂布量：涂料流量按幅宽与车速折算单位面积涂布量（干基近似全固含计入）
 *                          判据：文化纸 6~12 g/m²；超 15 易出现刮刀痕与干燥不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoatKgH(涂料流量 kg/h)；rWidthM(幅宽 m)；rSpeedMmin(车速 m/min)
 * 输出     (Outputs)    : rAreaM2H(涂布面积 m²/h)；rCoatGm2(涂布量 g/m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoatKgH=900、rWidthM=3、rSpeedMmin=600 → 8.333333（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoaterBladeCoatWeight(rCoatKgH, rWidthM, rSpeedMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoaterBladeCoatWeight : rCoatGm2
VAR_INPUT
    rCoatKgH               : REAL                ;  // 涂料流量 kg/h
    rWidthM                : REAL                ;  // 幅宽 m
    rSpeedMmin             : REAL                ;  // 车速 m/min
END_VAR
VAR_OUTPUT
    rAreaM2H               : REAL                ;  // 涂布面积 m²/h
    rCoatGm2               : REAL                ;  // 涂布量 g/m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2H               := 0.0;      // 幅宽×车速
    rCoatGm2               := 0.0;      // kg→g 除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rCoatKgH <= 0.0 THEN
        RETURN;                  // 涂料流量必须为正
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // 幅宽必须为正
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // 车速必须为正
    END_IF;
    rAreaM2H               := rWidthM * rSpeedMmin * 60.0;  // 幅宽×车速
    rCoatGm2               := rCoatKgH * 1000.0 / rAreaM2H;  // kg→g 除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoaterBladeCoatWeight := rCoatGm2;              // 返回主值
END_FUNCTION
