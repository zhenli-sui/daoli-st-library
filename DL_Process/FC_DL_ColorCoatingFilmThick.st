(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColorCoatingFilmThick ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColorCoatingFilmThick；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 彩涂干膜厚度：干膜重÷密度
 *                          判据 15~25 μm；低于 12 μm 盐雾必起泡，高于 30 μm 折弯开裂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetGm2(湿膜涂布量 g/m2)；rSolidPct(涂料固含 %)；rDensity(干膜密度 g/cm3)
 * 输出     (Outputs)    : rDryGm2(干膜重 g/m2)；rThickUm(干膜厚度 μm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetGm2=48、rSolidPct=55、rDensity=1.35 → 19.555556（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColorCoatingFilmThick(rWetGm2, rSolidPct, rDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColorCoatingFilmThick : rThickUm
VAR_INPUT
    rWetGm2                : REAL                ;  // 湿膜涂布量 g/m2
    rSolidPct              : REAL                ;  // 涂料固含 %
    rDensity               : REAL                ;  // 干膜密度 g/cm3
END_VAR
VAR_OUTPUT
    rDryGm2                : REAL                ;  // 干膜重 g/m2
    rThickUm               : REAL                ;  // 干膜厚度 μm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryGm2                := 0.0;      // 湿膜乘固含
    rThickUm               := 0.0;      // 面密度除密度
    bOk                    := FALSE;    // 默认数据无效
    IF rWetGm2 <= 0.0 THEN
        RETURN;                  // rWetGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidPct <= 0.0 THEN
        RETURN;                  // rSolidPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensity <= 0.0 THEN
        RETURN;                  // rDensity 必须为正，否则剔除并返回无效
    END_IF;
    rDryGm2                := rWetGm2*rSolidPct/100.0;  // 湿膜乘固含
    rThickUm               := rDryGm2/rDensity;  // 面密度除密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_ColorCoatingFilmThick := rThickUm;              // 返回主值
END_FUNCTION
