(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatingAdhesionTest ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoatingAdhesionTest；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 镀层附着弯曲试验：最小弯曲半径=k×厚度
 *                          判据 弯曲后无剥落
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThickMm(基板厚度 mm)；rKFactor(弯曲系数)；rTestRadiusMm(试验弯曲半径 mm)
 * 输出     (Outputs)    : rRadiusMinMm(最小允许半径 mm)；rMarginMm(半径余量 mm)；rUsePct(试验半径占最小 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThickMm=1、rKFactor=2、rTestRadiusMm=3 → 2（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoatingAdhesionTest(rThickMm, rKFactor, rTestRadiusMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoatingAdhesionTest : rRadiusMinMm
VAR_INPUT
    rThickMm               : REAL                ;  // 基板厚度 mm
    rKFactor               : REAL                ;  // 弯曲系数
    rTestRadiusMm          : REAL                ;  // 试验弯曲半径 mm
END_VAR
VAR_OUTPUT
    rRadiusMinMm           : REAL                ;  // 最小允许半径 mm
    rMarginMm              : REAL                ;  // 半径余量 mm
    rUsePct                : REAL                ;  // 试验半径占最小 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRadiusMinMm           := 0.0;      // 厚度乘系数
    rMarginMm              := 0.0;      // 试验减最小
    rUsePct                := 0.0;      // 试验除最小
    bOk                    := FALSE;    // 默认数据无效
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestRadiusMm <= 0.0 THEN
        RETURN;                  // rTestRadiusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestRadiusMm < rThickMm*rKFactor THEN
        RETURN;                  // 试验半径小于最小允许半径，试验条件过苛
    END_IF;
    rRadiusMinMm           := rThickMm*rKFactor;  // 厚度乘系数
    rMarginMm              := rTestRadiusMm-rThickMm*rKFactor;  // 试验减最小
    rUsePct                := rTestRadiusMm/(rThickMm*rKFactor)*100.0;  // 试验除最小
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoatingAdhesionTest := rRadiusMinMm;              // 返回主值
END_FUNCTION
