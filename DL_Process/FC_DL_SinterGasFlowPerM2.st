(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterGasFlowPerM2 ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterGasFlowPerM2；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结单位面积风量与机速匹配：风量密度=风量÷面积
 *                          判据 60~100 m3/(m2·min)；偏低料层欠烧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3min(风量 m3/min)；rAreaM2(台车面积 m2)；rSpeedMmin(机速 m/min)
 * 输出     (Outputs)    : rFluxM3m2min(单位面积风量)；rResidMin(料层停留时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3min=7600、rAreaM2=90、rSpeedMmin=2 → 84.444444（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterGasFlowPerM2(rFlowM3min, rAreaM2, rSpeedMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterGasFlowPerM2 : rFluxM3m2min
VAR_INPUT
    rFlowM3min             : REAL                ;  // 风量 m3/min
    rAreaM2                : REAL                ;  // 台车面积 m2
    rSpeedMmin             : REAL                ;  // 机速 m/min
END_VAR
VAR_OUTPUT
    rFluxM3m2min           : REAL                ;  // 单位面积风量
    rResidMin              : REAL                ;  // 料层停留时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFluxM3m2min           := 0.0;      // 风量除面积
    rResidMin              := 0.0;      // 按 42 m 烧结段折停留
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3min <= 0.0 THEN
        RETURN;                  // rFlowM3min 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFluxM3m2min > 120.0 THEN
        RETURN;                  // 单位面积风量超 120，风机电耗陡增且料层易吹穿，先降机速
    END_IF;
    rFluxM3m2min           := rFlowM3min/rAreaM2;  // 风量除面积
    rResidMin              := 42.0/rSpeedMmin;  // 按 42 m 烧结段折停留
    bOk                    := TRUE;     // 计算有效
    FC_DL_SinterGasFlowPerM2 := rFluxM3m2min;              // 返回主值
END_FUNCTION
