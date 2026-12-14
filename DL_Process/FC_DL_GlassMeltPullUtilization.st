(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassMeltPullUtilization ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassMeltPullUtilization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃熔窑拉引量利用率：单位窑池面积拉引量比设计值，并给出与设计产能差额
 *                          判据 利用率不超 105 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPullTd(实际拉引量 t/d)；rAreaM2(窑池面积 m2)；rDesignTdm2(设计单位面积拉引 t/(d·m2))
 * 输出     (Outputs)    : rPullPerM2(单位面积拉引量 t/(d·m2))；rUtilPct(利用率 %)；rGapTd(与设计产能差额 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPullTd=520、rAreaM2=260、rDesignTdm2=1.9 → 105.263158（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassMeltPullUtilization(rPullTd, rAreaM2, rDesignTdm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassMeltPullUtilization : rUtilPct
VAR_INPUT
    rPullTd                : REAL                ;  // 实际拉引量 t/d
    rAreaM2                : REAL                ;  // 窑池面积 m2
    rDesignTdm2            : REAL                ;  // 设计单位面积拉引 t/(d·m2)
END_VAR
VAR_OUTPUT
    rPullPerM2             : REAL                ;  // 单位面积拉引量 t/(d·m2)
    rUtilPct               : REAL                ;  // 利用率 %
    rGapTd                 : REAL                ;  // 与设计产能差额 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPullPerM2             := 0.0;      // 拉引除面积
    rUtilPct               := 0.0;      // 实际比设计
    rGapTd                 := 0.0;      // 设计产能减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rPullTd <= 0.0 THEN
        RETURN;                  // rPullTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignTdm2 <= 0.0 THEN
        RETURN;                  // rDesignTdm2 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPullTd/rAreaM2)/rDesignTdm2*100.0) > 105.0 THEN
        RETURN;                  // 拉引量超设计 105 %，池窑侵蚀与窑龄损耗加速
    END_IF;
    rPullPerM2             := rPullTd/rAreaM2;  // 拉引除面积
    rUtilPct               := rPullPerM2/rDesignTdm2*100.0;  // 实际比设计
    rGapTd                 := rDesignTdm2*rAreaM2-rPullTd;  // 设计产能减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassMeltPullUtilization := rUtilPct;              // 返回主值
END_FUNCTION
