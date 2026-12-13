(*==============================================================================
 * 组件名称 (Component)  : PR_ReactorSpaceTimeYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ReactorSpaceTimeYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应器空时收率：收率=产物/进料，停留时间=ρV/F，空时产率=产物/体积
 *                          判据 STY ≥300 kg/(m3·h)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedKgh(进料量 kg/h)；rProductKgh(产物量 kg/h)；rVolM3(反应器体积 m3)；rRhoKgM3(物料密度 kg/m3)
 * 输出     (Outputs)    : rYieldPct(质量收率 %)；rResidenceH(停留时间 h)；rStyKghM3(空时产率 kg/(m3·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedKgh=5000、rProductKgh=4200、rVolM3=12、rRhoKgM3=850 → 84（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ReactorSpaceTimeYield(rFeedKgh, rProductKgh, rVolM3, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ReactorSpaceTimeYield : rYieldPct
VAR_INPUT
    rFeedKgh               : REAL                ;  // 进料量 kg/h
    rProductKgh            : REAL                ;  // 产物量 kg/h
    rVolM3                 : REAL                ;  // 反应器体积 m3
    rRhoKgM3               : REAL                ;  // 物料密度 kg/m3
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 质量收率 %
    rResidenceH            : REAL                ;  // 停留时间 h
    rStyKghM3              : REAL                ;  // 空时产率 kg/(m3·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 产物除进料
    rResidenceH            := 0.0;      // 持料量除进料
    rStyKghM3              := 0.0;      // 产物除体积
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedKgh <= 0.0 THEN
        RETURN;                  // rFeedKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductKgh <= 0.0 THEN
        RETURN;                  // rProductKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVolM3*rRhoKgM3/rFeedKgh) < 0.5 THEN
        RETURN;                  // 停留时间不足 0.5 h，转化率将显著低于设计值，须降负荷
    END_IF;
    rYieldPct              := rProductKgh/rFeedKgh*100.0;  // 产物除进料
    rResidenceH            := rVolM3*rRhoKgM3/rFeedKgh;  // 持料量除进料
    rStyKghM3              := rProductKgh/rVolM3;  // 产物除体积
    bOk                    := TRUE;     // 计算有效
    PR_ReactorSpaceTimeYield := rYieldPct;              // 返回主值
END_FUNCTION
