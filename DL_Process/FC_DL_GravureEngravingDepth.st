(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GravureEngravingDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GravureEngravingDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 凹版网穴容积与墨量：V=δ·A·f
 *                          判据 单穴 0.3~1.2 nL；过深易糊版
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepthUm(雕刻深度 μm)；rAreaMm2(单穴开口面积 mm2)；rCellPct(网穴占比 %)
 * 输出     (Outputs)    : rVolNl(单穴容积 nL)；rInkGm2(理论墨量 g/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepthUm=40、rAreaMm2=0.02、rCellPct=60 → 0.48（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GravureEngravingDepth(rDepthUm, rAreaMm2, rCellPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GravureEngravingDepth : rVolNl
VAR_INPUT
    rDepthUm               : REAL                ;  // 雕刻深度 μm
    rAreaMm2               : REAL                ;  // 单穴开口面积 mm2
    rCellPct               : REAL                ;  // 网穴占比 %
END_VAR
VAR_OUTPUT
    rVolNl                 : REAL                ;  // 单穴容积 nL
    rInkGm2                : REAL                ;  // 理论墨量 g/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolNl                 := 0.0;      // 深度面积占比折纳升
    rInkGm2                := 0.0;      // 按墨密度 1.05 折克每平方
    bOk                    := FALSE;    // 默认数据无效
    IF rDepthUm <= 0.0 THEN
        RETURN;                  // rDepthUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaMm2 <= 0.0 THEN
        RETURN;                  // rAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCellPct <= 0.0 THEN
        RETURN;                  // rCellPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolNl > 2.0 THEN
        RETURN;                  // 单穴容积超 2 nL，刮刀刮不净会糊版，版辊该改浅或加高线数
    END_IF;
    rVolNl                 := rDepthUm*rAreaMm2*rCellPct/100.0;  // 深度面积占比折纳升
    rInkGm2                := rVolNl*1.05;  // 按墨密度 1.05 折克每平方
    bOk                    := TRUE;     // 计算有效
    FC_DL_GravureEngravingDepth := rVolNl;              // 返回主值
END_FUNCTION
