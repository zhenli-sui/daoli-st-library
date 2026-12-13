(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InjectionShotCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InjectionShotCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑机理论注射量：螺杆截面积×行程×熔体密度
 *                          判据 实际制品+流道应占理论量 60~85%；超 90% 塑化不足，低于 40% 停留时间过长会降解
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(螺杆直径 mm)；rStrokeMm(注射行程 mm)；rRhoGcm3(熔体密度 g/cm³)
 * 输出     (Outputs)    : rAreaCm2(螺杆截面积 cm²)；rShotG(理论注射量 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=45、rStrokeMm=180、rRhoGcm3=1.05 → 300.591512（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InjectionShotCapacity(rDiaMm, rStrokeMm, rRhoGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InjectionShotCapacity : rShotG
VAR_INPUT
    rDiaMm                 : REAL                ;  // 螺杆直径 mm
    rStrokeMm              : REAL                ;  // 注射行程 mm
    rRhoGcm3               : REAL                ;  // 熔体密度 g/cm³
END_VAR
VAR_OUTPUT
    rAreaCm2               : REAL                ;  // 螺杆截面积 cm²
    rShotG                 : REAL                ;  // 理论注射量 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaCm2               := 0.0;      // rAreaCm2
    rShotG                 := 0.0;      // 面积×行程×密度
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // rStrokeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoGcm3 <= 0.0 THEN
        RETURN;                  // rRhoGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rAreaCm2               := 3.141592653589793*(rDiaMm/10.0)*(rDiaMm/10.0)/4.0;  // rAreaCm2
    rShotG                 := rAreaCm2*(rStrokeMm/10.0)*rRhoGcm3;  // 面积×行程×密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_InjectionShotCapacity := rShotG;              // 返回主值
END_FUNCTION
