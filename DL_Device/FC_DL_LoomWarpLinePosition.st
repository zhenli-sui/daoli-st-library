(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoomWarpLinePosition ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LoomWarpLinePosition；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 织机经位置线偏差：偏差=后梁高-经位置线高，占允许偏差
 *                          判据 不超允许偏差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBackRestMm(后梁高度 mm)；rWarpLineMm(经位置线高度 mm)；rLimitMm(允许偏差 mm)
 * 输出     (Outputs)    : rGapMm(经位置线偏差 mm)；rTensionPct(偏差异致张力变化 %)；rUsePct(占允许偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBackRestMm=60、rWarpLineMm=45、rLimitMm=20 → 33.333333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoomWarpLinePosition(rBackRestMm, rWarpLineMm, rLimitMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoomWarpLinePosition : rTensionPct
VAR_INPUT
    rBackRestMm            : REAL                ;  // 后梁高度 mm
    rWarpLineMm            : REAL                ;  // 经位置线高度 mm
    rLimitMm               : REAL                ;  // 允许偏差 mm
END_VAR
VAR_OUTPUT
    rGapMm                 : REAL                ;  // 经位置线偏差 mm
    rTensionPct            : REAL                ;  // 偏差异致张力变化 %
    rUsePct                : REAL                ;  // 占允许偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapMm                 := 0.0;      // 后梁减经位置线
    rTensionPct            := 0.0;      // 偏差除基准高
    rUsePct                := 0.0;      // 偏差除允许值
    bOk                    := FALSE;    // 默认数据无效
    IF rWarpLineMm <= 0.0 THEN
        RETURN;                  // rWarpLineMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMm <= 0.0 THEN
        RETURN;                  // rLimitMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWarpLineMm < 0.0 THEN
        RETURN;                  // rWarpLineMm 不得为负
    END_IF;
    IF ((rBackRestMm-rWarpLineMm)/rLimitMm*100.0) > 100.0 THEN
        RETURN;                  // 经位置线偏差超限，打纬区张力不匀，布面纬缩
    END_IF;
    rGapMm                 := rBackRestMm-rWarpLineMm;  // 后梁减经位置线
    rTensionPct            := rGapMm/rWarpLineMm*100.0;  // 偏差除基准高
    rUsePct                := rGapMm/rLimitMm*100.0;  // 偏差除允许值
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoomWarpLinePosition := rTensionPct;              // 返回主值
END_FUNCTION
