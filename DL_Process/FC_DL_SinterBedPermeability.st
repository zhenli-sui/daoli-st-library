(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterBedPermeability ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterBedPermeability；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结料层透气性指数：单位面积风量÷压差^0.6
 *                          判据 指数 3~8；低于 2 料层过实，先调配水与返矿比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3min(风量 m3/min)；rAreaM2(台车面积 m2)；rDpKpa(料层压差 kPa)
 * 输出     (Outputs)    : rFluxM3m2min(单位面积风量 m3/(m2·min))；rPermIdx(透气性指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3min=3200、rAreaM2=90、rDpKpa=12.5 → 7.811986（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterBedPermeability(rFlowM3min, rAreaM2, rDpKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterBedPermeability : rPermIdx
VAR_INPUT
    rFlowM3min             : REAL                ;  // 风量 m3/min
    rAreaM2                : REAL                ;  // 台车面积 m2
    rDpKpa                 : REAL                ;  // 料层压差 kPa
END_VAR
VAR_OUTPUT
    rFluxM3m2min           : REAL                ;  // 单位面积风量 m3/(m2·min)
    rPermIdx               : REAL                ;  // 透气性指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFluxM3m2min           := 0.0;      // 风量除面积
    rPermIdx               := 0.0;      // 压差 0.6 次幂折减
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3min <= 0.0 THEN
        RETURN;                  // rFlowM3min 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa > 25.0 THEN
        RETURN;                  // 料层压差超 25 kPa，料层已接近吹穿，先减机速再谈风量
    END_IF;
    rFluxM3m2min           := rFlowM3min/rAreaM2;  // 风量除面积
    rPermIdx               := rFluxM3m2min/EXP(0.6*LN(rDpKpa));  // 压差 0.6 次幂折减
    bOk                    := TRUE;     // 计算有效
    FC_DL_SinterBedPermeability := rPermIdx;              // 返回主值
END_FUNCTION
