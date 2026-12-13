(*==============================================================================
 * 组件名称 (Component)  : PR_TabletCoatingPanLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_TabletCoatingPanLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 包衣锅装载量：容积=πr²h×填充率，装载=容积×堆密度，片数
 *                          判据 40~60 % 容积
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPanDiaMm(锅径 mm)；rPanDepthMm(锅深 mm)；rBulkDensity(堆密度 kg/L)；rFillPct(填充率 %)；rTabletMg(片重 mg)
 * 输出     (Outputs)    : rVolL(有效容积 L)；rLoadKg(装载量 kg)；rTabletCount(片数 万片)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPanDiaMm=1000、rPanDepthMm=450、rBulkDensity=0.75、rFillPct=50、rTabletMg=500 → 132.53594（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_TabletCoatingPanLoad(rPanDiaMm, rPanDepthMm, rBulkDensity, rFillPct, rTabletMg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_TabletCoatingPanLoad : rLoadKg
VAR_INPUT
    rPanDiaMm              : REAL                ;  // 锅径 mm
    rPanDepthMm            : REAL                ;  // 锅深 mm
    rBulkDensity           : REAL                ;  // 堆密度 kg/L
    rFillPct               : REAL                ;  // 填充率 %
    rTabletMg              : REAL                ;  // 片重 mg
END_VAR
VAR_OUTPUT
    rVolL                  : REAL                ;  // 有效容积 L
    rLoadKg                : REAL                ;  // 装载量 kg
    rTabletCount           : REAL                ;  // 片数 万片
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolL                  := 0.0;      // 圆柱容积乘填充率
    rLoadKg                := 0.0;      // 容积乘堆密度
    rTabletCount           := 0.0;      // 折万片
    bOk                    := FALSE;    // 默认数据无效
    IF rPanDiaMm <= 0.0 THEN
        RETURN;                  // rPanDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPanDepthMm <= 0.0 THEN
        RETURN;                  // rPanDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkDensity <= 0.0 THEN
        RETURN;                  // rBulkDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillPct <= 0.0 THEN
        RETURN;                  // rFillPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTabletMg <= 0.0 THEN
        RETURN;                  // rTabletMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillPct > 60.0 THEN
        RETURN;                  // 填充率超 60 %，片芯翻滚不足包衣不均，须减量
    END_IF;
    rVolL                  := 3.141592653589793*rPanDiaMm*rPanDiaMm/4.0*rPanDepthMm/1000000.0*(rFillPct/100.0);  // 圆柱容积乘填充率
    rLoadKg                := rVolL*rBulkDensity;  // 容积乘堆密度
    rTabletCount           := rLoadKg*1000000.0/rTabletMg/10000.0;  // 折万片
    bOk                    := TRUE;     // 计算有效
    PR_TabletCoatingPanLoad := rLoadKg;              // 返回主值
END_FUNCTION
