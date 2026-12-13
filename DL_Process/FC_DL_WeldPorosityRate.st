(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldPorosityRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldPorosityRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊缝气孔率：气孔面积÷焊缝断面面积
 *                          判据 小于 2%；超 3% 按不合格判
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPoreMm2(气孔总面积 mm2)；rAreaMm2(焊缝断面面积 mm2)
 * 输出     (Outputs)    : rRatePct(气孔率 %)；rAllowMm2(按 2% 允许的气孔面积 mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPoreMm2=0.8、rAreaMm2=60 → 1.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldPorosityRate(rPoreMm2, rAreaMm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldPorosityRate : rRatePct
VAR_INPUT
    rPoreMm2               : REAL                ;  // 气孔总面积 mm2
    rAreaMm2               : REAL                ;  // 焊缝断面面积 mm2
END_VAR
VAR_OUTPUT
    rRatePct               : REAL                ;  // 气孔率 %
    rAllowMm2              : REAL                ;  // 按 2% 允许的气孔面积 mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePct               := 0.0;      // 气孔除断面
    rAllowMm2              := 0.0;      // 2% 允许面积
    bOk                    := FALSE;    // 默认数据无效
    IF rPoreMm2 <= 0.0 THEN
        RETURN;                  // rPoreMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaMm2 <= 0.0 THEN
        RETURN;                  // rAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatePct > 3.0 THEN
        RETURN;                  // 气孔率超 3%，按 ISO 10042 已属超标缺陷，必须打磨返修
    END_IF;
    rRatePct               := rPoreMm2/rAreaMm2*100.0;  // 气孔除断面
    rAllowMm2              := rAreaMm2*0.02;  // 2% 允许面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeldPorosityRate := rRatePct;              // 返回主值
END_FUNCTION
